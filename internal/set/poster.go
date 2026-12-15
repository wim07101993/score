package set

import (
	"bytes"
	"context"
	"crypto/sha256"
	"encoding/hex"
	"errors"
	"fmt"
	"image"
	"log/slog"
	"slices"

	// The kinds of picture a poster can be, registered with image so that
	// DecodeConfig can tell them apart by what is in them. WebP is not in the
	// standard library; it is what a picture saved off a web page usually is.
	_ "image/jpeg"
	_ "image/png"

	_ "golang.org/x/image/webp"

	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
	slogctx "github.com/veqryn/slog-context"
)

// PosterMediaTypes are the kinds of picture a poster can be: the three every
// browser and every device the app runs on draws without help. A GIF, a PDF or
// a HEIC straight off a phone is not one of them.
var PosterMediaTypes = []string{"image/jpeg", "image/png", "image/webp"}

const (
	// MaxPosterBytes is how large a poster may be. It is more than any photo a
	// phone takes, and more than a poster exported for print at a sensible
	// resolution needs; every device the set is shared with keeps a copy, and
	// a phone on a stand is one of them.
	MaxPosterBytes = 10 << 20

	// MaxPosterSide is how many pixels a poster may be on either side. A
	// picture is drawn from every pixel it has rather than from its file, and a
	// small file can unpack into more memory than a phone has to spare; 8192 is
	// more than a 48 megapixel camera takes.
	MaxPosterSide = 8192
)

// SavePoster puts up a poster for a set, replacing the one it had, and answers
// what the set now says about it.
//
// The picture is read before anything is written: it has to be the kind of
// picture it was sent as, one that can be read, and one that is not too large
// to draw. Anything else is ErrInvalidSetPoster, and nothing is stored.
//
// Only the owner of a set can put up its poster. It is ErrSetNotFound for a set
// that is not there and ErrNotSetOwner for one that is somebody else's. The set
// counts as changed, so that everyone it is shared with hears about the poster
// at their next sync.
func SavePoster(
	ctx context.Context,
	db *pgxpool.Conn,
	setId string,
	user User,
	write WritePoster,
) (*Poster, error) {
	slogctx.Info(ctx, "saving set poster",
		slog.String("setId", setId), slog.String("mediaType", write.MediaType))

	if !slices.Contains(PosterMediaTypes, write.MediaType) {
		return nil, &ErrInvalidSetPoster{Reason: fmt.Sprintf(
			"a poster is one of %v, not %s", PosterMediaTypes, write.MediaType)}
	}

	// Only the header is read, which is where the size and the kind of picture
	// are. Reading the whole picture would prove a little more about it, at the
	// price of unpacking every pixel — which is exactly what MaxPosterSide is
	// there to keep the devices from having to do.
	config, format, err := image.DecodeConfig(bytes.NewReader(write.Content))
	if err != nil {
		return nil, &ErrInvalidSetPoster{Reason: "the picture cannot be read as a JPEG, PNG or WebP"}
	}
	if found := "image/" + format; found != write.MediaType {
		return nil, &ErrInvalidSetPoster{Reason: fmt.Sprintf(
			"the picture is %s, not the %s it was sent as", found, write.MediaType)}
	}
	if config.Width < 1 || config.Height < 1 {
		return nil, &ErrInvalidSetPoster{Reason: "the picture has no pixels"}
	}
	if config.Width > MaxPosterSide || config.Height > MaxPosterSide {
		return nil, &ErrInvalidSetPoster{Reason: fmt.Sprintf(
			"the picture is %dx%d pixels, and a poster is at most %d on either side",
			config.Width, config.Height, MaxPosterSide)}
	}

	digest := sha256.Sum256(write.Content)
	poster := &Poster{
		MediaType: write.MediaType,
		Width:     config.Width,
		Height:    config.Height,
		Digest:    hex.EncodeToString(digest[:]),
	}

	tx, err := db.Begin(ctx)
	if err != nil {
		return nil, fmt.Errorf("failed to begin transaction: %w", err)
	}
	defer func() { _ = tx.Rollback(ctx) }()

	if err := requireOwnedSet(ctx, tx, setId, user); err != nil {
		return nil, err
	}

	const upsertQuery = `
		INSERT INTO set_posters (set_id, media_type, width, height, digest, content)
		VALUES (@set_id, @media_type, @width, @height, @digest, @content)
		ON CONFLICT (set_id) DO UPDATE SET
			media_type = EXCLUDED.media_type,
			width = EXCLUDED.width,
			height = EXCLUDED.height,
			digest = EXCLUDED.digest,
			content = EXCLUDED.content`
	_, err = tx.Exec(ctx, upsertQuery, pgx.NamedArgs{
		"set_id":     setId,
		"media_type": poster.MediaType,
		"width":      poster.Width,
		"height":     poster.Height,
		"digest":     poster.Digest,
		"content":    write.Content,
	})
	if err != nil {
		return nil, fmt.Errorf("failed to save the poster: %w", err)
	}

	if err := touchSet(ctx, tx, setId); err != nil {
		return nil, err
	}

	if err := tx.Commit(ctx); err != nil {
		return nil, fmt.Errorf("failed to commit the poster: %w", err)
	}
	return poster, nil
}

// DeletePoster takes the poster of a set down. A set that already has none is
// left as it is and is not an error: what the caller wanted is a set without a
// poster, and that is what there is.
//
// Only the owner of a set can take its poster down. It is ErrSetNotFound for a
// set that is not there and ErrNotSetOwner for one that is somebody else's.
func DeletePoster(ctx context.Context, db *pgxpool.Conn, setId string, user User) error {
	slogctx.Info(ctx, "deleting set poster", slog.String("setId", setId))

	tx, err := db.Begin(ctx)
	if err != nil {
		return fmt.Errorf("failed to begin transaction: %w", err)
	}
	defer func() { _ = tx.Rollback(ctx) }()

	if err := requireOwnedSet(ctx, tx, setId, user); err != nil {
		return err
	}

	tag, err := tx.Exec(ctx, `DELETE FROM set_posters WHERE set_id = @set_id`,
		pgx.NamedArgs{"set_id": setId})
	if err != nil {
		return fmt.Errorf("failed to delete the poster: %w", err)
	}

	// Only a poster that was there makes the set change. Taking down one that
	// was not changes nothing anybody sees, and is not worth a sync.
	if tag.RowsAffected() > 0 {
		if err := touchSet(ctx, tx, setId); err != nil {
			return err
		}
	}

	if err := tx.Commit(ctx); err != nil {
		return fmt.Errorf("failed to commit the deletion of the poster: %w", err)
	}
	return nil
}

// GetPoster reads the picture a set's poster is, for anyone who can read the
// set. It is ErrSetNotFound for a set that is not there or that the caller
// cannot read, and ErrSetPosterNotFound for one they can read that has none.
func GetPoster(ctx context.Context, db *pgxpool.Conn, setId string, user User) (*PosterImage, error) {
	slogctx.Info(ctx, "getting set poster", slog.String("setId", setId))

	// The set and its poster are looked up together, and the poster's columns
	// are null for a set that has none: that is what tells a set without a
	// poster from a set the caller cannot see.
	const query = `
		SELECT p.media_type, p.content
		FROM sets AS s
		LEFT JOIN set_shares AS sh ON sh.set_id = s.id AND sh.email = @email
		LEFT JOIN set_posters AS p ON p.set_id = s.id
		WHERE s.id = @id
			AND (s.owner_subject = @subject OR sh.email IS NOT NULL)`

	var (
		mediaType *string
		content   []byte
	)
	err := db.QueryRow(ctx, query, pgx.NamedArgs{
		"id":      setId,
		"subject": user.Subject,
		"email":   user.Email,
	}).Scan(&mediaType, &content)
	switch {
	case errors.Is(err, pgx.ErrNoRows):
		return nil, ErrSetNotFound
	case err != nil:
		return nil, fmt.Errorf("failed to query the poster: %w", err)
	case mediaType == nil:
		return nil, ErrSetPosterNotFound
	}

	return &PosterImage{MediaType: *mediaType, Content: content}, nil
}

package collection

import (
	"bytes"
	"context"
	"crypto/sha256"
	"encoding/hex"
	"errors"
	"fmt"
	"image"
	"log/slog"

	// The two kinds of image a cover can be. Registered for DecodeConfig, which
	// is all a cover is ever read with here: the server keeps the image as it
	// was sent and never draws it.
	_ "image/jpeg"
	_ "image/png"

	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
	slogctx "github.com/veqryn/slog-context"
)

// The kinds of image a cover can be: what a phone camera and a scanner write.
// They are the two the standard library reads the header of, which is what lets
// the server tell an image from a file that only says it is one without taking
// on a decoder for anything else.
const (
	CoverPNG  = "image/png"
	CoverJPEG = "image/jpeg"
)

const (
	// MaxCoverBytes is the largest cover the server keeps. Any photo a phone
	// takes of a book fits; it is also what every device the collection is
	// shared with downloads once, so it is not a place for a poster.
	MaxCoverBytes = 8 << 20

	// MaxCoverSide is the most pixels a cover may be on either side. A small
	// file can still say it is a very large image, and every device that shows
	// the cover has to decode it; this is past what a phone camera takes and
	// short of what would stall one drawing it.
	MaxCoverSide = 8192
)

// SaveCover gives a collection cover art, or replaces the cover it has, and
// answers the digest it is stored under.
//
// The image is read before it is stored, as far as its header: it has to be an
// image of the kind it was sent as, and no larger than a device can draw. What
// is stored is what was sent, byte for byte, along with its digest — the tag
// the image is served under, which is what lets a device keep its copy and ask
// only whether it is still the one.
//
// Only the owner of a collection can change its cover. It is
// ErrCollectionNotFound for a collection that is not there,
// ErrNotCollectionOwner for one that is somebody else's, and
// ErrInvalidCollectionCover for an image the server does not keep.
func SaveCover(
	ctx context.Context,
	db *pgxpool.Conn,
	collectionId string,
	user User,
	mediaType string,
	content []byte,
) (digest string, err error) {
	slogctx.Info(ctx, "saving collection cover",
		slog.String("collectionId", collectionId), slog.String("mediaType", mediaType))

	if err := validateCover(mediaType, content); err != nil {
		return "", err
	}
	sum := sha256.Sum256(content)
	digest = hex.EncodeToString(sum[:])

	tx, err := db.Begin(ctx)
	if err != nil {
		return "", fmt.Errorf("failed to begin transaction: %w", err)
	}
	defer func() { _ = tx.Rollback(ctx) }()

	if err := requireOwnedCollection(ctx, tx, collectionId, user); err != nil {
		return "", err
	}

	const upsertQuery = `
		INSERT INTO collection_covers (collection_id, media_type, content, digest)
		VALUES (@collection_id, @media_type, @content, @digest)
		ON CONFLICT (collection_id) DO UPDATE SET
			media_type = EXCLUDED.media_type,
			content = EXCLUDED.content,
			digest = EXCLUDED.digest`
	_, err = tx.Exec(ctx, upsertQuery, pgx.NamedArgs{
		"collection_id": collectionId,
		"media_type":    mediaType,
		"content":       content,
		"digest":        digest,
	})
	if err != nil {
		return "", fmt.Errorf("failed to save the cover: %w", err)
	}

	// The cover is what everybody the collection is shared with finds it by, so
	// a new one is a change to the collection for all of them — and the change
	// is what tells their devices to ask whether the copy they have is still
	// the one.
	if err := touchCollection(ctx, tx, collectionId); err != nil {
		return "", err
	}

	if err := tx.Commit(ctx); err != nil {
		return "", fmt.Errorf("failed to commit the cover: %w", err)
	}
	return digest, nil
}

// DeleteCover takes the cover art off a collection. A collection without a
// cover is left as it is: what was asked for is a collection without one, and
// that is what there is — but it is then not changed either, so nobody's next
// sync hears about it.
//
// Only the owner of a collection can take its cover off. It is
// ErrCollectionNotFound for a collection that is not there and
// ErrNotCollectionOwner for one that is somebody else's.
func DeleteCover(ctx context.Context, db *pgxpool.Conn, collectionId string, user User) error {
	slogctx.Info(ctx, "deleting collection cover", slog.String("collectionId", collectionId))

	tx, err := db.Begin(ctx)
	if err != nil {
		return fmt.Errorf("failed to begin transaction: %w", err)
	}
	defer func() { _ = tx.Rollback(ctx) }()

	if err := requireOwnedCollection(ctx, tx, collectionId, user); err != nil {
		return err
	}

	tag, err := tx.Exec(ctx,
		`DELETE FROM collection_covers WHERE collection_id = @collection_id`,
		pgx.NamedArgs{"collection_id": collectionId})
	if err != nil {
		return fmt.Errorf("failed to delete the cover: %w", err)
	}
	if tag.RowsAffected() > 0 {
		if err := touchCollection(ctx, tx, collectionId); err != nil {
			return err
		}
	}

	if err := tx.Commit(ctx); err != nil {
		return fmt.Errorf("failed to commit the deletion of the cover: %w", err)
	}
	return nil
}

// GetCover reads the cover art of a collection: the image as it was uploaded,
// the media type to serve it as, and the digest it is tagged with.
//
// Whoever can read the collection can read its cover — the owner and everyone
// it is shared with. It is ErrCollectionNotFound for a collection the caller
// cannot read, whether or not it has a cover, and ErrCollectionCoverNotFound
// for one they can read that has none.
func GetCover(
	ctx context.Context,
	db *pgxpool.Conn,
	collectionId string,
	user User,
) (*Cover, error) {
	slogctx.Info(ctx, "getting collection cover", slog.String("collectionId", collectionId))

	const query = `
		SELECT cv.media_type, cv.digest, cv.content
		FROM collections AS c
		LEFT JOIN collection_shares AS sh ON sh.collection_id = c.id AND sh.email = @email
		LEFT JOIN collection_covers AS cv ON cv.collection_id = c.id
		WHERE c.id = @id AND (c.owner_subject = @subject OR sh.email IS NOT NULL)`

	var (
		mediaType *string
		digest    *string
		content   []byte
	)
	err := db.QueryRow(ctx, query, pgx.NamedArgs{
		"id":      collectionId,
		"subject": user.Subject,
		"email":   user.Email,
	}).Scan(&mediaType, &digest, &content)
	switch {
	case errors.Is(err, pgx.ErrNoRows):
		return nil, ErrCollectionNotFound
	case err != nil:
		return nil, fmt.Errorf("failed to read the cover: %w", err)
	case mediaType == nil || digest == nil:
		return nil, ErrCollectionCoverNotFound
	}
	return &Cover{MediaType: *mediaType, Digest: *digest, Content: content}, nil
}

// validateCover reads as much of an image as it takes to know whether it is
// one the server keeps as a cover: that it is an image at all, that it is the
// kind it was sent as, and how large it says it is. A client that names one
// media type and sends another is refused rather than corrected, since the
// media type is what the image is served back as.
func validateCover(mediaType string, content []byte) error {
	var wantFormat string
	switch mediaType {
	case CoverPNG:
		wantFormat = "png"
	case CoverJPEG:
		wantFormat = "jpeg"
	default:
		return &ErrInvalidCollectionCover{Reason: fmt.Sprintf(
			"a cover is a PNG or a JPEG image, not %q", mediaType)}
	}

	config, format, err := image.DecodeConfig(bytes.NewReader(content))
	if err != nil {
		return &ErrInvalidCollectionCover{Reason: fmt.Sprintf(
			"the body is not a PNG or a JPEG image: %v", err)}
	}
	if format != wantFormat {
		return &ErrInvalidCollectionCover{Reason: fmt.Sprintf(
			"the body is a %s image, but was sent as %s", format, mediaType)}
	}
	if config.Width <= 0 || config.Height <= 0 ||
		config.Width > MaxCoverSide || config.Height > MaxCoverSide {
		return &ErrInvalidCollectionCover{Reason: fmt.Sprintf(
			"the image is %dx%d pixels, and a cover is at most %d on either side",
			config.Width, config.Height, MaxCoverSide)}
	}
	return nil
}

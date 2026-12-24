package score

import (
	"context"
	"encoding/xml"
	"errors"
	"fmt"
	"log/slog"
	"slices"
	"strings"

	"score/internal/musicxml"

	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
	slogctx "github.com/veqryn/slog-context"
)

// UpdateMetadata corrects what a score says about itself and hands the score
// back as it now reads. It answers ErrScoreNotFound when nothing is stored
// under the id, and ErrInvalidMetadata for a value no document can hold.
//
// Everything but the tags is written into the document, and the columns the
// scores are listed by are read out of it again afterwards. The document is
// where they come from — they are read out of it on upload — and a score that
// is downloaded, mailed to another musician or opened in an engraving program
// should say what the library says it is. The columns are how a hundred scores
// are listed without reading a hundred documents. Both go in one transaction,
// with the document locked while it is rewritten, because a library whose
// index disagrees with its files is worse than either, and two editors
// correcting the same score at once should each be rewriting what the other
// wrote rather than what was there before either of them.
//
// What is written into the document is what the editor changed, not all of
// what they sent: metadata is compared with before, what the editor started
// from, and only the fields that differ, and the names that were added or
// taken out, are written. Without before it is compared with the listing,
// which is what the editor was shown only as long as nobody wrote in between:
// not when their own last write was still being answered, nor when their copy
// was behind a recalculation. A listing can say less than its document — one read by an
// older server, or a kind of creator it did not read — and an editor who
// corrects the title of such a score has not asked for the lyricist they were
// never shown to be taken out of it. What they did not change, the document
// keeps; and since the listing is read out of the document afterwards, it
// shows them what it kept.
//
// The tags are written to the column only. MusicXML has no element for what a
// band files a piece under, and they are not read out of a document on upload
// either: they are the one thing about a score that is written here, which is
// why uploading a better document leaves them as they were.
//
// The score counts as changed. Clients sync by asking for everything that
// changed since they last asked, so a correction that did not move the moment
// along would be one only the device that typed it ever saw — and the moment
// is also what tells a device that the document it holds is not the one the
// server holds any more.
func UpdateMetadata(
	ctx context.Context,
	db *pgxpool.Conn,
	scoreId string,
	user User,
	before *Metadata,
	metadata Metadata,
) (*Score, error) {
	// Space around a value is how it was typed rather than what it says, and a
	// name that is blank or already in the list names nobody new. Neither is
	// worth refusing a write over: what the editor meant is perfectly clear.
	// Nor is a blank line in a copyright, which is written a line at a time.
	metadata = Metadata{
		Work: Work{
			Title:  strings.TrimSpace(metadata.Work.Title),
			Number: strings.TrimSpace(metadata.Work.Number),
		},
		Movement: Movement{
			Title:  strings.TrimSpace(metadata.Movement.Title),
			Number: strings.TrimSpace(metadata.Movement.Number),
		},
		Creators: Creators{
			Composers: distinctNames(metadata.Creators.Composers),
			Lyricists: distinctNames(metadata.Creators.Lyricists),
		},
		Languages: distinctNames(metadata.Languages),
		Tags:      distinctNames(metadata.Tags),
		Copyright: strings.Join(musicxml.CopyrightLines(metadata.Copyright), "\n"),
		Genres:    distinctNames(metadata.Genres),
	}

	slogctx.Info(ctx, "updating the metadata of a score",
		slog.String("scoreId", scoreId),
		slog.Any("metadata", metadata))

	tx, err := db.Begin(ctx)
	if err != nil {
		return nil, err
	}
	defer func() { _ = tx.Rollback(ctx) }()

	var document string
	err = tx.QueryRow(ctx, lockScoreMusicXmlQuery, scoreId).Scan(&document)
	if err != nil {
		if errors.Is(err, pgx.ErrNoRows) {
			return nil, ErrScoreNotFound
		}
		return nil, fmt.Errorf("failed to read the document to rewrite: %w", err)
	}

	shown, err := scanScore(tx.QueryRow(ctx, lockScoreQuery, scoreId, user.Subject))
	if err != nil {
		if errors.Is(err, pgx.ErrNoRows) {
			return nil, ErrScoreNotFound
		}
		return nil, fmt.Errorf("failed to read the listing to compare with: %w", err)
	}

	from := Metadata{
		Work:      shown.Work,
		Movement:  shown.Movement,
		Creators:  shown.Creators,
		Languages: shown.Languages,
		Copyright: shown.Copyright,
		Genres:    shown.Genres,
	}
	if before != nil {
		from = *before
	}
	changes := musicxml.MetadataChangesBetween(
		musicxml.Metadata{
			Work:           musicxml.Work{Title: from.Work.Title, Number: from.Work.Number},
			MovementNumber: from.Movement.Number,
			MovementTitle:  from.Movement.Title,
			Composers:      from.Creators.Composers,
			Lyricists:      from.Creators.Lyricists,
			Languages:      from.Languages,
			Copyright:      from.Copyright,
			Genres:         from.Genres,
		},
		musicxml.Metadata{
			Work:           musicxml.Work{Title: metadata.Work.Title, Number: metadata.Work.Number},
			MovementNumber: metadata.Movement.Number,
			MovementTitle:  metadata.Movement.Title,
			Composers:      metadata.Creators.Composers,
			Lyricists:      metadata.Creators.Lyricists,
			Languages:      metadata.Languages,
			Copyright:      metadata.Copyright,
			Genres:         metadata.Genres,
		},
	)

	written, err := musicxml.ChangeMetadata(document, changes)
	if err != nil {
		if errors.Is(err, musicxml.ErrNotWritableText) || errors.Is(err, musicxml.ErrNotALanguage) {
			return nil, fmt.Errorf("%w: %w", ErrInvalidMetadata, err)
		}
		return nil, fmt.Errorf("failed to write the metadata into the document: %w", err)
	}

	if written != document {
		_, err = tx.Exec(ctx, upsertScoreFileQuery, pgx.NamedArgs{
			"id":      scoreId,
			"content": written,
		})
		if err != nil {
			return nil, fmt.Errorf("failed to store the rewritten document: %w", err)
		}
	}

	read, err := musicxml.DeserializeMusicXml(xml.NewDecoder(strings.NewReader(written)))
	if err != nil {
		return nil, fmt.Errorf("failed to read the listing out of the rewritten document: %w", err)
	}
	args := extractMetadata(read).namedArgs(scoreId)
	args["tags"] = metadata.Tags
	args["subject"] = user.Subject
	score, err := scanScore(tx.QueryRow(ctx, updateScoreMetadataQuery, args))
	if err != nil {
		if errors.Is(err, pgx.ErrNoRows) {
			return nil, ErrScoreNotFound
		}
		return nil, fmt.Errorf("failed to update the metadata of the score: %w", err)
	}

	if err := tx.Commit(ctx); err != nil {
		return nil, fmt.Errorf("failed to commit transaction: %w", err)
	}
	return score, nil
}

// distinctNames is every name in names once, in the order they were given,
// without the space around them; a blank one is not a name.
func distinctNames(names []string) []string {
	distinct := make([]string, 0, len(names))
	for _, name := range names {
		name = strings.TrimSpace(name)
		if name == "" || slices.Contains(distinct, name) {
			continue
		}
		distinct = append(distinct, name)
	}
	return distinct
}

// A document that is not there at all reads as an empty one, which is not a
// score: it is refused for that, rather than failing the read.
const lockScoreMusicXmlQuery = `
	SELECT COALESCE(content, '')
	FROM score_files
	WHERE id = $1
	FOR UPDATE
`

// lockScoreQuery reads the listing of a score the way getScoreQuery does, and
// keeps it from changing until the transaction is over.
const lockScoreQuery = `
	SELECT
		score.id,
		score.work_title,
		score.work_number,
		score.movement_number,
		score.movement_title,
		score.lastChangedAt,
		score.creators_composers,
		score.creators_lyricists,
		score.languages,
		score.instruments,
		score.tags,
		score.copyright,
		score.genres,
		EXISTS (
			SELECT 1 FROM score_favourites AS f
			WHERE f.score_id = score.id AND f.user_subject = $2 AND f.is_favourite) AS is_favourite
	FROM scores AS score
	WHERE score.id = $1
	FOR UPDATE
`

// The columns come back in the order scanScore reads them, which is the order
// every other query in this package selects them in. The fields an editor
// can correct are written the way upsertScoreQuery writes them, out of the
// document, and the tags as they were sent. The instruments are not written:
// they are read out of the music, which a correction does not touch, and
// writing them again would only refuse a correction over a column it did not
// change.
//
// NOW() rather than a moment worked out here: it is the moment the transaction
// began, on the clock of the database every other change is compared on, and
// the column holds an instant, so there is no zone to get wrong.
const updateScoreMetadataQuery = `
	UPDATE scores SET
		work_title = @work_title,
		work_number = NULLIF(@work_number, ''),
		movement_title = NULLIF(@movement_title, ''),
		movement_number = NULLIF(@movement_number, ''),
		creators_composers = NULLIF(@creators_composers::text[], '{}'),
		creators_lyricists = NULLIF(@creators_lyricists::text[], '{}'),
		languages = NULLIF(@languages::text[], '{}'),
		tags = NULLIF(@tags::text[], '{}'),
		copyright = NULLIF(@copyright, ''),
		genres = NULLIF(@genres::text[], '{}'),
		lastChangedAt = NOW()
	WHERE id = @id
	RETURNING
		id,
		work_title,
		work_number,
		movement_number,
		movement_title,
		lastChangedAt,
		creators_composers,
		creators_lyricists,
		languages,
		instruments,
		tags,
		copyright,
		genres,
		EXISTS (
			SELECT 1 FROM score_favourites AS f
			WHERE f.score_id = scores.id AND f.user_subject = @subject AND f.is_favourite) AS is_favourite
`

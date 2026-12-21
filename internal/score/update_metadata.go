package score

import (
	"context"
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
// Everything but the tags is written twice: into the document, and into the
// columns the scores are listed by. The document is where it comes from — it
// is read out of it on upload — and a score that is downloaded, mailed to
// another musician or opened in an engraving program should say what the
// library says it is. The columns are how a hundred scores are listed without
// reading a hundred documents. Both go in one transaction, with the document
// locked while it is rewritten, because a library whose index disagrees with
// its files is worse than either, and two editors correcting the same score at
// once should each be rewriting what the other wrote rather than what was
// there before either of them.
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
func UpdateMetadata(ctx context.Context, db *pgxpool.Conn, scoreId string, metadata Metadata) (*Score, error) {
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
		Tags:      distinctNames(metadata.Tags),
		Copyright: strings.Join(musicxml.CopyrightLines(metadata.Copyright), "\n"),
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

	written, err := musicxml.ReplaceMetadata(document, musicxml.Metadata{
		Work:           musicxml.Work{Title: metadata.Work.Title, Number: metadata.Work.Number},
		MovementNumber: metadata.Movement.Number,
		MovementTitle:  metadata.Movement.Title,
		Composers:      metadata.Creators.Composers,
		Lyricists:      metadata.Creators.Lyricists,
		Copyright:      metadata.Copyright,
	})
	if err != nil {
		if errors.Is(err, musicxml.ErrNotWritableText) {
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

	row := tx.QueryRow(ctx, updateScoreMetadataQuery, pgx.NamedArgs{
		"id":                 scoreId,
		"work_title":         metadata.Work.Title,
		"work_number":        metadata.Work.Number,
		"movement_title":     metadata.Movement.Title,
		"movement_number":    metadata.Movement.Number,
		"creators_composers": metadata.Creators.Composers,
		"creators_lyricists": metadata.Creators.Lyricists,
		"tags":               metadata.Tags,
		"copyright":          metadata.Copyright,
	})
	score, err := scanScore(row)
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

const lockScoreMusicXmlQuery = `
	SELECT content
	FROM score_files
	WHERE id = $1
	FOR UPDATE
`

// The columns come back in the order scanScore reads them, which is the order
// every other query in this package selects them in.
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
		tags = NULLIF(@tags::text[], '{}'),
		copyright = NULLIF(@copyright, ''),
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
		copyright
`

package score

import (
	"context"
	"encoding/xml"
	"errors"
	"fmt"
	"strings"

	"score/internal/musicxml"
	"score/internal/storage"

	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
)

// recalculateMetadataOf reads the metadata of one score out of its document
// again, and reports whether its listing said something else.
func recalculateMetadataOf(ctx context.Context, db *pgxpool.Conn, id string) (bool, error) {
	tx, err := db.Begin(ctx)
	if err != nil {
		return false, fmt.Errorf("failed to begin transaction: %w", err)
	}
	defer func() { _ = tx.Rollback(ctx) }()

	var document string
	err = tx.QueryRow(ctx, lockScoreMusicXmlQuery, id).Scan(&document)
	if err != nil {
		if errors.Is(err, pgx.ErrNoRows) {
			return false, ErrScoreNotFound
		}
		return false, fmt.Errorf("failed to read the document of score %s: %w", id, err)
	}

	score, err := musicxml.DeserializeMusicXml(xml.NewDecoder(strings.NewReader(document)))
	if err != nil {
		return false, fmt.Errorf("%w: failed to decode the document of score %s: %w", ErrInvalidMusicXml, id, err)
	}

	var changed bool
	err = tx.QueryRow(ctx, recalculateScoreMetadataQuery, extractMetadata(score).namedArgs(id)).Scan(&changed)
	switch {
	case errors.Is(err, pgx.ErrNoRows):
		// The listing already says what the document says.
		return false, nil
	case storage.IsInvalidTextRepresentation(err):
		return false, fmt.Errorf("%w: failed to store the metadata of score %s: %w", ErrInvalidMusicXml, id, err)
	case err != nil:
		return false, fmt.Errorf("failed to store the metadata of score %s: %w", id, err)
	}

	if err := tx.Commit(ctx); err != nil {
		return false, fmt.Errorf("failed to commit transaction: %w", err)
	}
	return changed, nil
}

// The values are written the way upsertScoreQuery writes them, so that what is
// compared is what would be stored; a row that already holds them is not
// touched, and so not returned.
const recalculateScoreMetadataQuery = `
	UPDATE scores SET
		work_title = @work_title,
		work_number = NULLIF(@work_number, ''),
		movement_title = NULLIF(@movement_title, ''),
		movement_number = NULLIF(@movement_number, ''),
		creators_composers = NULLIF(@creators_composers::text[], '{}'),
		creators_lyricists = NULLIF(@creators_lyricists::text[], '{}'),
		languages = NULLIF(@languages::text[], '{}'),
		instruments = NULLIF(@instruments::instrument[], '{}'),
		copyright = NULLIF(@copyright, ''),
		genres = NULLIF(@genres::text[], '{}'),
		lastChangedAt = NOW()
	WHERE id = @id
		AND (
			work_title, work_number,
			movement_title, movement_number,
			creators_composers, creators_lyricists,
			languages, instruments,
			copyright, genres
		) IS DISTINCT FROM (
			@work_title, NULLIF(@work_number, ''),
			NULLIF(@movement_title, ''), NULLIF(@movement_number, ''),
			NULLIF(@creators_composers::text[], '{}'), NULLIF(@creators_lyricists::text[], '{}'),
			NULLIF(@languages::text[], '{}'), NULLIF(@instruments::instrument[], '{}'),
			NULLIF(@copyright, ''), NULLIF(@genres::text[], '{}')
		)
	RETURNING true
`

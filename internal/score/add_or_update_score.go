package score

import (
	"context"
	"encoding/xml"
	"fmt"
	"log/slog"
	"strings"
	"time"

	"score/internal/musicxml"
	"score/internal/storage"

	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
	slogctx "github.com/veqryn/slog-context"
)

// AddOrUpdate stores the document and the metadata read out of it as one:
// either both land, or neither does.
func AddOrUpdate(ctx context.Context, db *pgxpool.Conn, id string, mxml string) error {
	slogctx.Info(ctx, "adding/updating score document",
		slog.String("id", id))

	// Some programs start a UTF-8 file with a byte order mark. XML allows it,
	// and it is not part of the document: it says what the bytes are written
	// in. encoding/xml does not know it, though, and reads it as text before
	// the root element, which refuses a perfectly good score as "not
	// MusicXML". It is not stored either, so that what is handed back is the
	// document and only the document.
	mxml = strings.TrimPrefix(mxml, "\ufeff")

	reader := strings.NewReader(mxml)
	score, err := musicxml.DeserializeMusicXml(xml.NewDecoder(reader))
	if err != nil {
		return fmt.Errorf("%w: failed to decode musicxml: %w", ErrInvalidMusicXml, err)
	}

	tx, err := db.Begin(ctx)
	if err != nil {
		return err
	}
	defer func() { _ = tx.Rollback(ctx) }()

	_, err = tx.Exec(ctx, upsertScoreFileQuery, pgx.NamedArgs{
		"id":      id,
		"content": mxml,
	})
	if err != nil {
		return fmt.Errorf("failed to execute upsert score file query: %w", err)
	}

	var composers []string
	var lyricists []string
	if score.Identification != nil && score.Identification.Creators != nil {
		for _, creator := range score.Identification.Creators {
			// An exporter that knows there is a composer but not who writes
			// down an empty one. That says nothing anybody could look a score
			// up by, and stored it would be a blank name in the list.
			if strings.TrimSpace(creator.Value) == "" {
				continue
			}
			switch creator.Type {
			case "composer":
				composers = append(composers, creator.Value)
			case "lyricist":
				lyricists = append(lyricists, creator.Value)
			}
		}
	}

	var instruments []string
	for _, part := range score.PartList {
		if part.ScorePart == nil {
			continue
		}
		for _, instrument := range part.ScorePart.Instruments {
			if instrument.Sound == "" {
				continue
			}
			instruments = append(instruments, instrument.Sound)
		}
	}

	var languages []string
	if score.Defaults != nil && score.Defaults.LyricLanguage != "" {
		languages = []string{score.Defaults.LyricLanguage}
	}

	var copyright string
	if score.Identification != nil {
		copyright = score.Identification.Copyright()
	}

	var workTitle, workNumber string
	if score.Work != nil {
		workTitle = score.Work.Title
		workNumber = score.Work.Number
	}

	_, err = tx.Exec(ctx, upsertScoreQuery, pgx.NamedArgs{
		"id":                 id,
		"work_title":         workTitle,
		"work_number":        workNumber,
		"movement_title":     score.MovementTitle,
		"movement_number":    score.MovementNumber,
		"creators_composers": composers,
		"creators_lyricists": lyricists,
		"languages":          languages,
		"instruments":        instruments,
		"copyright":          copyright,
		"lastChangedAt":      time.Now().UTC(),
	})
	if err != nil {
		if storage.IsInvalidTextRepresentation(err) {
			return fmt.Errorf("%w: failed to execute upsert score query: %w", ErrInvalidMusicXml, err)
		}
		return fmt.Errorf("failed to execute upsert score query: %w", err)
	}

	// A document uploaded under the id of a score that was deleted makes it a
	// score again. Whoever uploads it is saying it should be there, and a
	// device that dropped it hears about it the way it hears about any other
	// upload: it is in the window as changed, and no longer as deleted, so the
	// two cannot contradict each other in one answer.
	_, err = tx.Exec(ctx, `DELETE FROM deleted_scores WHERE id = @id`, pgx.NamedArgs{"id": id})
	if err != nil {
		return fmt.Errorf("failed to forget that the score was deleted: %w", err)
	}

	err = tx.Commit(ctx)
	if err != nil {
		return fmt.Errorf("failed to commit transaction: %w", err)
	}
	return nil
}

const upsertScoreFileQuery = `
	INSERT INTO score_files (id, content)
	VALUES (@id, @content)
	ON CONFLICT (id) DO UPDATE SET
		content = EXCLUDED.content
`

const upsertScoreQuery = `
	INSERT INTO scores (
		id,
		work_title, work_number,
		movement_title, movement_number,
		creators_composers, creators_lyricists,
		languages, instruments,
		copyright,
		lastChangedAt)
	VALUES (
		@id,
		@work_title, NULLIF(@work_number, ''),
		NULLIF(@movement_title, ''), NULLIF(@movement_number, ''),
		NULLIF(@creators_composers::text[], '{}'), NULLIF(@creators_lyricists::text[], '{}'),
		NULLIF(@languages::text[], '{}'), NULLIF(@instruments::instrument[], '{}'),
		NULLIF(@copyright, ''),
		@lastChangedAt)
	ON CONFLICT (id) DO UPDATE SET
		work_title = EXCLUDED.work_title,
		work_number = EXCLUDED.work_number,
		movement_title = EXCLUDED.movement_title,
		movement_number = EXCLUDED.movement_number,
		creators_composers = EXCLUDED.creators_composers,
		creators_lyricists = EXCLUDED.creators_lyricists,
		languages = EXCLUDED.languages,
		instruments = EXCLUDED.instruments,
		copyright = EXCLUDED.copyright,
		lastChangedAt = EXCLUDED.lastChangedAt
`

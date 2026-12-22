package score

import (
	"context"
	"encoding/xml"
	"errors"
	"fmt"
	"log/slog"
	"strings"

	"score/internal/musicxml"
	"score/internal/storage"

	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
	slogctx "github.com/veqryn/slog-context"
)

// Recalculation is what RecalculateMetadata did: how many documents it read,
// and which scores came out of it listed differently or not at all.
type Recalculation struct {
	Scores     int
	Changed    []string
	Unreadable []string
}

// RecalculateMetadata reads the metadata of every score out of its document
// again, and corrects the listing where it says something else.
//
// The document is what the listing is read out of — on upload, and written
// back into it when an editor corrects it — so it is always the better of the
// two. A listing can still fall behind it: one stored by a version of the
// server that read documents differently, or wrongly, keeps what that version
// read until the score is uploaded again. This reads them all the way an
// upload reads them today.
//
// Only a score whose listing changes counts as changed. Clients sync by asking
// for what changed since they last asked, so one that did reach a device would
// tell it nothing, and a library recalculated without anything to correct
// would have every device fetch every score again for no reason.
//
// The tags are not read out of a document, so they are left as they are.
//
// Each score is recalculated on its own, its document locked while it is read,
// as an upload or a correction would lock it. A document that cannot be read,
// or that says something the listing cannot hold, leaves that score as it was
// and is named in the answer; the others are recalculated regardless. A
// failure of the database itself stops the whole run, since it would only
// fail the same way for every score after it.
//
// It runs within the request that asked for it, so a library that takes
// longer than the server's request timeout is cut off part of the way; each
// score that was done by then is committed on its own and stays done.
func RecalculateMetadata(ctx context.Context, db *pgxpool.Conn) (Recalculation, error) {
	slogctx.Info(ctx, "recalculating the metadata of every score")

	rows, err := db.Query(ctx, `SELECT id FROM score_files ORDER BY id`)
	if err != nil {
		return Recalculation{}, fmt.Errorf("failed to list the scores: %w", err)
	}
	ids, err := pgx.CollectRows(rows, pgx.RowTo[string])
	if err != nil {
		return Recalculation{}, fmt.Errorf("failed to read the list of scores: %w", err)
	}

	recalculation := Recalculation{
		Changed:    []string{},
		Unreadable: []string{},
	}
	for _, id := range ids {
		changed, err := recalculateMetadataOf(ctx, db, id)
		switch {
		case errors.Is(err, ErrScoreNotFound):
			// Deleted since it was listed: there is nothing left to recalculate.
			continue
		case errors.Is(err, ErrInvalidMusicXml):
			slogctx.Warn(ctx, "could not recalculate the metadata of a score",
				slog.String("scoreId", id),
				slogctx.Err(err))
			recalculation.Unreadable = append(recalculation.Unreadable, id)
		case err != nil:
			return Recalculation{}, err
		case changed:
			recalculation.Changed = append(recalculation.Changed, id)
		}
		recalculation.Scores++
	}

	slogctx.Info(ctx, "recalculated the metadata of every score",
		slog.Int("scores", recalculation.Scores),
		slog.Int("changed", len(recalculation.Changed)),
		slog.Int("unreadable", len(recalculation.Unreadable)))
	return recalculation, nil
}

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
		lastChangedAt = NOW()
	WHERE id = @id
		AND (
			work_title, work_number,
			movement_title, movement_number,
			creators_composers, creators_lyricists,
			languages, instruments,
			copyright
		) IS DISTINCT FROM (
			@work_title, NULLIF(@work_number, ''),
			NULLIF(@movement_title, ''), NULLIF(@movement_number, ''),
			NULLIF(@creators_composers::text[], '{}'), NULLIF(@creators_lyricists::text[], '{}'),
			NULLIF(@languages::text[], '{}'), NULLIF(@instruments::instrument[], '{}'),
			NULLIF(@copyright, '')
		)
	RETURNING true
`

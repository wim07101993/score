package score

import (
	"context"
	"fmt"
	"slices"
	"time"

	"github.com/jackc/pgx/v5/pgxpool"
	slogctx "github.com/veqryn/slog-context"
)

// List reads the metadata of every score that changed within the given
// window, newest first, and of every score the caller made a favourite or no
// longer one within it. With includeDeleted, every score that was deleted
// within it is in there too, as nothing but its id and when.
//
// The deleted ones are asked for rather than always there, unlike the deleted
// sets and collections: scores could not be deleted at first, and the clients
// built before then read every score listed as a whole one.
func List(
	ctx context.Context,
	db *pgxpool.Conn,
	user User,
	changesSince time.Time,
	changesUntil time.Time,
	includeDeleted bool,
) ([]*Score, error) {
	slogctx.Info(ctx, "getting scores")

	rows, err := db.Query(ctx, getScoresQuery, changesSince, changesUntil, user.Subject)
	if err != nil {
		return nil, fmt.Errorf("failed to query database: %w", err)
	}

	var scores = make([]*Score, 0)

	defer rows.Close()
	for rows.Next() {
		score, err := scanScore(rows)
		if err != nil {
			return scores, fmt.Errorf("failed to scan score db row: %w", err)
		}

		scores = append(scores, score)
	}

	// Next answering false means the rows stopped, not that they ran out: a
	// query that was cancelled, timed out, or lost its connection half way
	// stops the loop just like the last row does, and only Err tells the two
	// apart. Answering what came in before the break as if it were all of it
	// is worse than answering nothing — a client that is told these are all
	// the scores there are forgets the ones it was not told about, and one
	// that asked for what changed moves on past the ones that were cut off.
	if err := rows.Err(); err != nil {
		return nil, fmt.Errorf("failed to read the scores from the database: %w", err)
	}

	if !includeDeleted {
		return scores, nil
	}
	deleted, err := listDeleted(ctx, db, changesSince, changesUntil)
	if err != nil {
		return nil, err
	}
	if len(deleted) == 0 {
		return scores, nil
	}
	scores = append(scores, deleted...)
	slices.SortStableFunc(scores, func(a, b *Score) int {
		return b.LastChangedAt.Compare(a.LastChangedAt)
	})
	return scores, nil
}

// listDeleted answers the scores deleted within the window, each as a
// headstone: its id, and the moment it was deleted as both when it changed and
// when it went. Every viewer is told, because every viewer can have it: scores
// are not shared with anybody in particular.
func listDeleted(
	ctx context.Context,
	db *pgxpool.Conn,
	changesSince time.Time,
	changesUntil time.Time,
) ([]*Score, error) {
	const query = `
		SELECT id, deleted_at
		FROM deleted_scores
		WHERE deleted_at >= $1 AND deleted_at <= $2`

	rows, err := db.Query(ctx, query, changesSince, changesUntil)
	if err != nil {
		return nil, fmt.Errorf("failed to query the deleted scores: %w", err)
	}
	defer rows.Close()

	deleted := make([]*Score, 0)
	for rows.Next() {
		var (
			id        string
			deletedAt time.Time
		)
		if err := rows.Scan(&id, &deletedAt); err != nil {
			return nil, fmt.Errorf("failed to scan a deleted score: %w", err)
		}
		deletedAt = deletedAt.UTC()
		deleted = append(deleted, &Score{
			Id:            id,
			Creators:      Creators{Composers: make([]string, 0), Lyricists: make([]string, 0)},
			Languages:     make([]string, 0),
			Instruments:   make([]string, 0),
			Tags:          make([]string, 0),
			Genres:        make([]string, 0),
			LastChangedAt: deletedAt,
			DeletedAt:     &deletedAt,
		})
	}
	// The same as for the scores above: a list of the deleted ones that was
	// cut off is a device that keeps a score nobody has any more.
	if err := rows.Err(); err != nil {
		return nil, fmt.Errorf("failed to read the deleted scores from the database: %w", err)
	}
	return deleted, nil
}

// A score the caller marked as a favourite, or unmarked, within the window is in
// it as well, and stays last changed when it was. That moment is what a device
// tells by whether the document it kept is still the score's, and it would fetch
// every favourite again if marking one moved it.
const getScoresQuery = `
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
		COALESCE(favourite.is_favourite, FALSE) AS is_favourite
	FROM scores AS score
	LEFT JOIN score_favourites AS favourite
		ON favourite.score_id = score.id AND favourite.user_subject = $3
	WHERE (score.lastchangedat >= $1 AND score.lastchangedat <= $2)
		OR (favourite.last_changed_at >= $1 AND favourite.last_changed_at <= $2)
	ORDER BY score.lastchangedat DESC
`

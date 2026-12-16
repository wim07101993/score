package score

import (
	"context"
	"errors"
	"fmt"
	"log/slog"
	"time"

	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
	slogctx "github.com/veqryn/slog-context"
)

// Delete removes a score, its document and its metadata, and remembers its id
// and when it went in deleted_scores, so that the change window can tell every
// device holding a copy to drop it. It answers ErrScoreNotFound when nothing is
// stored under the id, and *ErrScoreInUse when a set or a collection still
// plays it, in which case nothing is deleted.
//
// The caller is only asked about to tell which of those sets and collections
// they may be told the names of. Who may delete a score at all is decided
// before this is called, by the role the request carries.
func Delete(ctx context.Context, db *pgxpool.Conn, scoreId string, user User) error {
	slogctx.Info(ctx, "deleting score", slog.String("scoreId", scoreId))

	tx, err := db.Begin(ctx)
	if err != nil {
		return fmt.Errorf("failed to begin transaction: %w", err)
	}
	defer func() { _ = tx.Rollback(ctx) }()

	args := pgx.NamedArgs{
		"id":      scoreId,
		"subject": user.Subject,
		"email":   user.Email,
		"now":     time.Now().UTC(),
	}

	// The document first and the metadata second, the order uploading a score
	// and correcting its metadata take them in: taken the other way round, a
	// delete and an upload of the same score could each hold what the other is
	// waiting for.
	var locked int
	err = tx.QueryRow(ctx, `SELECT 1 FROM score_files WHERE id = @id FOR UPDATE`, args).Scan(&locked)
	switch {
	case errors.Is(err, pgx.ErrNoRows):
		return ErrScoreNotFound
	case err != nil:
		return fmt.Errorf("failed to lock the document of the score: %w", err)
	}

	// Locked before anything is asked about where it is used. An entry that
	// names a score takes a share of the lock on the score's row while it is
	// written, so a set or a collection that is being given this score right
	// now either commits first, and is found below, or waits until the score
	// is gone and is then refused for naming a score that does not exist.
	// Asked without the lock, an entry written in between would be left
	// pointing at nothing.
	err = tx.QueryRow(ctx, `SELECT 1 FROM scores WHERE id = @id FOR UPDATE`, args).Scan(&locked)
	switch {
	case errors.Is(err, pgx.ErrNoRows):
		return ErrScoreNotFound
	case err != nil:
		return fmt.Errorf("failed to lock the score: %w", err)
	}

	inUse := &ErrScoreInUse{ScoreId: scoreId}

	setRows, err := tx.Query(ctx, setsPlayingScoreQuery, args)
	if err != nil {
		return fmt.Errorf("failed to look up the sets the score is in: %w", err)
	}
	inUse.Sets, inUse.OtherSets, err = scanSetsOrCollections(setRows)
	if err != nil {
		return fmt.Errorf("failed to read the sets the score is in: %w", err)
	}

	collectionRows, err := tx.Query(ctx, collectionsHoldingScoreQuery, args)
	if err != nil {
		return fmt.Errorf("failed to look up the collections the score is in: %w", err)
	}
	inUse.Collections, inUse.OtherCollections, err = scanSetsOrCollections(collectionRows)
	if err != nil {
		return fmt.Errorf("failed to read the collections the score is in: %w", err)
	}

	if len(inUse.Sets)+inUse.OtherSets+len(inUse.Collections)+inUse.OtherCollections > 0 {
		return inUse
	}

	const rememberQuery = `
		INSERT INTO deleted_scores (id, deleted_at)
		VALUES (@id, @now)
		ON CONFLICT (id) DO UPDATE SET deleted_at = EXCLUDED.deleted_at`
	if _, err := tx.Exec(ctx, rememberQuery, args); err != nil {
		return fmt.Errorf("failed to remember that the score was deleted: %w", err)
	}

	// The metadata goes along with the document: scores.id references
	// score_files on delete cascade.
	if _, err := tx.Exec(ctx, `DELETE FROM score_files WHERE id = @id`, args); err != nil {
		return fmt.Errorf("failed to delete the score: %w", err)
	}

	if err := tx.Commit(ctx); err != nil {
		return fmt.Errorf("failed to commit the deletion: %w", err)
	}
	return nil
}

// scanSetsOrCollections reads the rows of setsPlayingScoreQuery or
// collectionsHoldingScoreQuery: the ones the caller can read, named, and how
// many there are that they cannot.
func scanSetsOrCollections(rows pgx.Rows) ([]SetOrCollection, int, error) {
	defer rows.Close()

	readable := make([]SetOrCollection, 0)
	others := 0
	for rows.Next() {
		var (
			id         string
			title      string
			isReadable bool
		)
		if err := rows.Scan(&id, &title, &isReadable); err != nil {
			return nil, 0, err
		}
		if !isReadable {
			others++
			continue
		}
		readable = append(readable, SetOrCollection{Id: id, Title: title})
	}
	return readable, others, rows.Err()
}

// A set or collection the caller can read is one they own or one that is
// shared with their verified address: the same rule reading one goes by, so
// that being told a name here tells nobody anything they could not already
// look up. An empty address, the one a caller without a verified address is
// asked with, matches no share.
//
// The title of one they cannot read is not selected at all, so that it cannot
// end up in an answer by mistake.
const setsPlayingScoreQuery = `
	SELECT s.id,
	       CASE WHEN readable THEN s.title ELSE '' END,
	       readable
	FROM (
		SELECT s.id, s.title,
		       (s.owner_subject = @subject
		        OR EXISTS (SELECT 1 FROM set_shares AS sh
		                   WHERE sh.set_id = s.id AND sh.email = @email AND @email <> '')) AS readable
		FROM sets AS s
		WHERE EXISTS (SELECT 1 FROM set_entries AS e WHERE e.set_id = s.id AND e.score_id = @id)
	) AS s
	ORDER BY s.title, s.id
`

const collectionsHoldingScoreQuery = `
	SELECT c.id,
	       CASE WHEN readable THEN c.title ELSE '' END,
	       readable
	FROM (
		SELECT c.id, c.title,
		       (c.owner_subject = @subject
		        OR EXISTS (SELECT 1 FROM collection_shares AS sh
		                   WHERE sh.collection_id = c.id AND sh.email = @email AND @email <> '')) AS readable
		FROM collections AS c
		WHERE EXISTS (SELECT 1 FROM collection_entries AS e WHERE e.collection_id = c.id AND e.score_id = @id)
	) AS c
	ORDER BY c.title, c.id
`

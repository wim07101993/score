package collection

import (
	"context"
	"errors"
	"fmt"
	"log/slog"
	"slices"
	"time"

	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
	slogctx "github.com/veqryn/slog-context"
)

func Delete(ctx context.Context, db *pgxpool.Conn, collectionId string, user User) error {
	slogctx.Info(ctx, "deleting collection", slog.String("collectionId", collectionId))

	tx, err := db.Begin(ctx)
	if err != nil {
		return fmt.Errorf("failed to begin transaction: %w", err)
	}
	defer func() { _ = tx.Rollback(ctx) }()

	args := pgx.NamedArgs{
		"id":            collectionId,
		"owner_subject": user.Subject,
		"now":           time.Now().UTC(),
	}

	if err := lockOwnedCollection(ctx, tx, args); err != nil {
		return err
	}
	if err := moveToDeleted(ctx, tx, args); err != nil {
		return err
	}

	if err := tx.Commit(ctx); err != nil {
		return fmt.Errorf("failed to commit the deletion: %w", err)
	}
	return nil
}

// DeleteWithItsScores deletes the collection the way Delete does, and in the
// same transaction every score in it that is in no set and no other
// collection: its document and its metadata go, and its id is remembered in
// deleted_scores, as when a score is deleted on its own. It answers which of
// the scores were deleted and which were kept for being in a set or in another
// collection, whoever's that is: nothing is taken out of those behind their
// owner's back. Either all of that happens or none of it does.
//
// A book is often uploaded for itself, two hundred scores at once, and is
// wanted gone the same way. Who may delete scores at all is decided before
// this is called, by the role the request carries, as it is for one score.
func DeleteWithItsScores(
	ctx context.Context,
	db *pgxpool.Conn,
	collectionId string,
	user User,
) (deleted []string, kept []string, err error) {
	slogctx.Info(ctx, "deleting collection with its scores", slog.String("collectionId", collectionId))

	tx, err := db.Begin(ctx)
	if err != nil {
		return nil, nil, fmt.Errorf("failed to begin transaction: %w", err)
	}
	defer func() { _ = tx.Rollback(ctx) }()

	args := pgx.NamedArgs{
		"id":            collectionId,
		"owner_subject": user.Subject,
		"now":           time.Now().UTC(),
	}

	if err := lockOwnedCollection(ctx, tx, args); err != nil {
		return nil, nil, err
	}

	// Read under the lock: an entry is only written with the collection
	// locked, so these are all the scores it holds and stay so. Read after the
	// move instead, they would be gone, the entries going with the collection.
	rows, err := tx.Query(ctx, `SELECT DISTINCT score_id FROM collection_entries WHERE collection_id = @id`, args)
	if err != nil {
		return nil, nil, fmt.Errorf("failed to look up the scores in the collection: %w", err)
	}
	scoreIds, err := pgx.CollectRows(rows, pgx.RowTo[string])
	if err != nil {
		return nil, nil, fmt.Errorf("failed to read the scores in the collection: %w", err)
	}

	if err := moveToDeleted(ctx, tx, args); err != nil {
		return nil, nil, err
	}

	// In the same order every time, so that two books sharing a score, deleted
	// at once, wait for each other rather than each holding a score the other
	// is waiting for.
	slices.Sort(scoreIds)
	deleted, kept = make([]string, 0, len(scoreIds)), make([]string, 0)
	for _, scoreId := range scoreIds {
		scoreArgs := pgx.NamedArgs{"score_id": scoreId, "now": args["now"]}

		// Locked the way deleting one score locks it, the document first and
		// the metadata second, and for the same reason: an entry that names a
		// score takes a share of the lock on its row while it is written, so
		// one being put into a set right now is either found below or refused
		// once the score is gone.
		var locked int
		err := tx.QueryRow(ctx, `SELECT 1 FROM score_files WHERE id = @score_id FOR UPDATE`, scoreArgs).Scan(&locked)
		if err != nil {
			return nil, nil, fmt.Errorf("failed to lock the document of score %s: %w", scoreId, err)
		}
		err = tx.QueryRow(ctx, `SELECT 1 FROM scores WHERE id = @score_id FOR UPDATE`, scoreArgs).Scan(&locked)
		if err != nil {
			return nil, nil, fmt.Errorf("failed to lock score %s: %w", scoreId, err)
		}

		// This collection's entries went with it above, so whatever still
		// names the score is somebody's set or another collection.
		const heldElsewhereQuery = `
			SELECT EXISTS (SELECT 1 FROM set_entries WHERE score_id = @score_id)
			    OR EXISTS (SELECT 1 FROM collection_entries WHERE score_id = @score_id)`
		var heldElsewhere bool
		if err := tx.QueryRow(ctx, heldElsewhereQuery, scoreArgs).Scan(&heldElsewhere); err != nil {
			return nil, nil, fmt.Errorf("failed to look up where score %s is: %w", scoreId, err)
		}
		if heldElsewhere {
			kept = append(kept, scoreId)
			continue
		}

		const rememberQuery = `
			INSERT INTO deleted_scores (id, deleted_at)
			VALUES (@score_id, @now)
			ON CONFLICT (id) DO UPDATE SET deleted_at = EXCLUDED.deleted_at`
		if _, err := tx.Exec(ctx, rememberQuery, scoreArgs); err != nil {
			return nil, nil, fmt.Errorf("failed to remember that score %s was deleted: %w", scoreId, err)
		}
		// The metadata goes along with the document: scores.id references
		// score_files on delete cascade.
		if _, err := tx.Exec(ctx, `DELETE FROM score_files WHERE id = @score_id`, scoreArgs); err != nil {
			return nil, nil, fmt.Errorf("failed to delete score %s: %w", scoreId, err)
		}
		deleted = append(deleted, scoreId)
	}

	if err := tx.Commit(ctx); err != nil {
		return nil, nil, fmt.Errorf("failed to commit the deletion: %w", err)
	}
	return deleted, kept, nil
}

// lockOwnedCollection locks the caller's collection for the rest of the
// transaction, and answers ErrCollectionNotFound when it is not theirs.
//
// Locked on its own, before its shares are read: a Save that is sharing it
// right now has to either finish first, so its share is read by moveToDeleted,
// or wait until the collection is gone. Read in the same statement as the
// move, a share added in between would never hear that the collection was
// deleted.
func lockOwnedCollection(ctx context.Context, tx pgx.Tx, args pgx.NamedArgs) error {
	const lockQuery = `
		SELECT 1 FROM collections
		WHERE id = @id AND owner_subject = @owner_subject
		FOR UPDATE`
	var locked int
	err := tx.QueryRow(ctx, lockQuery, args).Scan(&locked)
	switch {
	case errors.Is(err, pgx.ErrNoRows):
		// Either it is not there, already gone, or not theirs. Telling the
		// three apart would say more about other people's collections than it
		// should.
		return ErrCollectionNotFound
	case err != nil:
		return fmt.Errorf("failed to lock the collection: %w", err)
	}
	return nil
}

// moveToDeleted takes the collection out of collections, and with it its
// entries, its shares and how anybody reads them, and remembers in
// deleted_collections that it was there and who has to be told it is gone.
func moveToDeleted(ctx context.Context, tx pgx.Tx, args pgx.NamedArgs) error {
	const moveQuery = `
		INSERT INTO deleted_collections (id, owner_subject, shared_with, deleted_at)
		SELECT id, owner_subject,
		       ARRAY(SELECT email FROM collection_shares WHERE collection_id = @id
		             UNION
		             SELECT email FROM collection_unshares WHERE collection_id = @id),
		       @now
		FROM collections
		WHERE id = @id AND owner_subject = @owner_subject
		ON CONFLICT (id) DO UPDATE SET
			owner_subject = EXCLUDED.owner_subject,
			shared_with = EXCLUDED.shared_with,
			deleted_at = EXCLUDED.deleted_at`

	if _, err := tx.Exec(ctx, moveQuery, args); err != nil {
		return fmt.Errorf("failed to delete the collection: %w", err)
	}

	if _, err := tx.Exec(ctx, `DELETE FROM collections WHERE id = @id`, args); err != nil {
		return fmt.Errorf("failed to delete the collection: %w", err)
	}
	return nil
}

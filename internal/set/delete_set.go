package set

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

func Delete(ctx context.Context, db *pgxpool.Conn, setId string, user User) error {
	slogctx.Info(ctx, "deleting set", slog.String("setId", setId))

	tx, err := db.Begin(ctx)
	if err != nil {
		return fmt.Errorf("failed to begin transaction: %w", err)
	}
	defer func() { _ = tx.Rollback(ctx) }()

	args := pgx.NamedArgs{
		"id":            setId,
		"owner_subject": user.Subject,
		"now":           time.Now().UTC(),
	}

	if err := lockOwnedSet(ctx, tx, args); err != nil {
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

// DeleteWithItsScores deletes the set the way Delete does, and in the same
// transaction every score in it that is in no other set and no collection:
// its document and its metadata go, and its id is remembered in
// deleted_scores, as when a score is deleted on its own. It answers which of
// the scores were deleted and which were kept for being in another set or in
// a collection, whoever's that is: nothing is taken out of those behind their
// owner's back. Either all of that happens or none of it does.
//
// The music of a one-off gig is often uploaded for it, and wanted gone with
// it. An entry on paper has no score, so there is nothing of it to delete; a
// song played twice in the set is one score, deleted once. Who may delete
// scores at all is decided before this is called, by the role the request
// carries, as it is for one score.
func DeleteWithItsScores(
	ctx context.Context,
	db *pgxpool.Conn,
	setId string,
	user User,
) (deleted []string, kept []string, err error) {
	slogctx.Info(ctx, "deleting set with its scores", slog.String("setId", setId))

	tx, err := db.Begin(ctx)
	if err != nil {
		return nil, nil, fmt.Errorf("failed to begin transaction: %w", err)
	}
	defer func() { _ = tx.Rollback(ctx) }()

	args := pgx.NamedArgs{
		"id":            setId,
		"owner_subject": user.Subject,
		"now":           time.Now().UTC(),
	}

	if err := lockOwnedSet(ctx, tx, args); err != nil {
		return nil, nil, err
	}

	// Read under the lock: an entry is only written with the set locked, so
	// these are all the scores it plays and stay so. Read after the move
	// instead, they would be gone, the entries going with the set.
	const scoresQuery = `
		SELECT DISTINCT score_id FROM set_entries
		WHERE set_id = @id AND score_id IS NOT NULL`
	rows, err := tx.Query(ctx, scoresQuery, args)
	if err != nil {
		return nil, nil, fmt.Errorf("failed to look up the scores in the set: %w", err)
	}
	scoreIds, err := pgx.CollectRows(rows, pgx.RowTo[string])
	if err != nil {
		return nil, nil, fmt.Errorf("failed to read the scores in the set: %w", err)
	}

	if err := moveToDeleted(ctx, tx, args); err != nil {
		return nil, nil, err
	}

	// In the same order every time, so that two sets sharing a score, deleted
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

		// This set's entries went with it above, so whatever still names the
		// score is another set or somebody's collection.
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

// lockOwnedSet locks the caller's set for the rest of the transaction, and
// answers ErrSetNotFound when it is not theirs.
//
// Locked on its own, before its shares are read: a Save that is sharing it
// right now has to either finish first, so its share is read by moveToDeleted,
// or wait until the set is gone. Read in the same statement as the move, a
// share added in between would never hear that the set was deleted.
func lockOwnedSet(ctx context.Context, tx pgx.Tx, args pgx.NamedArgs) error {
	const lockQuery = `
		SELECT 1 FROM sets
		WHERE id = @id AND owner_subject = @owner_subject
		FOR UPDATE`
	var locked int
	err := tx.QueryRow(ctx, lockQuery, args).Scan(&locked)
	switch {
	case errors.Is(err, pgx.ErrNoRows):
		// Either it is not there, already gone, or not theirs. Telling the
		// three apart would say more about other people's sets than it
		// should.
		return ErrSetNotFound
	case err != nil:
		return fmt.Errorf("failed to lock the set: %w", err)
	}
	return nil
}

// moveToDeleted takes the set out of sets, and with it its entries, its
// shares and how anybody reads them, and remembers in deleted_sets that it was
// there and who has to be told it is gone.
func moveToDeleted(ctx context.Context, tx pgx.Tx, args pgx.NamedArgs) error {
	const moveQuery = `
		INSERT INTO deleted_sets (id, owner_subject, shared_with, deleted_at)
		SELECT id, owner_subject,
		       ARRAY(SELECT email FROM set_shares WHERE set_id = @id
		             UNION
		             SELECT email FROM set_unshares WHERE set_id = @id),
		       @now
		FROM sets
		WHERE id = @id AND owner_subject = @owner_subject
		ON CONFLICT (id) DO UPDATE SET
			owner_subject = EXCLUDED.owner_subject,
			shared_with = EXCLUDED.shared_with,
			deleted_at = EXCLUDED.deleted_at`

	if _, err := tx.Exec(ctx, moveQuery, args); err != nil {
		return fmt.Errorf("failed to delete the set: %w", err)
	}

	if _, err := tx.Exec(ctx, `DELETE FROM sets WHERE id = @id`, args); err != nil {
		return fmt.Errorf("failed to delete the set: %w", err)
	}
	return nil
}

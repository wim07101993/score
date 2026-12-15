package collection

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

	// Locked on its own, before its shares are read: a Save that is sharing
	// it right now has to either finish first, so its share is read below, or
	// wait until the collection is gone. Read in the same statement as the move,
	// a share added in between would never hear that the collection was deleted.
	const lockQuery = `
		SELECT 1 FROM collections
		WHERE id = @id AND owner_subject = @owner_subject
		FOR UPDATE`
	var locked int
	err = tx.QueryRow(ctx, lockQuery, args).Scan(&locked)
	switch {
	case errors.Is(err, pgx.ErrNoRows):
		// Either it is not there, already gone, or not theirs. Telling the
		// three apart would say more about other people's collections than it
		// should.
		return ErrCollectionNotFound
	case err != nil:
		return fmt.Errorf("failed to lock the collection: %w", err)
	}

	// Who has to hear that it is gone is whoever could be holding a copy: who
	// it is shared with, who was taken off it and has not heard since, and —
	// when it is public, or was made private and the note saying so goes with
	// it now — everybody.
	const moveQuery = `
		INSERT INTO deleted_collections (id, owner_subject, shared_with, was_public, deleted_at)
		SELECT id, owner_subject,
		       ARRAY(SELECT email FROM collection_shares WHERE collection_id = @id
		             UNION
		             SELECT email FROM collection_unshares WHERE collection_id = @id),
		       is_public OR made_private_at IS NOT NULL,
		       @now
		FROM collections
		WHERE id = @id AND owner_subject = @owner_subject
		ON CONFLICT (id) DO UPDATE SET
			owner_subject = EXCLUDED.owner_subject,
			shared_with = EXCLUDED.shared_with,
			was_public = EXCLUDED.was_public,
			deleted_at = EXCLUDED.deleted_at`

	if _, err := tx.Exec(ctx, moveQuery, args); err != nil {
		return fmt.Errorf("failed to delete the collection: %w", err)
	}

	if _, err := tx.Exec(ctx, `DELETE FROM collections WHERE id = @id`, args); err != nil {
		return fmt.Errorf("failed to delete the collection: %w", err)
	}

	if err := tx.Commit(ctx); err != nil {
		return fmt.Errorf("failed to commit the deletion: %w", err)
	}
	return nil
}

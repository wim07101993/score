package collection

import (
	"context"
	"fmt"
	"log/slog"
	"time"

	"score/internal/storage"

	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
	slogctx "github.com/veqryn/slog-context"
)

// MarkFavourite makes the collection one of the caller's favourites. It is theirs
// alone, so it asks no more of them than reading the collection does.
//
// A collection that is not there is ErrCollectionNotFound.
func MarkFavourite(ctx context.Context, db *pgxpool.Conn, collectionId string, user User) error {
	slogctx.Info(ctx, "marking a collection as a favourite", slog.String("collectionId", collectionId))

	const query = `
		INSERT INTO collection_favourites (collection_id, user_subject, is_favourite, last_changed_at)
		SELECT id, @subject, TRUE, @now
		FROM collections
		WHERE id = @id
		ON CONFLICT (collection_id, user_subject) DO UPDATE SET
			is_favourite = EXCLUDED.is_favourite,
			last_changed_at = EXCLUDED.last_changed_at`

	written, err := db.Exec(ctx, query, pgx.NamedArgs{
		"id":      collectionId,
		"subject": user.Subject,
		"now":     time.Now().UTC(),
	})
	if err != nil {
		// The collection was deleted while this was being written.
		if storage.IsForeignKeyViolation(err) {
			return ErrCollectionNotFound
		}
		return fmt.Errorf("failed to mark the collection as a favourite: %w", err)
	}
	if written.RowsAffected() == 0 {
		return ErrCollectionNotFound
	}
	return nil
}

// UnmarkFavourite makes the collection no longer one of the caller's favourites. That
// is remembered rather than the favourite being forgotten, with when it was
// said, so that the caller's other devices hear of it.
//
// A collection that is not there is ErrCollectionNotFound.
func UnmarkFavourite(ctx context.Context, db *pgxpool.Conn, collectionId string, user User) error {
	slogctx.Info(ctx, "marking a collection as no favourite any more", slog.String("collectionId", collectionId))

	const query = `
		INSERT INTO collection_favourites (collection_id, user_subject, is_favourite, last_changed_at)
		SELECT id, @subject, FALSE, @now
		FROM collections
		WHERE id = @id
		ON CONFLICT (collection_id, user_subject) DO UPDATE SET
			is_favourite = EXCLUDED.is_favourite,
			last_changed_at = EXCLUDED.last_changed_at`

	written, err := db.Exec(ctx, query, pgx.NamedArgs{
		"id":      collectionId,
		"subject": user.Subject,
		"now":     time.Now().UTC(),
	})
	if err != nil {
		// The collection was deleted while this was being written.
		if storage.IsForeignKeyViolation(err) {
			return ErrCollectionNotFound
		}
		return fmt.Errorf("failed to mark the collection as no favourite any more: %w", err)
	}
	if written.RowsAffected() == 0 {
		return ErrCollectionNotFound
	}
	return nil
}

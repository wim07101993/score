package collection

import (
	"context"
	"fmt"
	"log/slog"
	"slices"
	"time"

	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
	slogctx "github.com/veqryn/slog-context"
)

func Get(ctx context.Context, db *pgxpool.Conn, collectionId string, user User) (*Collection, error) {
	slogctx.Info(ctx, "getting collection", slog.String("collectionId", collectionId))

	const query = selectCollections + `
		WHERE id = @id`

	rows, err := db.Query(ctx, query, pgx.NamedArgs{
		"id":      collectionId,
		"subject": user.Subject,
		"email":   user.Email,
	})
	if err != nil {
		return nil, fmt.Errorf("failed to query database: %w", err)
	}

	collections, err := scanCollections(rows, user)
	if err != nil {
		return nil, fmt.Errorf("failed to scan collection db row: %w", err)
	}
	if len(collections) == 0 {
		return nil, ErrCollectionNotFound
	}

	if err := fillIn(ctx, db, collections, user); err != nil {
		return nil, fmt.Errorf("failed to read the entries and shares of the collection: %w", err)
	}
	return collections[0], nil
}

func List(
	ctx context.Context,
	db *pgxpool.Conn,
	user User,
	changesSince time.Time,
	changesUntil time.Time,
) ([]*Collection, error) {
	slogctx.Info(ctx, "getting collections")

	const query = selectCollections + `
		WHERE last_changed_at >= @since AND last_changed_at <= @until
		ORDER BY last_changed_at DESC`

	rows, err := db.Query(ctx, query, pgx.NamedArgs{
		"subject": user.Subject,
		"email":   user.Email,
		"since":   changesSince,
		"until":   changesUntil,
	})
	if err != nil {
		return nil, fmt.Errorf("failed to query database: %w", err)
	}

	collections, err := scanCollections(rows, user)
	if err != nil {
		return nil, fmt.Errorf("failed to scan collection db row: %w", err)
	}

	if err := fillIn(ctx, db, collections, user); err != nil {
		return nil, fmt.Errorf("failed to read the entries and shares of the collections: %w", err)
	}

	// The headstones are added after the entries are read, so that nothing is
	// read for them: they say the collection is gone, and nothing about what is
	// in it.
	deleted, err := listDeleted(ctx, db, changesSince, changesUntil)
	if err != nil {
		return nil, err
	}
	if len(deleted) == 0 {
		return collections, nil
	}
	collections = append(collections, deleted...)
	slices.SortStableFunc(collections, func(a, b *Collection) int {
		return b.LastChangedAt.Compare(a.LastChangedAt)
	})
	return collections, nil
}

// listDeleted answers the collections that were deleted within the window, to
// whoever asks: everybody could read them, so any device may hold a copy.
func listDeleted(
	ctx context.Context,
	db *pgxpool.Conn,
	changesSince time.Time,
	changesUntil time.Time,
) ([]*Collection, error) {
	const query = `
		SELECT id, deleted_at
		FROM deleted_collections
		WHERE deleted_at >= @since AND deleted_at <= @until`

	rows, err := db.Query(ctx, query, pgx.NamedArgs{
		"since": changesSince,
		"until": changesUntil,
	})
	if err != nil {
		return nil, fmt.Errorf("failed to query the deleted collections: %w", err)
	}

	deleted, err := scanDeleted(rows)
	if err != nil {
		return nil, fmt.Errorf("failed to scan the deleted collections: %w", err)
	}
	return deleted, nil
}

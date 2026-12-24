package set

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

// MarkFavourite makes the set one of the caller's favourites. It is theirs
// alone, so it asks no more of them than reading the set does.
//
// A set the caller cannot read is ErrSetNotFound, the same as one that is not
// there.
func MarkFavourite(ctx context.Context, db *pgxpool.Conn, setId string, user User) error {
	slogctx.Info(ctx, "marking a set as a favourite", slog.String("setId", setId))

	const query = `
		INSERT INTO set_favourites (set_id, user_subject, is_favourite, last_changed_at)
		SELECT s.id, @subject, TRUE, @now
		FROM sets AS s
		LEFT JOIN set_shares AS sh ON sh.set_id = s.id AND sh.email = @email
		WHERE s.id = @id AND (s.owner_subject = @subject OR sh.email IS NOT NULL)
		ON CONFLICT (set_id, user_subject) DO UPDATE SET
			is_favourite = EXCLUDED.is_favourite,
			last_changed_at = EXCLUDED.last_changed_at`

	written, err := db.Exec(ctx, query, pgx.NamedArgs{
		"id":      setId,
		"subject": user.Subject,
		"email":   user.Email,
		"now":     time.Now().UTC(),
	})
	if err != nil {
		// The set was deleted while this was being written.
		if storage.IsForeignKeyViolation(err) {
			return ErrSetNotFound
		}
		return fmt.Errorf("failed to mark the set as a favourite: %w", err)
	}
	if written.RowsAffected() == 0 {
		return ErrSetNotFound
	}
	return nil
}

// UnmarkFavourite makes the set no longer one of the caller's favourites. That
// is remembered rather than the favourite being forgotten, with when it was
// said, so that the caller's other devices hear of it.
//
// A set the caller cannot read is ErrSetNotFound, the same as one that is not
// there.
func UnmarkFavourite(ctx context.Context, db *pgxpool.Conn, setId string, user User) error {
	slogctx.Info(ctx, "marking a set as no favourite any more", slog.String("setId", setId))

	const query = `
		INSERT INTO set_favourites (set_id, user_subject, is_favourite, last_changed_at)
		SELECT s.id, @subject, FALSE, @now
		FROM sets AS s
		LEFT JOIN set_shares AS sh ON sh.set_id = s.id AND sh.email = @email
		WHERE s.id = @id AND (s.owner_subject = @subject OR sh.email IS NOT NULL)
		ON CONFLICT (set_id, user_subject) DO UPDATE SET
			is_favourite = EXCLUDED.is_favourite,
			last_changed_at = EXCLUDED.last_changed_at`

	written, err := db.Exec(ctx, query, pgx.NamedArgs{
		"id":      setId,
		"subject": user.Subject,
		"email":   user.Email,
		"now":     time.Now().UTC(),
	})
	if err != nil {
		// The set was deleted while this was being written.
		if storage.IsForeignKeyViolation(err) {
			return ErrSetNotFound
		}
		return fmt.Errorf("failed to mark the set as no favourite any more: %w", err)
	}
	if written.RowsAffected() == 0 {
		return ErrSetNotFound
	}
	return nil
}

package score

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

// MarkFavourite makes the score one of the caller's favourites. It is theirs
// alone, so it asks no more of them than reading the score does.
//
// A score that is not there is ErrScoreNotFound.
func MarkFavourite(ctx context.Context, db *pgxpool.Conn, scoreId string, user User) error {
	slogctx.Info(ctx, "marking a score as a favourite", slog.String("scoreId", scoreId))

	const query = `
		INSERT INTO score_favourites (score_id, user_subject, is_favourite, last_changed_at)
		SELECT id, @subject, TRUE, @now
		FROM scores
		WHERE id = @id
		ON CONFLICT (score_id, user_subject) DO UPDATE SET
			is_favourite = EXCLUDED.is_favourite,
			last_changed_at = EXCLUDED.last_changed_at`

	written, err := db.Exec(ctx, query, pgx.NamedArgs{
		"id":      scoreId,
		"subject": user.Subject,
		"now":     time.Now().UTC(),
	})
	if err != nil {
		// The score was deleted while this was being written.
		if storage.IsForeignKeyViolation(err) {
			return ErrScoreNotFound
		}
		return fmt.Errorf("failed to mark the score as a favourite: %w", err)
	}
	if written.RowsAffected() == 0 {
		return ErrScoreNotFound
	}
	return nil
}

// UnmarkFavourite makes the score no longer one of the caller's favourites. That
// is remembered rather than the favourite being forgotten, with when it was
// said, so that the caller's other devices hear of it.
//
// A score that is not there is ErrScoreNotFound.
func UnmarkFavourite(ctx context.Context, db *pgxpool.Conn, scoreId string, user User) error {
	slogctx.Info(ctx, "marking a score as no favourite any more", slog.String("scoreId", scoreId))

	const query = `
		INSERT INTO score_favourites (score_id, user_subject, is_favourite, last_changed_at)
		SELECT id, @subject, FALSE, @now
		FROM scores
		WHERE id = @id
		ON CONFLICT (score_id, user_subject) DO UPDATE SET
			is_favourite = EXCLUDED.is_favourite,
			last_changed_at = EXCLUDED.last_changed_at`

	written, err := db.Exec(ctx, query, pgx.NamedArgs{
		"id":      scoreId,
		"subject": user.Subject,
		"now":     time.Now().UTC(),
	})
	if err != nil {
		// The score was deleted while this was being written.
		if storage.IsForeignKeyViolation(err) {
			return ErrScoreNotFound
		}
		return fmt.Errorf("failed to mark the score as no favourite any more: %w", err)
	}
	if written.RowsAffected() == 0 {
		return ErrScoreNotFound
	}
	return nil
}

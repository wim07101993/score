package score

import (
	"context"
	"fmt"
	"log/slog"
	"time"

	"score/internal/storage"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
	slogctx "github.com/veqryn/slog-context"
)

// CreateLink makes a link to a score that works for the given number of days,
// and answers it. It is ErrScoreNotFound when nothing is stored under the id,
// and *ErrInvalidLink when the link is asked to work for less than MinLinkDays
// or more than MaxLinkDays.
//
// Who may make a link at all is decided before this is called, by the role the
// request carries. The caller is only asked about to keep on record who made
// it.
//
// Every call makes another link. The ones a score already has are left alone,
// and each runs out on its own.
func CreateLink(ctx context.Context, db *pgxpool.Conn, scoreId string, user User, days int) (*Link, error) {
	slogctx.Info(ctx, "creating score link",
		slog.String("scoreId", scoreId), slog.Int("days", days))

	if days < MinLinkDays || days > MaxLinkDays {
		return nil, &ErrInvalidLink{Reason: fmt.Sprintf(
			"a link works for %d to %d days, not for %d", MinLinkDays, MaxLinkDays, days)}
	}

	// To the microsecond, which is what the store keeps of a moment: the link
	// that is answered then runs out exactly when the one that was stored does.
	now := time.Now().UTC().Truncate(time.Microsecond)

	// Nothing sweeps the links on a timer. A link that has run out is already
	// answered as one that is not there, so all that is left of it is a row,
	// and the moment a new row is written is as good a moment as any to let
	// the old ones go.
	_, err := db.Exec(ctx, `DELETE FROM score_links WHERE expires_at <= @now`, pgx.NamedArgs{"now": now})
	if err != nil {
		return nil, fmt.Errorf("failed to forget the links that have run out: %w", err)
	}

	link := &Link{
		// Holding the id is all it takes to read the score, so it has to be
		// one nobody could have guessed: a version 4 uuid, which this library
		// fills from the operating system's source of randomness.
		Id:        uuid.NewString(),
		ScoreId:   scoreId,
		ExpiresAt: now.Add(time.Duration(days) * 24 * time.Hour),
	}

	const insertQuery = `
		INSERT INTO score_links (id, score_id, created_by, created_at, expires_at)
		VALUES (@id, @score_id, @created_by, @now, @expires_at)`
	_, err = db.Exec(ctx, insertQuery, pgx.NamedArgs{
		"id":         link.Id,
		"score_id":   link.ScoreId,
		"created_by": user.Subject,
		"now":        now,
		"expires_at": link.ExpiresAt,
	})
	if err != nil {
		// The only thing a link points at is a score, so a row that points at
		// something missing is a score that is not there.
		if storage.IsForeignKeyViolation(err) {
			return nil, ErrScoreNotFound
		}
		return nil, fmt.Errorf("failed to store the link: %w", err)
	}

	return link, nil
}

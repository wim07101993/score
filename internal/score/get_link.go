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

// GetLink reads a link that still works. It answers ErrLinkNotFound for one
// that has run out as it does for one that never was: see ErrLinkNotFound.
//
// Nobody is asked who they are here. Holding the id is what a link asks of its
// reader, and all it asks.
func GetLink(ctx context.Context, db *pgxpool.Conn, linkId string) (*Link, error) {
	slogctx.Info(ctx, "getting score link", slog.String("linkId", linkId))

	const query = `
		SELECT link.score_id, link.expires_at
		FROM score_links AS link
		WHERE link.id = @id AND link.expires_at > @now`

	link := &Link{Id: linkId}
	err := db.QueryRow(ctx, query, pgx.NamedArgs{
		"id":  linkId,
		"now": time.Now().UTC(),
	}).Scan(&link.ScoreId, &link.ExpiresAt)
	if err != nil {
		if errors.Is(err, pgx.ErrNoRows) {
			return nil, ErrLinkNotFound
		}
		return nil, fmt.Errorf("failed to scan score link db row: %w", err)
	}
	link.ExpiresAt = link.ExpiresAt.UTC()

	return link, nil
}

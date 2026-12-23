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

// Save creates or replaces what a collection is: its title, what it is about, and
// who may change it. What is in it is not touched — that is SaveEntry and
// DeleteEntry, one entry at a time.
//
// A collection that is not there yet belongs to whoever writes it; one that is can
// be written by its owner and the people it is shared with, and is
// ErrNotCollectionEditor for everybody else. Who it is shared with is the
// owner's to say: what anybody else writes about that is left out, since they
// are not told who is on it and could only write it wrong. One that was deleted
// is only brought back by its owner.
//
// It is one transaction: a collection and the addresses it is shared with are
// written together, and half of a replacement is not a collection anybody asked for.
func Save(
	ctx context.Context,
	db *pgxpool.Conn,
	collectionId string,
	user User,
	write WriteCollection,
) error {
	slogctx.Info(ctx, "saving collection", slog.String("collectionId", collectionId))

	tx, err := db.Begin(ctx)
	if err != nil {
		return fmt.Errorf("failed to begin transaction: %w", err)
	}
	defer func() { _ = tx.Rollback(ctx) }()

	// Locked before it is asked whose it is: when its owner is deleting it right
	// now, what is read next is that it was deleted, rather than a collection that
	// somebody it was shared with would bring back by writing it.
	_, err = tx.Exec(ctx, `SELECT 1 FROM collections WHERE id = @id FOR NO KEY UPDATE`,
		pgx.NamedArgs{"id": collectionId})
	if err != nil {
		return fmt.Errorf("failed to lock the collection: %w", err)
	}

	const ownerQuery = `
		SELECT owner_subject,
		       EXISTS (SELECT 1 FROM collection_shares WHERE collection_id = @id AND email = @email) AS shared
		FROM collections WHERE id = @id
		UNION ALL
		SELECT owner_subject, FALSE FROM deleted_collections WHERE id = @id
		LIMIT 1`
	var (
		owner  string
		shared bool
	)
	err = tx.QueryRow(ctx, ownerQuery, pgx.NamedArgs{"id": collectionId, "email": user.Email}).
		Scan(&owner, &shared)
	switch {
	case errors.Is(err, pgx.ErrNoRows):
		// A collection that is not there yet belongs to whoever is creating it.
		owner = user.Subject
	case err != nil:
		return fmt.Errorf("failed to look up the owner of the collection: %w", err)
	case owner != user.Subject && !shared:
		return ErrNotCollectionEditor
	}

	const upsertQuery = `
		INSERT INTO collections (id, owner_subject, title, description, lastChangedAt)
		VALUES (@id, @owner_subject, @title, @description, @lastChangedAt)
		ON CONFLICT (id) DO UPDATE SET
			title = EXCLUDED.title,
			description = EXCLUDED.description,
			lastChangedAt = EXCLUDED.lastChangedAt`

	now := time.Now().UTC()
	_, err = tx.Exec(ctx, upsertQuery, pgx.NamedArgs{
		"id":            collectionId,
		"owner_subject": owner,
		"title":         write.Title,
		"description":   write.Description,
		"lastChangedAt": now,
	})
	if err != nil {
		return fmt.Errorf("failed to save the collection: %w", err)
	}

	// Writing a collection that had been deleted brings it back, with nothing
	// in it.
	_, err = tx.Exec(ctx, `DELETE FROM deleted_collections WHERE id = @id`, pgx.NamedArgs{"id": collectionId})
	if err != nil {
		return fmt.Errorf("failed to bring the collection back: %w", err)
	}

	// The entries are left exactly as they are. What is in the collection is a
	// resource of its own — one entry at a time, at
	// /collections/{collectionId}/entries/{entryId} — so correcting a title is
	// correcting a title, and a client that has not looked at the collection in
	// a while cannot empty it by saying nothing about it.

	if owner == user.Subject {
		_, err = tx.Exec(ctx, `DELETE FROM collection_shares WHERE collection_id = @collection_id`,
			pgx.NamedArgs{"collection_id": collectionId})
		if err != nil {
			return fmt.Errorf("failed to clear the shares of the collection: %w", err)
		}
		for _, email := range normalizedShares(write.SharedWith, user.Email) {
			_, err = tx.Exec(ctx,
				`INSERT INTO collection_shares (collection_id, email) VALUES (@collection_id, @email) ON CONFLICT DO NOTHING`,
				pgx.NamedArgs{"collection_id": collectionId, "email": email})
			if err != nil {
				return fmt.Errorf("failed to share the collection: %w", err)
			}
		}
	}

	if err := tx.Commit(ctx); err != nil {
		return fmt.Errorf("failed to commit the collection: %w", err)
	}
	return nil
}

// validateTransposition holds both halves of a transposition to the range the
// player offers: the entry's, which is where the group plays a piece, and the
// view's, which is how far one player reads it from there.
func validateTransposition(semitones int, what string) error {
	if semitones < MinTransposition || semitones > MaxTransposition {
		return &ErrInvalidCollection{Reason: fmt.Sprintf(
			"%s is transposed by %d semitones, which is outside the range %d..%d",
			what, semitones, MinTransposition, MaxTransposition)}
	}
	return nil
}

// normalizedShares tidies the addresses a collection is shared with: they are
// lowered so that looking one up is a plain comparison, blanks are dropped, and
// the owner is not shared with, since they may change it already.
func normalizedShares(emails []string, ownerEmail string) []string {
	seen := make(map[string]struct{}, len(emails))
	shares := make([]string, 0, len(emails))

	for _, email := range emails {
		normalized := NormalizeEmail(email)
		if normalized == "" || normalized == ownerEmail {
			continue
		}
		if _, duplicate := seen[normalized]; duplicate {
			continue
		}
		seen[normalized] = struct{}{}
		shares = append(shares, normalized)
	}
	return shares
}

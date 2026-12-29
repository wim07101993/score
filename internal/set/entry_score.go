package set

import (
	"context"
	"errors"
	"fmt"
	"log/slog"

	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
	slogctx "github.com/veqryn/slog-context"
)

// GetEntryScore reads the music of an entry as the set plays it, which is not
// what the library has when the score was changed after it was put in the set.
//
// A set the caller cannot read, an entry that is not in the set named, and one
// that has no score are all ErrSetEntryNotFound.
func GetEntryScore(
	ctx context.Context,
	db *pgxpool.Conn,
	setId string,
	entryId string,
	user User,
) (string, error) {
	slogctx.Info(ctx, "getting the score of a set entry",
		slog.String("setId", setId), slog.String("entryId", entryId))

	const query = `
		SELECT n.content
		FROM set_entry_snapshots AS n
		JOIN set_entries AS e ON e.id = n.entry_id
		JOIN sets AS s ON s.id = e.set_id
		LEFT JOIN set_shares AS sh ON sh.set_id = s.id AND sh.email = @email
		WHERE e.id = @entry_id
			AND e.set_id = @set_id
			AND (s.owner_subject = @subject OR sh.email IS NOT NULL)`

	var content string
	err := db.QueryRow(ctx, query, pgx.NamedArgs{
		"entry_id": entryId,
		"set_id":   setId,
		"subject":  user.Subject,
		"email":    user.Email,
	}).Scan(&content)
	switch {
	case errors.Is(err, pgx.ErrNoRows):
		return "", ErrSetEntryNotFound
	case err != nil:
		return "", fmt.Errorf("failed to read the score of the entry: %w", err)
	}
	return content, nil
}

// UpdateEntryScore has an entry play its score as the library has it now, and
// hands the entry back as it now reads.
//
// What the players drew on it stays: most changes to a score are corrections,
// and a stroke is held to a measure rather than to the document.
//
// Only the owner of a set can do so, as it changes what everybody plays. It is
// ErrSetNotFound for a set that is not there, ErrNotSetOwner for one that is
// somebody else's, and ErrSetEntryNotFound for an entry that is not in the set
// that was named or has no score.
func UpdateEntryScore(
	ctx context.Context,
	db *pgxpool.Conn,
	setId string,
	entryId string,
	user User,
) (*Entry, error) {
	slogctx.Info(ctx, "updating the score of a set entry",
		slog.String("setId", setId), slog.String("entryId", entryId))

	tx, err := db.Begin(ctx)
	if err != nil {
		return nil, fmt.Errorf("failed to begin transaction: %w", err)
	}
	defer func() { _ = tx.Rollback(ctx) }()

	if err := requireOwnedSet(ctx, tx, setId, user); err != nil {
		return nil, err
	}

	const query = `
		INSERT INTO set_entry_snapshots (entry_id, digest, content)
		SELECT e.id, f.digest, f.content
		FROM set_entries AS e
		JOIN score_files AS f ON f.id = e.score_id
		WHERE e.id = @entry_id AND e.set_id = @set_id AND f.digest IS NOT NULL
		ON CONFLICT (entry_id) DO UPDATE SET
			digest = EXCLUDED.digest,
			content = EXCLUDED.content`
	written, err := tx.Exec(ctx, query, pgx.NamedArgs{"entry_id": entryId, "set_id": setId})
	if err != nil {
		return nil, fmt.Errorf("failed to update the score of the entry: %w", err)
	}
	if written.RowsAffected() == 0 {
		return nil, ErrSetEntryNotFound
	}

	if err := touchSet(ctx, tx, setId); err != nil {
		return nil, err
	}
	if err := tx.Commit(ctx); err != nil {
		return nil, fmt.Errorf("failed to commit the score of the entry: %w", err)
	}

	updated, err := Get(ctx, db, setId, user)
	if err != nil {
		return nil, err
	}
	for _, entry := range updated.Entries {
		if entry.Id == entryId {
			return &entry, nil
		}
	}
	return nil, ErrSetEntryNotFound
}

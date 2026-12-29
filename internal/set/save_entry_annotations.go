package set

import (
	"context"
	"encoding/json"
	"fmt"
	"log/slog"
	"time"

	"score/internal/storage"

	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgxpool"
	slogctx "github.com/veqryn/slog-context"
)

// SaveEntryAnnotations stores what one player has pencilled on the music of one
// entry of a set, replacing whatever they had drawn before.
//
// It is theirs alone, so anyone who can read the set can draw on their own copy
// of it. An entry without a stroke left keeps its row: when it was erased is
// what tells the player's other devices that it was.
//
// A set the caller cannot read, and an entry that is not in the set named, are
// both ErrSetEntryNotFound.
func SaveEntryAnnotations(
	ctx context.Context,
	db *pgxpool.Conn,
	setId string,
	entryId string,
	user User,
	strokes []Stroke,
) error {
	slogctx.Info(ctx, "saving what the caller drew on a set entry",
		slog.String("setId", setId), slog.String("entryId", entryId),
		slog.Int("strokes", len(strokes)))

	encoded, err := json.Marshal(strokes)
	if err != nil {
		return fmt.Errorf("failed to encode the strokes: %w", err)
	}

	const query = `
		INSERT INTO set_entry_annotations (entry_id, user_subject, strokes, last_changed_at)
		SELECT e.id, @subject, @strokes::jsonb, @now
		FROM set_entries AS e
		JOIN sets AS s ON s.id = e.set_id
		LEFT JOIN set_shares AS sh ON sh.set_id = s.id AND sh.email = @email
		WHERE e.id = @entry_id
			AND e.set_id = @set_id
			AND (s.owner_subject = @subject OR sh.email IS NOT NULL)
		ON CONFLICT (entry_id, user_subject) DO UPDATE SET
			strokes = EXCLUDED.strokes,
			last_changed_at = EXCLUDED.last_changed_at`

	written, err := db.Exec(ctx, query, pgx.NamedArgs{
		"entry_id": entryId,
		"set_id":   setId,
		"subject":  user.Subject,
		"email":    user.Email,
		"strokes":  string(encoded),
		"now":      time.Now().UTC(),
	})
	if err != nil {
		// The entry was taken out while this was being written.
		if storage.IsForeignKeyViolation(err) {
			return ErrSetEntryNotFound
		}
		return fmt.Errorf("failed to save the strokes: %w", err)
	}
	if written.RowsAffected() == 0 {
		return ErrSetEntryNotFound
	}
	return nil
}

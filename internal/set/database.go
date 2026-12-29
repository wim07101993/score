package set

import (
	"context"
	"strings"
	"time"

	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgtype"
	"github.com/jackc/pgx/v5/pgxpool"
)

// User is who is asking after a set. A set belongs to someone by subject and is
// shared with them by address, so telling what someone may see takes both.
//
// It is this package's own idea of a caller rather than the one the auth layer
// hands around, so that nothing down here has to know how somebody proved who
// they are. Build one with NewUser rather than by hand: the address has to be
// in the form shares are compared in, and NewUser is what puts it there.
type User struct {
	Subject string
	Email   string
}

func NewUser(subject, email string) User {
	return User{Subject: subject, Email: NormalizeEmail(email)}
}

func NormalizeEmail(email string) string {
	return strings.ToLower(strings.TrimSpace(email))
}

// selectSets is the head of both the lookup of one set and the listing of a
// window of them: they select the same columns, in the order scanSets reads
// them, and differ only in what they filter by.
//
// The join on shares is what makes one readable: a row survives it when the
// caller owns the set or their address is on it, which the clauses below ask
// as `shared`.
//
// Whether the set has a poster is all the set says about it: the picture, and
// the digest a client tells it apart by, stay in set_posters until somebody
// asks for the poster by itself.
//
// A set is last changed at the latest of five moments, and which five depends
// on who is asking. One is when the set itself was written, and one when a score
// in it was, as there can be a newer version of it than the set plays: both are
// the same for everybody. The others are when the caller last said something about how
// they look at one of its entries, when they last drew on the music of one, and
// when they last made the set a favourite or no longer one, which are theirs
// alone. A sync asks for everything that
// changed for the caller since it last asked, and what they said on another
// device is exactly that — while somebody else saying theirs is not, and does
// not turn up here. GREATEST passes over the ones the caller never said.
const selectSets = `
	SELECT id, owner_subject, title, description, has_poster, is_favourite, last_changed_at
	FROM (
		SELECT s.id, s.owner_subject, s.title, s.description,
		       EXISTS (SELECT 1 FROM set_posters AS p WHERE p.set_id = s.id) AS has_poster,
		       (sh.email IS NOT NULL) AS shared,
		       COALESCE(f.is_favourite, FALSE) AS is_favourite,
		       GREATEST(s.lastChangedAt, sc.last_changed_at, v.last_changed_at, a.last_changed_at, f.last_changed_at) AS last_changed_at
		FROM sets AS s
		LEFT JOIN set_shares AS sh ON sh.set_id = s.id AND sh.email = @email
		LEFT JOIN set_favourites AS f ON f.set_id = s.id AND f.user_subject = @subject
		LEFT JOIN LATERAL (
			SELECT max(score.lastChangedAt) AS last_changed_at
			FROM scores AS score
			JOIN set_entries AS e ON e.score_id = score.id
			WHERE e.set_id = s.id
		) AS sc ON TRUE
		LEFT JOIN LATERAL (
			SELECT max(ev.last_changed_at) AS last_changed_at
			FROM set_entry_views AS ev
			JOIN set_entries AS e ON e.id = ev.entry_id
			WHERE e.set_id = s.id AND ev.user_subject = @subject
		) AS v ON TRUE
		LEFT JOIN LATERAL (
			SELECT max(ea.last_changed_at) AS last_changed_at
			FROM set_entry_annotations AS ea
			JOIN set_entries AS e ON e.id = ea.entry_id
			WHERE e.set_id = s.id AND ea.user_subject = @subject
		) AS a ON TRUE
	) AS sets_for_caller`

func scanSets(rows pgx.Rows, user User) ([]*Set, error) {
	defer rows.Close()

	sets := make([]*Set, 0)
	for rows.Next() {
		var (
			id            string
			ownerSubject  string
			title         string
			description   string
			hasPoster     bool
			isFavourite   bool
			lastChangedAt time.Time
		)
		if err := rows.Scan(&id, &ownerSubject, &title, &description, &hasPoster, &isFavourite, &lastChangedAt); err != nil {
			return nil, err
		}

		// The store hands a moment back in whatever zone the process runs in.
		// Which one that is says nothing about the set, and letting it through
		// would have the same set read differently from one deployment to the
		// next, so it is said in UTC and the instant is what is left.
		lastChangedAt = lastChangedAt.UTC()

		sets = append(sets, &Set{
			Id:            id,
			Title:         title,
			Description:   description,
			Entries:       make([]Entry, 0),
			SharedWith:    make([]string, 0),
			IsOwner:       ownerSubject == user.Subject,
			HasPoster:     hasPoster,
			IsFavourite:   isFavourite,
			LastChangedAt: lastChangedAt,
		})
	}
	return sets, rows.Err()
}

func scanDeleted(rows pgx.Rows) ([]*Set, error) {
	defer rows.Close()

	deleted := make([]*Set, 0)
	for rows.Next() {
		var (
			id        string
			deletedAt time.Time
		)
		if err := rows.Scan(&id, &deletedAt); err != nil {
			return nil, err
		}
		deletedAt = deletedAt.UTC()
		deleted = append(deleted, &Set{
			Id:            id,
			Entries:       make([]Entry, 0),
			SharedWith:    make([]string, 0),
			LastChangedAt: deletedAt,
			DeletedAt:     &deletedAt,
		})
	}
	return deleted, rows.Err()
}

// fillIn reads the entries and shares of the given sets. It is one query for
// all of them rather than one per set, so that listing a window costs the same
// three round trips however many sets are in it.
func fillIn(ctx context.Context, db *pgxpool.Conn, sets []*Set, user User) error {
	if len(sets) == 0 {
		return nil
	}

	byId := make(map[string]*Set, len(sets))
	ids := make([]string, 0, len(sets))
	for _, s := range sets {
		byId[s.Id] = s
		ids = append(ids, s.Id)
	}

	// The joins are what make a view and the strokes the caller's own: they match
	// on the subject of whoever is asking, so a player is handed what they said
	// and drew and nothing about what anybody else did. An entry nobody has looked
	// at differently has no row at all, and the coalesced defaults are the view
	// every entry starts with — as written, every part on screen, nothing drawn.
	const entriesQuery = `
		SELECT e.set_id, e.id, e.score_id, e.description, e.position, e.transposition,
		       COALESCE(v.transposition, 0), COALESCE(v.hidden_parts, '{}'), COALESCE(v.zoom, 1),
		       COALESCE(a.strokes, '[]'),
		       n.digest, COALESCE(n.digest <> f.digest, FALSE)
		FROM set_entries AS e
		LEFT JOIN set_entry_snapshots AS n ON n.entry_id = e.id
		LEFT JOIN score_files AS f ON f.id = e.score_id
		LEFT JOIN set_entry_views AS v ON v.entry_id = e.id AND v.user_subject = @subject
		LEFT JOIN set_entry_annotations AS a ON a.entry_id = e.id AND a.user_subject = @subject
		WHERE e.set_id = ANY(@ids)
		ORDER BY e.set_id, e.position`

	rows, err := db.Query(ctx, entriesQuery, pgx.NamedArgs{"ids": ids, "subject": user.Subject})
	if err != nil {
		return err
	}
	for rows.Next() {
		var (
			setId             string
			entry             Entry
			position          int32
			transposition     int16
			viewTransposition int16
			hiddenParts       pgtype.Array[string]
			zoom              float32
		)
		if err := rows.Scan(&setId, &entry.Id, &entry.ScoreId, &entry.Description, &position,
			&transposition, &viewTransposition, &hiddenParts, &zoom, &entry.Strokes,
			&entry.ScoreDigest, &entry.HasNewerScore); err != nil {
			rows.Close()
			return err
		}
		entry.Position = int(position)
		entry.Transposition = int(transposition)
		entry.View = EntryView{
			Transposition: int(viewTransposition),
			HiddenParts:   emptyWhenNil(hiddenParts.Elements),
			Zoom:          float64(zoom),
		}

		if s := byId[setId]; s != nil {
			s.Entries = append(s.Entries, entry)
		}
	}
	rows.Close()
	if err := rows.Err(); err != nil {
		return err
	}

	// Who else a set is shared with is only the owner's business, which is what
	// the join on owner_subject says: for a set that is merely shared with the
	// caller, no row comes back and SharedWith stays empty.
	const sharesQuery = `
		SELECT sh.set_id, sh.email
		FROM set_shares AS sh
		JOIN sets AS s ON s.id = sh.set_id
		WHERE sh.set_id = ANY(@ids) AND s.owner_subject = @subject
		ORDER BY sh.email`

	shareRows, err := db.Query(ctx, sharesQuery, pgx.NamedArgs{"ids": ids, "subject": user.Subject})
	if err != nil {
		return err
	}
	defer shareRows.Close()
	for shareRows.Next() {
		var setId, email string
		if err := shareRows.Scan(&setId, &email); err != nil {
			return err
		}
		if s := byId[setId]; s != nil {
			s.SharedWith = append(s.SharedWith, email)
		}
	}
	return shareRows.Err()
}

// emptyWhenNil keeps an absent list an empty list rather than a null, so that a
// client never has to tell the two apart.
func emptyWhenNil(values []string) []string {
	if values == nil {
		return []string{}
	}
	return values
}

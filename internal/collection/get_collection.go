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
		WHERE id = @id
			AND (owner_subject = @subject OR shared OR is_public)`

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
		WHERE (owner_subject = @subject OR shared OR is_public)
			AND last_changed_at >= @since AND last_changed_at <= @until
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
	unshared, err := listUnshared(ctx, db, user, changesSince, changesUntil)
	if err != nil {
		return nil, err
	}
	madePrivate, err := listMadePrivate(ctx, db, user, changesSince, changesUntil)
	if err != nil {
		return nil, err
	}
	deleted, err := listDeleted(ctx, db, user, changesSince, changesUntil)
	if err != nil {
		return nil, err
	}
	if len(unshared) == 0 && len(madePrivate) == 0 && len(deleted) == 0 {
		return collections, nil
	}
	collections = append(collections, unshared...)
	collections = append(collections, madePrivate...)
	collections = append(collections, deleted...)
	slices.SortStableFunc(collections, func(a, b *Collection) int {
		return b.LastChangedAt.Compare(a.LastChangedAt)
	})
	return collections, nil
}

// listUnshared answers the collections the caller's address was taken off
// within the window, each as a headstone: the collection as the listing answers
// one that was deleted, gone from the moment the address was taken off.
//
// To the person who was taken off, that is what happened — the collection is
// gone — and saying it the same way means a client that already knows what to
// do with a deleted collection knows what to do with this one. Without it the
// collection would simply stop turning up, and a device holding a copy would go
// on holding it for good, since nothing would ever say otherwise.
//
// Only the id and the moment are real. The title and what is in it are left
// empty: the caller is no longer somebody the collection is shared with, and
// what it has been called since is none of their business. A device dropping a
// collection it is told is gone has no use for what is in it anyway.
//
// A collection the caller owns, or is on again, is not a headstone: re-sharing
// forgets the note, and an owner is never on the list of their own collections
// in the first place, but either would put the collection in the answer twice.
// Neither is one that is public: the caller can still read it, and it is in the
// answer whole.
//
// Nor is one that was made private after the address was taken off it. Then the
// later of the two is what their devices have not heard about yet, and that is
// listMadePrivate's headstone; two of them would put the collection in the
// answer twice. When both happened in the same write this one is kept, since it
// is the one that is about the caller.
func listUnshared(
	ctx context.Context,
	db *pgxpool.Conn,
	user User,
	changesSince time.Time,
	changesUntil time.Time,
) ([]*Collection, error) {
	const query = `
		SELECT u.collection_id, u.unshared_at
		FROM collection_unshares AS u
		JOIN collections AS c ON c.id = u.collection_id
		WHERE u.email = @email
			AND c.owner_subject <> @subject
			AND NOT c.is_public
			AND (c.made_private_at IS NULL OR u.unshared_at >= c.made_private_at)
			AND NOT EXISTS (
				SELECT 1 FROM collection_shares AS sh
				WHERE sh.collection_id = u.collection_id AND sh.email = @email)
			AND u.unshared_at >= @since AND u.unshared_at <= @until`

	rows, err := db.Query(ctx, query, pgx.NamedArgs{
		"subject": user.Subject,
		"email":   user.Email,
		"since":   changesSince,
		"until":   changesUntil,
	})
	if err != nil {
		return nil, fmt.Errorf("failed to query the collections the caller was taken off: %w", err)
	}

	unshared, err := scanDeleted(rows)
	if err != nil {
		return nil, fmt.Errorf("failed to scan the collections the caller was taken off: %w", err)
	}
	return unshared, nil
}

// listMadePrivate answers the collections that were made private within the
// window and that the caller could only read because they were public, each as
// a headstone, for the same reason listUnshared answers the ones their address
// was taken off: to them the collection is gone, and a device holding a copy
// has to hear it.
//
// Who could read it because it was public is everybody, so there is no list of
// them to look the caller up in. It is the other way round: everybody is told,
// except the owner and whoever is on the list of addresses, who can still read
// it. A device that never had the collection is told about something it does
// not hold, and dropping what is not there is nothing.
//
// Making it public again forgets the moment, so a collection that is public is
// never here; it is asked all the same, for the same reason listUnshared asks
// whether the caller is on the list again. One the caller was taken off after it
// was made private is left to listUnshared, whose moment is the later one.
func listMadePrivate(
	ctx context.Context,
	db *pgxpool.Conn,
	user User,
	changesSince time.Time,
	changesUntil time.Time,
) ([]*Collection, error) {
	const query = `
		SELECT c.id, c.made_private_at
		FROM collections AS c
		WHERE c.made_private_at IS NOT NULL
			AND NOT c.is_public
			AND c.owner_subject <> @subject
			AND NOT EXISTS (
				SELECT 1 FROM collection_shares AS sh
				WHERE sh.collection_id = c.id AND sh.email = @email)
			AND NOT EXISTS (
				SELECT 1 FROM collection_unshares AS u
				WHERE u.collection_id = c.id AND u.email = @email
					AND u.unshared_at >= c.made_private_at)
			AND c.made_private_at >= @since AND c.made_private_at <= @until`

	rows, err := db.Query(ctx, query, pgx.NamedArgs{
		"subject": user.Subject,
		"email":   user.Email,
		"since":   changesSince,
		"until":   changesUntil,
	})
	if err != nil {
		return nil, fmt.Errorf("failed to query the collections that were made private: %w", err)
	}

	madePrivate, err := scanDeleted(rows)
	if err != nil {
		return nil, fmt.Errorf("failed to scan the collections that were made private: %w", err)
	}
	return madePrivate, nil
}

// listDeleted answers the collections that were deleted within the window: to
// their owner, to whoever they were shared with, and to everybody when they were
// ever public, since anybody could be holding a copy of one of those.
func listDeleted(
	ctx context.Context,
	db *pgxpool.Conn,
	user User,
	changesSince time.Time,
	changesUntil time.Time,
) ([]*Collection, error) {
	const query = `
		SELECT id, deleted_at
		FROM deleted_collections
		WHERE (owner_subject = @subject OR @email = ANY(shared_with) OR was_public)
			AND deleted_at >= @since AND deleted_at <= @until`

	rows, err := db.Query(ctx, query, pgx.NamedArgs{
		"subject": user.Subject,
		"email":   user.Email,
		"since":   changesSince,
		"until":   changesUntil,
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

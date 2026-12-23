//go:build integration

package integration_test

import (
	"testing"
	"time"

	"score/test/integration_test/helpers"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5"
	"github.com/stretchr/testify/assert"
	"github.com/stretchr/testify/require"
)

// TestMigrationsCanBeRolledBackAndReapplied exercises the down migrations,
// which nothing else ever runs. It works on a database of its own so a broken
// rollback cannot take the rest of the suite with it.
func TestMigrationsCanBeRolledBackAndReapplied(t *testing.T) {
	t.Parallel()

	databaseUrl, stop, err := helpers.StartEmbeddedPostgres()
	require.NoError(t, err)
	defer stop()

	harness := helpers.NewHarness(databaseUrl)

	migrator := helpers.Ensure(t, harness.Migrate, "migrate")
	defer func() {
		require.NoError(t, migrator.Cleanup())
	}()

	require.NoError(t, migrator.Dependency.Up(), "failed to apply the migrations")
	assert.NoError(t, migrator.Dependency.Down(), "failed to roll every migration back")
	assert.NoError(t, migrator.Dependency.Up(), "failed to re-apply the migrations after a rollback")
}

// A collection from when they were shared by address has never been told to
// most devices, and a device only asks for what changed since it last asked. So
// it has to count as changed by the migration that makes it everybody's.
func TestMakingCollectionsPublicBringsTheOldOnesToEveryDevice(t *testing.T) {
	t.Parallel()

	databaseUrl, stop, err := helpers.StartEmbeddedPostgres()
	require.NoError(t, err)
	defer stop()

	migrator := helpers.Ensure(t, helpers.NewHarness(databaseUrl).Migrate, "migrate")
	defer func() {
		require.NoError(t, migrator.Cleanup())
	}()
	require.NoError(t, migrator.Dependency.Migrate(20))

	db, err := pgx.Connect(t.Context(), databaseUrl)
	require.NoError(t, err)
	defer func() { _ = db.Close(t.Context()) }()

	collectionId, deletedId := uuid.New(), uuid.New()
	_, err = db.Exec(t.Context(), `
		INSERT INTO collections (id, owner_subject, title, description, lastChangedAt)
		VALUES ($1, 'owner', 'Standards', '', '2026-01-01T00:00:00Z')`, collectionId)
	require.NoError(t, err)
	_, err = db.Exec(t.Context(), `
		INSERT INTO collection_shares (collection_id, email) VALUES ($1, 'bas@example.com')`, collectionId)
	require.NoError(t, err)
	_, err = db.Exec(t.Context(), `
		INSERT INTO deleted_collections (id, owner_subject, shared_with, deleted_at)
		VALUES ($1, 'owner', '{bas@example.com}', '2026-01-01T00:00:00Z')`, deletedId)
	require.NoError(t, err)

	require.NoError(t, migrator.Dependency.Up())

	var (
		title         string
		lastChangedAt time.Time
	)
	require.NoError(t, db.QueryRow(t.Context(),
		`SELECT title, lastChangedAt FROM collections WHERE id = $1`, collectionId).
		Scan(&title, &lastChangedAt))
	assert.Equal(t, "Standards", title)
	assert.WithinDuration(t, time.Now(), lastChangedAt, time.Minute,
		"a device that synced before the migration should be told about the collection after it")

	var deletedAt time.Time
	require.NoError(t, db.QueryRow(t.Context(),
		`SELECT deleted_at FROM deleted_collections WHERE id = $1`, deletedId).Scan(&deletedAt),
		"a collection that was deleted should still be known to be")
	assert.Equal(t, 2026, deletedAt.UTC().Year())
}

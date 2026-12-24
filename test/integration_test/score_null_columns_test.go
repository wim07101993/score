//go:build integration

package integration_test

import (
	"testing"

	"score/internal/api"
	"score/internal/auth"
	"score/test/integration_test/helpers"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5/pgxpool"
	"github.com/stretchr/testify/assert"
	"github.com/stretchr/testify/require"
)

// nullColumnsQuery says, for every nullable column of a score that holds
// something the score may not have, whether it is NULL.
const nullColumnsQuery = `
	SELECT
		work_number IS NULL,
		movement_number IS NULL,
		movement_title IS NULL,
		creators_composers IS NULL,
		creators_lyricists IS NULL,
		languages IS NULL,
		instruments IS NULL,
		tags IS NULL,
		copyright IS NULL,
		genres IS NULL
	FROM scores
	WHERE id = $1
`

var nullableColumns = []string{
	"work_number", "movement_number", "movement_title",
	"creators_composers", "creators_lyricists", "languages", "instruments", "tags",
	"copyright", "genres",
}

// nullColumnsOf is, for every column of nullableColumns, whether it is NULL for
// the score.
func nullColumnsOf(t *testing.T, pool *pgxpool.Pool, scoreId uuid.UUID) map[string]bool {
	t.Helper()
	isNull := make([]bool, len(nullableColumns))
	targets := make([]any, len(isNull))
	for i := range isNull {
		targets[i] = &isNull[i]
	}
	require.NoError(t, pool.QueryRow(t.Context(), nullColumnsQuery, scoreId).Scan(targets...))

	columns := make(map[string]bool, len(nullableColumns))
	for i, column := range nullableColumns {
		columns[column] = isNull[i]
	}
	return columns
}

func TestWhatAnUploadDoesNotHaveIsStoredAsNull(t *testing.T) {
	t.Parallel()

	h := harness.NewScope()
	idp := helpers.Ensure(t, h.IdentityProvider, "idp")
	client := helpers.Ensure(t, h.ApiClient, "ApiClient")
	client.Security.Token = idp.IssueToken(t, auth.RoleScoreViewer, auth.RoleScoreEditor)
	pool := helpers.Ensure(t, h.PgxPool, "database pool")

	// A title and nothing else: no numbers, no creators, no lyrics, no
	// instrument sounds, no rights.
	scoreId := uuid.New()
	helpers.MustPutScore(t, client, scoreId, helpers.MusicXmlTitled("Only a title"))

	for column, isNull := range nullColumnsOf(t, pool, scoreId) {
		assert.Truef(t, isNull, "%s should be NULL", column)
	}

	score := mustGetScore(t, client, scoreId)
	assert.Equal(t, "", score.Work.Number)
	assert.Equal(t, "", score.Movement.Title)
	assert.Equal(t, "", score.Movement.Number)
	assert.Equal(t, []string{}, score.Creators.Composers)
	assert.Equal(t, []string{}, score.Creators.Lyricists)
	assert.Equal(t, []string{}, score.Languages)
	assert.Equal(t, []string{}, score.Instruments)
	assert.Equal(t, []string{}, score.Tags)
	assert.Equal(t, "", score.Copyright)
	assert.Equal(t, []string{}, score.Genres)
}

func TestWhatACorrectionLeavesEmptyIsStoredAsNull(t *testing.T) {
	t.Parallel()

	h := harness.NewScope()
	idp := helpers.Ensure(t, h.IdentityProvider, "idp")
	client := helpers.Ensure(t, h.ApiClient, "ApiClient")
	client.Security.Token = idp.IssueToken(t, auth.RoleScoreViewer, auth.RoleScoreEditor)
	pool := helpers.Ensure(t, h.PgxPool, "database pool")

	scoreId := uuid.New()
	helpers.MustPutScore(t, client, scoreId, helpers.MusicXmlWithWorkAndMovement)

	corrected := mustPutScoreMetadata(t, client, scoreId, &api.WriteScoreMetadata{
		Work:      api.WriteScoreMetadataWork{Title: "Work title", Number: " "},
		Creators:  api.WriteScoreMetadataCreators{Composers: []string{}, Lyricists: []string{""}},
		Languages: []string{},
		Genres:    []string{},
		Tags:      []string{},
	})

	assert.Equal(t, map[string]bool{
		"work_number":        true,
		"movement_number":    true,
		"movement_title":     true,
		"creators_composers": true,
		"creators_lyricists": true,
		"languages":          true,
		// Read out of the music, and not corrected.
		"instruments": false,
		"tags":        true,
		"copyright":   true,
		"genres":      true,
	}, nullColumnsOf(t, pool, scoreId))
	assert.Equal(t, corrected, mustGetScore(t, client, scoreId))
}

// TestWhatScoresStoredBeforeDoNotHaveIsMadeNull is the migration that brought
// the scores already stored in line: what they did not have was written as an
// empty text or an empty list, and is NULL afterwards.
func TestWhatScoresStoredBeforeDoNotHaveIsMadeNull(t *testing.T) {
	t.Parallel()

	databaseUrl, stop, err := helpers.StartEmbeddedPostgres()
	require.NoError(t, err)
	defer stop()

	own := helpers.NewHarness(databaseUrl)
	migrator := helpers.Ensure(t, own.Migrate, "migrate")
	defer func() {
		require.NoError(t, migrator.Cleanup())
	}()
	require.NoError(t, migrator.Dependency.Migrate(18), "failed to migrate to before empty values were NULL")

	pool := helpers.Ensure(t, own.PgxPool, "database pool")
	empty, full := uuid.New(), uuid.New()
	for _, id := range []uuid.UUID{empty, full} {
		_, err := pool.Exec(t.Context(), `INSERT INTO score_files (id, content) VALUES ($1, '')`, id)
		require.NoError(t, err)
	}
	_, err = pool.Exec(t.Context(), `
		INSERT INTO scores (id, work_title, work_number, movement_number, movement_title,
			creators_composers, creators_lyricists, languages, instruments, tags, lastChangedAt)
		VALUES ($1, 'Title', '', '', '', '{}', '{}', '{}', '{}', '{}', $2)`, empty, aWhileAgo())
	require.NoError(t, err)
	_, err = pool.Exec(t.Context(), `
		INSERT INTO scores (id, work_title, work_number, movement_number, movement_title,
			creators_composers, creators_lyricists, languages, instruments, tags, copyright, lastChangedAt)
		VALUES ($1, 'Title', 'Op. 1', '2', 'Movement', '{Composer}', '{Lyricist}', '{nl}',
			'{voice.vocals}', '{kerst}', 'Public domain', $2)`, full, aWhileAgo())
	require.NoError(t, err)

	require.NoError(t, migrator.Dependency.Up(), "failed to apply the migration")

	for column, isNull := range nullColumnsOf(t, pool, empty) {
		assert.Truef(t, isNull, "%s should be NULL", column)
	}
	for column, isNull := range nullColumnsOf(t, pool, full) {
		if column == "genres" {
			// There were no genres yet to be kept.
			continue
		}
		assert.Falsef(t, isNull, "%s should have been kept", column)
	}
}

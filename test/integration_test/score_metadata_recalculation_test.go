//go:build integration

package integration_test

import (
	"testing"

	"score/internal/api"
	"score/internal/auth"
	"score/test/integration_test/helpers"

	"github.com/google/uuid"
	"github.com/stretchr/testify/assert"
	"github.com/stretchr/testify/require"
)

// mustRecalculateScoreMetadata recalculates the listing of every score, and
// hands back what the server says it did.
func mustRecalculateScoreMetadata(t *testing.T, client *helpers.ApiClient) *api.Recalculation {
	t.Helper()

	res, err := client.RecalculateScoreMetadata(t.Context(), api.RecalculateScoreMetadataParams{})
	require.NoError(t, err, "failed to recalculate the metadata of the scores")

	recalculation, ok := res.(*api.Recalculation)
	require.Truef(t, ok, "expected what the recalculation did, got %#v", res)
	return recalculation
}

// TestRecalculatingMetadataReadsTheListingOutOfTheDocumentAgain is the listing
// an earlier server stored wrongly: one that put the lyricist among the
// composers and left the lyricists empty. Recalculating makes it say what the
// document says, and leaves the tags, which are in no document, as they were.
//
// Not parallel: a recalculation reads every score in the database, and would
// otherwise correct the rows other tests are in the middle of looking at.
func TestRecalculatingMetadataReadsTheListingOutOfTheDocumentAgain(t *testing.T) {
	h := harness.NewScope()
	idp := helpers.Ensure(t, h.IdentityProvider, "idp")
	client := helpers.Ensure(t, h.ApiClient, "ApiClient")
	pool := helpers.Ensure(t, h.PgxPool, "database pool")

	client.Security.Token = idp.IssueToken(t, auth.RoleScoreViewer, auth.RoleScoreEditor)

	scoreId := uuid.New()
	helpers.MustPutScore(t, client, scoreId, helpers.ExampleMusicXml(t, helpers.ExampleWithWork))
	uploaded := mustGetScore(t, client, scoreId)
	require.Equal(t, []string{"Aloys Jeitteles"}, uploaded.Creators.Lyricists,
		"the case is wrong: the document should name a lyricist")

	_, err := pool.Exec(t.Context(), `
		UPDATE scores SET
			creators_composers = '{Ludwig van Beethoven, Aloys Jeitteles}',
			creators_lyricists = NULL,
			tags = '{liederkreis}',
			lastChangedAt = $2
		WHERE id = $1`, scoreId, aWhileAgo())
	require.NoError(t, err, "failed to store the listing the way an earlier server did")

	recalculation := mustRecalculateScoreMetadata(t, client)
	assert.Contains(t, recalculation.Changed, scoreId, "the score should be counted as changed")
	assert.NotContains(t, recalculation.Unreadable, scoreId)
	assert.GreaterOrEqual(t, recalculation.Scores, 1)

	recalculated := mustGetScore(t, client, scoreId)
	assert.Equal(t, []string{"Ludwig van Beethoven"}, recalculated.Creators.Composers, "composers")
	assert.Equal(t, []string{"Aloys Jeitteles"}, recalculated.Creators.Lyricists, "lyricists")
	assert.Equal(t, []string{"liederkreis"}, recalculated.Tags, "the tags should be kept")
	assert.Equal(t, uploaded.Work, recalculated.Work, "work")
	assert.Equal(t, uploaded.Instruments, recalculated.Instruments, "instruments")
	assert.True(t, recalculated.LastChangedAt.After(aWhileAgo()),
		"the score should be in the next sync window")

	again := mustRecalculateScoreMetadata(t, client)
	assert.NotContains(t, again.Changed, scoreId,
		"a listing that already says what its document says should not count as changed")
	assert.Equal(t, recalculated, mustGetScore(t, client, scoreId),
		"a listing that already says what its document says should be left alone")
}

// TestRecalculatingMetadataNamesTheDocumentsItCannotRead is a stored document
// the server cannot read any more. Its listing is kept, it is named in the
// answer, and the scores beside it are recalculated regardless.
//
// Not parallel, for the reason above.
func TestRecalculatingMetadataNamesTheDocumentsItCannotRead(t *testing.T) {
	h := harness.NewScope()
	idp := helpers.Ensure(t, h.IdentityProvider, "idp")
	client := helpers.Ensure(t, h.ApiClient, "ApiClient")
	pool := helpers.Ensure(t, h.PgxPool, "database pool")

	client.Security.Token = idp.IssueToken(t, auth.RoleScoreViewer, auth.RoleScoreEditor)

	unreadable := uuid.New()
	_, err := pool.Exec(t.Context(), `INSERT INTO score_files (id, content) VALUES ($1, 'not musicxml')`, unreadable)
	require.NoError(t, err)
	_, err = pool.Exec(t.Context(), `
		INSERT INTO scores (id, work_title, creators_lyricists, lastChangedAt)
		VALUES ($1, 'Kept', '{Somebody}', $2)`, unreadable, aWhileAgo())
	require.NoError(t, err)
	t.Cleanup(func() {
		_, _ = pool.Exec(t.Context(), `DELETE FROM scores WHERE id = $1`, unreadable)
		_, _ = pool.Exec(t.Context(), `DELETE FROM score_files WHERE id = $1`, unreadable)
	})

	// Not a document that says nothing but no document at all: the column
	// allows it, though no upload writes it.
	missing := uuid.New()
	_, err = pool.Exec(t.Context(), `INSERT INTO score_files (id, content) VALUES ($1, NULL)`, missing)
	require.NoError(t, err)
	_, err = pool.Exec(t.Context(), `
		INSERT INTO scores (id, work_title, lastChangedAt) VALUES ($1, 'Missing', $2)`, missing, aWhileAgo())
	require.NoError(t, err)
	t.Cleanup(func() {
		_, _ = pool.Exec(t.Context(), `DELETE FROM scores WHERE id = $1`, missing)
		_, _ = pool.Exec(t.Context(), `DELETE FROM score_files WHERE id = $1`, missing)
	})

	readable := uuid.New()
	helpers.MustPutScore(t, client, readable, helpers.ExampleMusicXml(t, helpers.ExampleWithWork))
	_, err = pool.Exec(t.Context(), `UPDATE scores SET creators_lyricists = NULL WHERE id = $1`, readable)
	require.NoError(t, err)

	recalculation := mustRecalculateScoreMetadata(t, client)
	assert.Contains(t, recalculation.Unreadable, unreadable)
	assert.Contains(t, recalculation.Unreadable, missing, "a missing document should be named, not stop the run")
	assert.NotContains(t, recalculation.Changed, unreadable)
	assert.Contains(t, recalculation.Changed, readable,
		"the scores beside an unreadable one should still be recalculated")

	kept := mustGetScore(t, client, unreadable)
	assert.Equal(t, "Kept", kept.Work.Title)
	assert.Equal(t, []string{"Somebody"}, kept.Creators.Lyricists)
}

// TestRecalculatingMetadataTakesAnEditor is the role: what everybody reads in
// the listing is not changed by somebody who may only read it.
func TestRecalculatingMetadataTakesAnEditor(t *testing.T) {
	t.Parallel()

	h := harness.NewScope()
	idp := helpers.Ensure(t, h.IdentityProvider, "idp")
	client := helpers.Ensure(t, h.ApiClient, "ApiClient")

	client.Security.Token = idp.IssueToken(t, auth.RoleScoreViewer)

	res, err := client.RecalculateScoreMetadata(t.Context(), api.RecalculateScoreMetadataParams{})
	require.NoError(t, err)
	_, ok := res.(*api.RecalculateScoreMetadataForbidden)
	assert.Truef(t, ok, "expected the recalculation to be refused, got %#v", res)
}

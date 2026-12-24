//go:build integration

package integration_test

import (
	"strings"
	"testing"

	"score/internal/auth"
	"score/test/integration_test/helpers"

	"github.com/google/uuid"
	"github.com/stretchr/testify/assert"
	"github.com/stretchr/testify/require"
)

// TestTheGenresAreKeptInTheDocument follows genres through a score: written
// into the document by a correction, read out of it by an upload, and taken
// out of it again.
func TestTheGenresAreKeptInTheDocument(t *testing.T) {
	t.Parallel()

	h := harness.NewScope()
	idp := helpers.Ensure(t, h.IdentityProvider, "idp")
	client := helpers.Ensure(t, h.ApiClient, "ApiClient")
	client.Security.Token = idp.IssueToken(t, auth.RoleScoreViewer, auth.RoleScoreEditor)

	scoreId := uuid.New()
	helpers.MustPutScore(t, client, scoreId, helpers.MusicXmlWithWorkAndMovement)
	uploaded := mustGetScore(t, client, scoreId)
	assert.Equal(t, []string{}, uploaded.Genres, "a document that says nothing has no genres")

	metadata := theMetadataOf(uploaded)
	metadata.Genres = []string{"Lied", "Romantic"}
	corrected := mustPutScoreMetadata(t, client, scoreId, metadata)
	assert.Equal(t, []string{"Lied", "Romantic"}, corrected.Genres)
	assert.Equal(t, corrected, mustGetScore(t, client, scoreId))

	document := mustGetScoreDocument(t, client, scoreId, helpers.MusicXmlContentType)
	for _, genre := range []string{"Lied", "Romantic"} {
		require.Equal(t, 1, strings.Count(document, `<miscellaneous-field name="genre">`+genre+`</miscellaneous-field>`),
			"%s should be in the document:\n%s", genre, document)
	}

	again := uuid.New()
	helpers.MustPutScore(t, client, again, document)
	assert.Equal(t, []string{"Lied", "Romantic"}, mustGetScore(t, client, again).Genres, "an upload should read the genres")

	metadata = theMetadataOf(corrected)
	metadata.Genres = []string{}
	assert.Equal(t, []string{}, mustPutScoreMetadata(t, client, scoreId, metadata).Genres)
	assert.Equal(t, helpers.MusicXmlWithWorkAndMovement,
		mustGetScoreDocument(t, client, scoreId, helpers.MusicXmlContentType),
		"without genres the document should be what was uploaded")
}

// TestRecalculatingMetadataFindsTheGenres is a score uploaded before the genres
// were read: its document says them and its listing does not.
func TestRecalculatingMetadataFindsTheGenres(t *testing.T) {
	h := harness.NewScope()
	idp := helpers.Ensure(t, h.IdentityProvider, "idp")
	client := helpers.Ensure(t, h.ApiClient, "ApiClient")
	pool := helpers.Ensure(t, h.PgxPool, "database pool")
	client.Security.Token = idp.IssueToken(t, auth.RoleScoreViewer, auth.RoleScoreEditor)

	scoreId := uuid.New()
	helpers.MustPutScore(t, client, scoreId, strings.Replace(helpers.MusicXmlWithWorkAndMovement,
		"</identification>",
		`<miscellaneous><miscellaneous-field name="genre">Lied</miscellaneous-field><miscellaneous-field name="genre">Romantic</miscellaneous-field></miscellaneous></identification>`, 1))
	_, err := pool.Exec(t.Context(), `UPDATE scores SET genres = NULL WHERE id = $1`, scoreId)
	require.NoError(t, err)

	assert.Contains(t, recalculateEverything(t, client).Changed, scoreId)
	assert.Equal(t, []string{"Lied", "Romantic"}, mustGetScore(t, client, scoreId).Genres)
	assert.NotContains(t, recalculateEverything(t, client).Changed, scoreId)
}

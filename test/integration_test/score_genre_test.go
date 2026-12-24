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

// TestTheGenreIsKeptInTheDocument follows a genre through a score: written
// into the document by a correction, read out of it by an upload, and taken
// out of it again.
func TestTheGenreIsKeptInTheDocument(t *testing.T) {
	t.Parallel()

	h := harness.NewScope()
	idp := helpers.Ensure(t, h.IdentityProvider, "idp")
	client := helpers.Ensure(t, h.ApiClient, "ApiClient")
	client.Security.Token = idp.IssueToken(t, auth.RoleScoreViewer, auth.RoleScoreEditor)

	scoreId := uuid.New()
	helpers.MustPutScore(t, client, scoreId, helpers.MusicXmlWithWorkAndMovement)
	uploaded := mustGetScore(t, client, scoreId)
	assert.Equal(t, "", uploaded.Genre, "a document that says nothing has no genre")

	metadata := theMetadataOf(uploaded)
	metadata.Genre = " Lied "
	corrected := mustPutScoreMetadata(t, client, scoreId, metadata)
	assert.Equal(t, "Lied", corrected.Genre)
	assert.Equal(t, corrected, mustGetScore(t, client, scoreId))

	document := mustGetScoreDocument(t, client, scoreId, helpers.MusicXmlContentType)
	require.Equal(t, 1, strings.Count(document, `<miscellaneous-field name="genre">Lied</miscellaneous-field>`),
		"the genre should be in the document:\n%s", document)

	again := uuid.New()
	helpers.MustPutScore(t, client, again, document)
	assert.Equal(t, "Lied", mustGetScore(t, client, again).Genre, "an upload should read the genre")

	metadata = theMetadataOf(corrected)
	metadata.Genre = ""
	assert.Equal(t, "", mustPutScoreMetadata(t, client, scoreId, metadata).Genre)
	assert.Equal(t, helpers.MusicXmlWithWorkAndMovement,
		mustGetScoreDocument(t, client, scoreId, helpers.MusicXmlContentType),
		"without a genre the document should be what was uploaded")
}

// TestRecalculatingMetadataFindsTheGenre is a score uploaded before the genre
// was read: its document says one and its listing does not.
func TestRecalculatingMetadataFindsTheGenre(t *testing.T) {
	h := harness.NewScope()
	idp := helpers.Ensure(t, h.IdentityProvider, "idp")
	client := helpers.Ensure(t, h.ApiClient, "ApiClient")
	pool := helpers.Ensure(t, h.PgxPool, "database pool")
	client.Security.Token = idp.IssueToken(t, auth.RoleScoreViewer, auth.RoleScoreEditor)

	scoreId := uuid.New()
	helpers.MustPutScore(t, client, scoreId, strings.Replace(helpers.MusicXmlWithWorkAndMovement,
		"</identification>",
		`<miscellaneous><miscellaneous-field name="genre">Lied</miscellaneous-field></miscellaneous></identification>`, 1))
	_, err := pool.Exec(t.Context(), `UPDATE scores SET genre = NULL WHERE id = $1`, scoreId)
	require.NoError(t, err)

	assert.Contains(t, recalculateEverything(t, client).Changed, scoreId)
	assert.Equal(t, "Lied", mustGetScore(t, client, scoreId).Genre)
	assert.NotContains(t, recalculateEverything(t, client).Changed, scoreId)
}

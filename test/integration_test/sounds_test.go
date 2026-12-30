//go:build integration

package integration_test

import (
	"io"
	"os"
	"testing"

	"score/internal/api"
	"score/internal/auth"
	"score/test/integration_test/helpers"

	"github.com/google/uuid"
	"github.com/stretchr/testify/assert"
	"github.com/stretchr/testify/require"
)

func theViolin(t *testing.T) []byte {
	t.Helper()
	violin, err := os.ReadFile(helpers.SoundsDirectory + "/violin.sound")
	require.NoError(t, err)
	return violin
}

// ---------------------------------------------------------------------------
// THE SERVER HANDS OVER THE INSTRUMENTS IT WAS GIVEN
// ---------------------------------------------------------------------------

func TestTheInstrumentsAreListedWithWhoseTheyAre(t *testing.T) {
	t.Parallel()

	res, err := aPlayer(t).ListSounds(t.Context(), api.ListSoundsParams{})
	require.NoError(t, err)
	sounds, ok := res.(*api.GetSoundsResponse)
	require.Truef(t, ok, "the instruments should have been listed, got %#v", res)

	require.Len(t, *sounds, 1)
	violin := (*sounds)[0]
	assert.Equal(t, "violin", violin.Name)
	assert.Equal(t, int64(len(theViolin(t))), violin.Size)
	assert.Equal(t, helpers.ETagOf(theViolin(t)), `"`+violin.Digest+`"`)
	assert.Equal(t, 1, violin.Format)
	assert.Equal(t, []api.SoundCredit{{
		Title:       "Test recordings",
		Makers:      []string{"Nobody"},
		Source:      "https://example.com",
		Licence:     "CC0-1.0",
		LicenceText: "Free to use.",
		Changes:     "Made up.",
	}}, violin.Credits)
}

func TestAnInstrumentIsServedAsItIs(t *testing.T) {
	t.Parallel()

	res, err := aPlayer(t).GetSound(t.Context(), api.GetSoundParams{SoundName: "violin"})
	require.NoError(t, err)
	served, ok := res.(*api.GetSoundOKHeaders)
	require.Truef(t, ok, "the instrument should have been served, got %#v", res)

	content, err := io.ReadAll(served.Response)
	require.NoError(t, err)
	assert.Equal(t, theViolin(t), content)
	assert.Equal(t, helpers.ETagOf(content), served.ETag)
}

// A device that has the instrument asks whether it is still the one, and is
// told so without being sent it again.
func TestAnInstrumentTheCallerAlreadyHasIsNotSentAgain(t *testing.T) {
	t.Parallel()

	etag := helpers.ETagOf(theViolin(t))
	res, err := aPlayer(t).GetSound(t.Context(), api.GetSoundParams{
		SoundName:   "violin",
		IfNoneMatch: api.NewOptString(etag),
	})
	require.NoError(t, err)
	notModified, ok := res.(*api.GetSoundNotModified)
	require.Truef(t, ok, "the instrument should not have been sent again, got %#v", res)
	assert.Equal(t, etag, notModified.ETag)
}

func TestAnInstrumentTheServerDoesNotHaveIsNotFound(t *testing.T) {
	t.Parallel()

	for _, name := range []string{"kazoo", "../violin", "../../setup_integration_test.go"} {
		res, err := aPlayer(t).GetSound(t.Context(), api.GetSoundParams{SoundName: name})
		require.NoError(t, err)
		notFound, ok := res.(*api.GetSoundNotFound)
		require.Truef(t, ok, "there are no sounds of %q, got %#v", name, res)
		assert.Equal(t, api.ProblemDetailsErrorCodeSoundNotFound, notFound.ErrorCode)
	}
}

func TestTheInstrumentsNeedTheViewerRole(t *testing.T) {
	t.Parallel()

	h := harness.NewScope()
	idp := helpers.Ensure(t, h.IdentityProvider, "idp")
	client := helpers.Ensure(t, h.ApiClient, "ApiClient")
	client.Security.Token = idp.IssueTokenFor(t, helpers.User{Email: uuid.NewString() + "@test.localhost"})

	list, err := client.ListSounds(t.Context(), api.ListSoundsParams{})
	require.NoError(t, err)
	assert.IsType(t, &api.ListSoundsForbidden{}, list)

	sound, err := client.GetSound(t.Context(), api.GetSoundParams{SoundName: "violin"})
	require.NoError(t, err)
	assert.IsType(t, &api.GetSoundForbidden{}, sound)

	// The role that is enough, so that it is the role the others failed on.
	client.Security.Token = idp.IssueTokenFor(t, helpers.User{Email: uuid.NewString() + "@test.localhost"}, auth.RoleScoreViewer)
	list, err = client.ListSounds(t.Context(), api.ListSoundsParams{})
	require.NoError(t, err)
	assert.IsType(t, &api.GetSoundsResponse{}, list)
}

//go:build integration

package integration_test

import (
	"bytes"
	"crypto/sha256"
	"encoding/hex"
	"fmt"
	"io"
	"net/http"
	"testing"
	"time"

	"score/internal/api"
	"score/test/integration_test/helpers"

	"github.com/google/uuid"
	"github.com/stretchr/testify/assert"
	"github.com/stretchr/testify/require"
)

// countPosters counts the posters stored for a set, which is how a test checks
// that a refused picture left nothing behind.
func countPosters(t *testing.T, setId uuid.UUID) int {
	t.Helper()

	pool := helpers.Ensure(t, harness.NewScope().PgxPool, "database pool")
	var count int
	require.NoError(t, pool.QueryRow(t.Context(),
		`SELECT count(*) FROM set_posters WHERE set_id = $1`, setId).Scan(&count))
	return count
}

// entityTagOf is the entity tag a picture is known by: its SHA-256, quoted.
func entityTagOf(picture []byte) string {
	sum := sha256.Sum256(picture)
	return `"` + hex.EncodeToString(sum[:]) + `"`
}

// ---------------------------------------------------------------------------
// A SET CAN HAVE A POSTER
// ---------------------------------------------------------------------------

// A set says only that it has a poster; the picture comes back exactly as it
// went in, under the entity tag putting it up answered.
func TestAPosterComesBackAsItWasPutUp(t *testing.T) {
	t.Parallel()

	owner := aPlayer(t)
	setId := uuid.New()
	helpers.MustPutSet(t, owner.ApiClient, setId, helpers.WriteSetOf("Zomerbar 12 juli", nil))

	picture := helpers.PosterPng(t, 60, 90)
	etag := helpers.MustPutPoster(t, owner.ApiClient, setId, picture)
	assert.Equal(t, entityTagOf(picture), etag, "the entity tag should be the sha-256 of the picture, quoted")

	set := helpers.MustGetSet(t, owner.ApiClient, setId)
	assert.True(t, set.HasPoster, "the set should say it has a poster")

	fetched := helpers.MustGetPoster(t, owner.ApiClient, setId)
	assert.Equal(t, "image/png", fetched.MediaType)
	assert.Equal(t, etag, fetched.ETag, "the poster should be fetched under the tag it was put up under")
	assert.True(t, bytes.Equal(picture, fetched.Content), "the picture should come back byte for byte")
}

func TestEveryKindOfPosterIsHandedBackAsWhatItIs(t *testing.T) {
	t.Parallel()

	owner := aPlayer(t)

	tests := []struct {
		mediaType string
		picture   []byte
		body      func(picture []byte) api.PutSetPosterReq
	}{
		{
			mediaType: "image/jpeg",
			picture:   helpers.PosterJpeg(t, 40, 56),
			body: func(picture []byte) api.PutSetPosterReq {
				return &api.PutSetPosterReqImageJpeg{Data: bytes.NewReader(picture)}
			},
		},
		{
			mediaType: "image/png",
			picture:   helpers.PosterPng(t, 40, 56),
			body: func(picture []byte) api.PutSetPosterReq {
				return helpers.PngPoster(picture)
			},
		},
		{
			mediaType: "image/webp",
			picture:   helpers.PosterWebp(t),
			body: func(picture []byte) api.PutSetPosterReq {
				return &api.PutSetPosterReqImageWEBP{Data: bytes.NewReader(picture)}
			},
		},
	}

	for _, tt := range tests {
		t.Run(tt.mediaType, func(t *testing.T) {
			t.Parallel()

			setId := uuid.New()
			helpers.MustPutSet(t, owner.ApiClient, setId, helpers.WriteSetOf(tt.mediaType, nil))

			res, err := owner.PutSetPoster(t.Context(), tt.body(tt.picture),
				api.PutSetPosterParams{SetId: setId})
			require.NoError(t, err)
			_, ok := res.(*api.PutSetPosterNoContent)
			require.Truef(t, ok, "a %s should be taken as a poster, got %#v", tt.mediaType, res)

			fetched := helpers.MustGetPoster(t, owner.ApiClient, setId)
			assert.Equal(t, tt.mediaType, fetched.MediaType, "a poster should come back in the type it went in")
			assert.True(t, bytes.Equal(tt.picture, fetched.Content), "the picture should come back byte for byte")
		})
	}
}

func TestASetWithoutAPosterSaysSo(t *testing.T) {
	t.Parallel()

	owner := aPlayer(t)
	setId := uuid.New()
	helpers.MustPutSet(t, owner.ApiClient, setId, helpers.WriteSetOf("Bare", nil))

	set := helpers.MustGetSet(t, owner.ApiClient, setId)
	assert.False(t, set.HasPoster, "a set without a poster should say so")

	for _, ifNoneMatch := range []api.OptString{{}, api.NewOptString("*")} {
		res, err := owner.GetSetPoster(t.Context(),
			api.GetSetPosterParams{SetId: setId, IfNoneMatch: ifNoneMatch})
		require.NoError(t, err)
		notFound, ok := res.(*api.GetSetPosterNotFound)
		require.Truef(t, ok, "a set without a poster has no picture to fetch, got %#v", res)
		assert.Equal(t, api.ProblemDetailsErrorCodeSetPosterNotFound, notFound.ErrorCode)
	}
}

// Replacing a poster is a new picture with a new entity tag, which is what tells
// a client holding the old one that it has something to fetch.
func TestReplacingAPosterGivesItANewEntityTag(t *testing.T) {
	t.Parallel()

	owner := aPlayer(t)
	setId := uuid.New()
	helpers.MustPutSet(t, owner.ApiClient, setId, helpers.WriteSetOf("Twice", nil))

	first := helpers.MustPutPoster(t, owner.ApiClient, setId, helpers.PosterPng(t, 10, 14))
	again := helpers.MustPutPoster(t, owner.ApiClient, setId, helpers.PosterPng(t, 10, 14))
	second := helpers.MustPutPoster(t, owner.ApiClient, setId, helpers.PosterPng(t, 20, 28))

	assert.Equal(t, first, again, "the same picture should have the same entity tag")
	assert.NotEqual(t, first, second, "another picture should have another entity tag")
	assert.Equal(t, 1, countPosters(t, setId), "a set has one poster, however often it is replaced")

	fetched := helpers.MustGetPoster(t, owner.ApiClient, setId)
	assert.Equal(t, second, entityTagOf(fetched.Content), "the poster should be the last one put up")
	assert.Equal(t, second, fetched.ETag)
}

// ---------------------------------------------------------------------------
// A CLIENT THAT KEPT THE PICTURE ASKS WHETHER IT IS STILL THE POSTER
// ---------------------------------------------------------------------------

func TestAPictureThatIsStillThePosterIsNotSentAgain(t *testing.T) {
	t.Parallel()

	owner := aPlayer(t)
	setId := uuid.New()
	helpers.MustPutSet(t, owner.ApiClient, setId, helpers.WriteSetOf("Kept", nil))
	etag := helpers.MustPutPoster(t, owner.ApiClient, setId, helpers.PosterPng(t, 10, 14))

	tests := []struct {
		name        string
		ifNoneMatch string
	}{
		{name: "the tag it was given", ifNoneMatch: etag},
		{name: "the tag among others", ifNoneMatch: `"elsewhere", ` + etag + `, "another"`},
		{name: "the tag as a weak one", ifNoneMatch: "W/" + etag},
		{name: "any tag at all", ifNoneMatch: "*"},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			t.Parallel()

			res, err := owner.GetSetPoster(t.Context(),
				api.GetSetPosterParams{SetId: setId, IfNoneMatch: api.NewOptString(tt.ifNoneMatch)})
			require.NoError(t, err)
			notModified, ok := res.(*api.GetSetPosterNotModified)
			require.Truef(t, ok, "asking with %s should be answered 304, got %#v", tt.name, res)
			assert.Equal(t, etag, notModified.ETag, "a 304 should say the tag of the poster")
		})
	}
}

func TestAPictureThatIsNoLongerThePosterIsReplaced(t *testing.T) {
	t.Parallel()

	owner := aPlayer(t)
	setId := uuid.New()
	helpers.MustPutSet(t, owner.ApiClient, setId, helpers.WriteSetOf("Stale", nil))
	kept := helpers.MustPutPoster(t, owner.ApiClient, setId, helpers.PosterPng(t, 10, 14))
	replacement := helpers.PosterPng(t, 20, 28)
	etag := helpers.MustPutPoster(t, owner.ApiClient, setId, replacement)

	res, err := owner.GetSetPoster(t.Context(),
		api.GetSetPosterParams{SetId: setId, IfNoneMatch: api.NewOptString(kept)})
	require.NoError(t, err)
	picture, ok := res.(*api.GetSetPosterOKImagePNGHeaders)
	require.Truef(t, ok, "a client holding the old poster should be sent the new one, got %#v", res)
	assert.Equal(t, etag, picture.ETag)
	content, err := io.ReadAll(picture.Response.Data)
	require.NoError(t, err)
	assert.True(t, bytes.Equal(replacement, content), "the new poster should be sent")
}

// A client that asks after the poster of a set it can no longer see is told
// the set is not there, not that the picture it has is still good.
func TestAStrangerIsNotToldTheirPictureIsStillThePoster(t *testing.T) {
	t.Parallel()

	owner, stranger := aPlayer(t), aPlayer(t)
	setId := uuid.New()
	helpers.MustPutSet(t, owner.ApiClient, setId, helpers.WriteSetOf("Private", nil))
	etag := helpers.MustPutPoster(t, owner.ApiClient, setId, helpers.PosterPng(t, 10, 14))

	res, err := stranger.GetSetPoster(t.Context(),
		api.GetSetPosterParams{SetId: setId, IfNoneMatch: api.NewOptString(etag)})
	require.NoError(t, err)
	notFound, ok := res.(*api.GetSetPosterNotFound)
	require.Truef(t, ok, "a stranger should not hear about the poster, got %#v", res)
	assert.Equal(t, api.ProblemDetailsErrorCodeSetNotFound, notFound.ErrorCode)
}

func TestTakingAPosterDownLeavesTheSetWithout(t *testing.T) {
	t.Parallel()

	owner := aPlayer(t)
	setId := uuid.New()
	helpers.MustPutSet(t, owner.ApiClient, setId, helpers.WriteSetOf("Taken down", nil))
	helpers.MustPutPoster(t, owner.ApiClient, setId, helpers.PosterPng(t, 10, 14))

	for range 2 {
		res, err := owner.DeleteSetPoster(t.Context(), api.DeleteSetPosterParams{SetId: setId})
		require.NoError(t, err)
		assert.IsTypef(t, &api.DeleteSetPosterNoContent{}, res,
			"taking a poster down, even one that is already down, should succeed, got %#v", res)
	}

	set := helpers.MustGetSet(t, owner.ApiClient, setId)
	assert.False(t, set.HasPoster, "the set should no longer say it has a poster")
	assert.Zero(t, countPosters(t, setId))
}

// ---------------------------------------------------------------------------
// WHO SEES IT, AND WHO PUTS IT UP
// ---------------------------------------------------------------------------

func TestEveryoneTheSetIsSharedWithSeesThePoster(t *testing.T) {
	t.Parallel()

	owner, bandMember, stranger := aPlayer(t), aPlayer(t), aPlayer(t)
	setId := uuid.New()
	helpers.MustPutSet(t, owner.ApiClient, setId,
		helpers.WriteSetOf("Shared", []string{bandMember.Email}))

	picture := helpers.PosterPng(t, 10, 14)
	helpers.MustPutPoster(t, owner.ApiClient, setId, picture)

	shared := helpers.MustGetSet(t, bandMember.ApiClient, setId)
	assert.True(t, shared.HasPoster, "the set should say it has a poster to everyone it is shared with")
	fetched := helpers.MustGetPoster(t, bandMember.ApiClient, setId)
	assert.True(t, bytes.Equal(picture, fetched.Content))

	res, err := stranger.GetSetPoster(t.Context(), api.GetSetPosterParams{SetId: setId})
	require.NoError(t, err)
	notFound, ok := res.(*api.GetSetPosterNotFound)
	require.Truef(t, ok, "somebody the set is not shared with should not see its poster, got %#v", res)
	assert.Equal(t, api.ProblemDetailsErrorCodeSetNotFound, notFound.ErrorCode,
		"to a stranger the set is not there at all, rather than a set without a poster")
}

func TestOnlyTheOwnerPutsUpOrTakesDownAPoster(t *testing.T) {
	t.Parallel()

	owner, bandMember := aPlayer(t), aPlayer(t)
	setId := uuid.New()
	helpers.MustPutSet(t, owner.ApiClient, setId,
		helpers.WriteSetOf("Mine", []string{bandMember.Email}))
	etag := helpers.MustPutPoster(t, owner.ApiClient, setId, helpers.PosterPng(t, 10, 14))

	put, err := bandMember.PutSetPoster(t.Context(),
		helpers.PngPoster(helpers.PosterPng(t, 20, 28)), api.PutSetPosterParams{SetId: setId})
	require.NoError(t, err)
	forbidden, ok := put.(*api.PutSetPosterForbidden)
	require.Truef(t, ok, "a band member should not put up the poster, got %#v", put)
	assert.Equal(t, api.ProblemDetailsErrorCodeNotSetOwner, forbidden.ErrorCode)

	deleted, err := bandMember.DeleteSetPoster(t.Context(), api.DeleteSetPosterParams{SetId: setId})
	require.NoError(t, err)
	assert.IsTypef(t, &api.DeleteSetPosterForbidden{}, deleted,
		"a band member should not take the poster down, got %#v", deleted)

	fetched := helpers.MustGetPoster(t, owner.ApiClient, setId)
	assert.Equal(t, etag, fetched.ETag, "the owner's poster should still be up")
}

func TestASetHasToExistBeforeItHasAPoster(t *testing.T) {
	t.Parallel()

	owner := aPlayer(t)
	setId := uuid.New()

	res, err := owner.PutSetPoster(t.Context(),
		helpers.PngPoster(helpers.PosterPng(t, 10, 14)), api.PutSetPosterParams{SetId: setId})
	require.NoError(t, err)
	notFound, ok := res.(*api.PutSetPosterNotFound)
	require.Truef(t, ok, "a poster for a set that is not there should be refused, got %#v", res)
	assert.Equal(t, api.ProblemDetailsErrorCodeSetNotFound, notFound.ErrorCode)
}

// ---------------------------------------------------------------------------
// A POSTER IS A CHANGE TO THE SET
// ---------------------------------------------------------------------------

// Everybody the set is shared with syncs by asking what changed since they
// last asked, so a new poster, or one taken down, has to turn up in that window
// for all of them.
func TestAPosterPutsTheSetInEverybodysWindow(t *testing.T) {
	t.Parallel()

	owner, bandMember := aPlayer(t), aPlayer(t)
	setId := uuid.New()
	helpers.MustPutSet(t, owner.ApiClient, setId,
		helpers.WriteSetOf("Window", []string{bandMember.Email}))

	// A window is asked for as an RFC 3339 moment, which carries no fraction
	// of a second, so each change is made a whole second after the one before
	// it: a window starting inside the second of the earlier one would arrive
	// as a start before it, and find the set whatever the poster did.
	nextSecond := func() time.Time {
		between := time.Now().Add(time.Second).Truncate(time.Second)
		time.Sleep(time.Until(between) + 10*time.Millisecond)
		return between
	}

	sincePutting := nextSecond()
	helpers.MustPutPoster(t, owner.ApiClient, setId, helpers.PosterPng(t, 10, 14))

	listed := helpers.MustListSets(t, bandMember.ApiClient,
		api.ListSetsParams{ChangesSince: sincePutting, ChangesUntil: soon()})
	found, ok := helpers.FindSet(listed, setId)
	require.True(t, ok, "the set should be in the band member's window once the poster is up")
	assert.True(t, found.HasPoster, "the window should say the set has a poster")

	sinceTakingDown := nextSecond()
	res, err := owner.DeleteSetPoster(t.Context(), api.DeleteSetPosterParams{SetId: setId})
	require.NoError(t, err)
	require.IsType(t, &api.DeleteSetPosterNoContent{}, res)

	listed = helpers.MustListSets(t, bandMember.ApiClient,
		api.ListSetsParams{ChangesSince: sinceTakingDown, ChangesUntil: soon()})
	found, ok = helpers.FindSet(listed, setId)
	require.True(t, ok, "the set should be in the band member's window once the poster is down")
	assert.False(t, found.HasPoster, "the window should say the set has no poster")
}

func TestASetThatIsBroughtBackHasNoPoster(t *testing.T) {
	t.Parallel()

	owner := aPlayer(t)
	setId := uuid.New()
	helpers.MustPutSet(t, owner.ApiClient, setId, helpers.WriteSetOf("Friday", nil))
	helpers.MustPutPoster(t, owner.ApiClient, setId, helpers.PosterPng(t, 10, 14))

	mustDeleteSet(t, owner.ApiClient, setId)
	assert.Zero(t, countPosters(t, setId), "deleting a set should take its poster with it")

	helpers.MustPutSet(t, owner.ApiClient, setId, helpers.WriteSetOf("Friday again", nil))
	revived := helpers.MustGetSet(t, owner.ApiClient, setId)
	assert.False(t, revived.HasPoster, "a set that is brought back should come back without a poster")
}

// ---------------------------------------------------------------------------
// WHAT CAN BE A POSTER
// ---------------------------------------------------------------------------

func TestAPictureThatIsNotWhatItSaysIsRefused(t *testing.T) {
	t.Parallel()

	owner := aPlayer(t)

	tests := []struct {
		name string
		body api.PutSetPosterReq
	}{
		{
			name: "a png sent as a jpeg",
			body: &api.PutSetPosterReqImageJpeg{Data: bytes.NewReader(helpers.PosterPng(t, 10, 14))},
		},
		{
			name: "something that is no picture at all",
			body: helpers.PngPoster([]byte("this is not a picture")),
		},
		{
			name: "nothing",
			body: helpers.PngPoster(nil),
		},
		{
			name: "a picture wider than a poster may be",
			body: helpers.PngPoster(helpers.PosterPng(t, 8193, 1)),
		},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			t.Parallel()

			setId := uuid.New()
			helpers.MustPutSet(t, owner.ApiClient, setId, helpers.WriteSetOf(tt.name, nil))

			res, err := owner.PutSetPoster(t.Context(), tt.body, api.PutSetPosterParams{SetId: setId})
			require.NoError(t, err)
			invalid, ok := res.(*api.PutSetPosterBadRequest)
			require.Truef(t, ok, "%s should be refused, got %#v", tt.name, res)
			assert.Equal(t, api.ProblemDetailsErrorCodeInvalidSetPoster, invalid.ErrorCode)
			assert.Contains(t, invalid.AdditionalProps, "reason", "a refused poster should say why")
			assert.Zero(t, countPosters(t, setId), "a refused poster should leave nothing behind")
		})
	}
}

func TestAPictureOfAnotherKindIsNotAPoster(t *testing.T) {
	t.Parallel()

	owner := aPlayer(t)
	setId := uuid.New()
	helpers.MustPutSet(t, owner.ApiClient, setId, helpers.WriteSetOf("GIF", nil))
	raw := helpers.Ensure(t, harness.NewScope().RawClient, "RawClient")

	res := raw.Do(t, helpers.Request{
		Method:      http.MethodPut,
		Path:        fmt.Sprintf("/sets/%s/poster", setId),
		Token:       tokenOf(t, owner),
		ContentType: "image/gif",
		Body:        "GIF89a",
	})

	assert.Equalf(t, http.StatusUnsupportedMediaType, res.StatusCode,
		"a gif should not be taken as a poster: %s", res.Text())
	assert.Equal(t, api.ProblemDetailsErrorCodeUnsupportedMediaType, res.DecodeProblem(t).ErrorCode)
}

// The test server reads less than a poster may be, so what is refused here is
// the server's own bound; the answer says the smaller of the two, which is the
// one that was in the way.
func TestAPosterLargerThanTheServerReadsIsRefused(t *testing.T) {
	t.Parallel()

	owner := aPlayer(t)
	setId := uuid.New()
	helpers.MustPutSet(t, owner.ApiClient, setId, helpers.WriteSetOf("Huge", nil))

	res, err := owner.PutSetPoster(t.Context(),
		helpers.PngPoster(bytes.Repeat([]byte{0}, int(helpers.MaxRequestBodyBytes)+1)),
		api.PutSetPosterParams{SetId: setId})
	require.NoError(t, err)
	tooLarge, ok := res.(*api.PutSetPosterRequestEntityTooLarge)
	require.Truef(t, ok, "a poster larger than the server reads should be refused, got %#v", res)
	assert.Equal(t, api.ProblemDetailsErrorCodeRequestBodyTooLarge, tooLarge.ErrorCode)
	assert.Contains(t, tooLarge.AdditionalProps, "maxBytes")
}

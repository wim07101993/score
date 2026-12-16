//go:build integration

package integration_test

import (
	"bytes"
	"image/color"
	"net/http"
	"strings"
	"testing"
	"time"

	"score/internal/api"
	"score/internal/collection"
	"score/test/integration_test/helpers"

	"github.com/google/uuid"
	"github.com/stretchr/testify/assert"
	"github.com/stretchr/testify/require"
)

var (
	red  = color.RGBA{R: 0xc0, A: 0xff}
	blue = color.RGBA{B: 0xc0, A: 0xff}
)

// aCollectionOf is a collection the given player owns, with nothing in it.
func aCollectionOf(t *testing.T, owner player, sharedWith ...string) uuid.UUID {
	t.Helper()

	collectionId := uuid.New()
	helpers.MustPutCollection(t, owner.ApiClient, collectionId,
		helpers.WriteCollectionOf("With a cover", sharedWith))
	return collectionId
}

// ---------------------------------------------------------------------------
// A COLLECTION CAN HAVE COVER ART
// ---------------------------------------------------------------------------

// The collection says that it has a cover and nothing more; the image is
// handed over on its own, byte for byte as it was uploaded, under a tag that
// names it.
func TestACoverIsServedAsItWasUploaded(t *testing.T) {
	t.Parallel()

	owner := aPlayer(t)
	collectionId := aCollectionOf(t, owner)
	cover := helpers.APng(t, 40, 30, red)

	etag := helpers.MustPutCollectionCover(t, owner.ApiClient, collectionId, helpers.PngCover(cover))
	assert.Equal(t, helpers.ETagOf(cover), etag, "the tag of a cover is its digest, in quotes")

	assert.True(t, helpers.MustGetCollection(t, owner.ApiClient, collectionId).HasCover,
		"the collection should say it has a cover")

	served := helpers.MustGetCollectionCover(t, owner.ApiClient, collectionId)
	assert.Equal(t, "image/png", served.MediaType)
	assert.Equal(t, etag, served.ETag)
	assert.True(t, bytes.Equal(cover, served.Content), "the cover should come back as it was uploaded")
}

func TestACollectionWithoutACoverSaysSo(t *testing.T) {
	t.Parallel()

	owner := aPlayer(t)
	collectionId := aCollectionOf(t, owner)

	assert.False(t, helpers.MustGetCollection(t, owner.ApiClient, collectionId).HasCover,
		"a collection nobody gave a cover has none")

	res, err := owner.GetCollectionCover(t.Context(),
		api.GetCollectionCoverParams{CollectionId: collectionId})
	require.NoError(t, err)
	notFound, ok := res.(*api.GetCollectionCoverNotFound)
	require.Truef(t, ok, "a collection without a cover has no cover to serve, got %#v", res)
	assert.Equal(t, api.ProblemDetailsErrorCodeCollectionCoverNotFound, notFound.ErrorCode)
}

// A device that has the cover asks whether it is still the one, and is told so
// without being sent it again.
func TestACoverTheCallerAlreadyHasIsNotSentAgain(t *testing.T) {
	t.Parallel()

	owner := aPlayer(t)
	collectionId := aCollectionOf(t, owner)
	etag := helpers.MustPutCollectionCover(t, owner.ApiClient, collectionId,
		helpers.PngCover(helpers.APng(t, 10, 10, red)))

	tests := []struct {
		name        string
		ifNoneMatch string
		notModified bool
	}{
		{name: "the tag it has", ifNoneMatch: etag, notModified: true},
		{name: "the tag, marked weak on the way", ifNoneMatch: "W/" + etag, notModified: true},
		{name: "the tag among others", ifNoneMatch: `"something-else", ` + etag, notModified: true},
		{name: "whatever is there", ifNoneMatch: "*", notModified: true},
		{name: "the tag of another image", ifNoneMatch: helpers.ETagOf([]byte("another")), notModified: false},
		{name: "the digest without its quotes", ifNoneMatch: strings.Trim(etag, `"`), notModified: false},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			res, err := owner.GetCollectionCover(t.Context(), api.GetCollectionCoverParams{
				CollectionId: collectionId,
				IfNoneMatch:  api.NewOptString(tt.ifNoneMatch),
			})
			require.NoError(t, err)

			if tt.notModified {
				notModified, ok := res.(*api.GetCollectionCoverNotModified)
				require.Truef(t, ok, "the cover should not have been sent again, got %#v", res)
				assert.Equal(t, etag, notModified.ETag)
			} else {
				assert.IsTypef(t, &api.GetCollectionCoverOKImagePNGHeaders{}, res,
					"the cover should have been sent, got %#v", res)
			}
		})
	}
}

// What goes over the wire, rather than what the generated client makes of it:
// the tag in the ETag header, and a 304 with no body.
func TestTheTagOfACoverIsAnHttpTag(t *testing.T) {
	t.Parallel()

	owner := aPlayer(t)
	collectionId := aCollectionOf(t, owner)
	cover := helpers.AJpeg(t, 10, 10, red)
	helpers.MustPutCollectionCover(t, owner.ApiClient, collectionId, helpers.JpegCover(cover))
	raw := helpers.Ensure(t, harness.NewScope().RawClient, "RawClient")
	path := "/collections/" + collectionId.String() + "/cover"

	served := raw.Do(t, helpers.Request{Method: http.MethodGet, Path: path, Token: owner.Security.Token})
	require.Equal(t, http.StatusOK, served.StatusCode, served.Text())
	assert.Equal(t, "image/jpeg", served.ContentType)
	assert.Equal(t, helpers.ETagOf(cover), served.Headers.Get("ETag"))

	notModified := raw.Do(t, helpers.Request{
		Method: http.MethodGet, Path: path, Token: owner.Security.Token,
		IfNoneMatch: helpers.ETagOf(cover),
	})
	assert.Equal(t, http.StatusNotModified, notModified.StatusCode)
	assert.Empty(t, notModified.Body)
	assert.Equal(t, helpers.ETagOf(cover), notModified.Headers.Get("ETag"))
}

// A new cover is a change to the collection for everyone who reads it, so it
// turns up in the window their next sync asks about, and the tag they have no
// longer holds.
func TestReplacingACoverPutsTheCollectionInTheWindow(t *testing.T) {
	t.Parallel()

	owner := aPlayer(t)
	collectionId := aCollectionOf(t, owner)
	first := helpers.MustPutCollectionCover(t, owner.ApiClient, collectionId,
		helpers.PngCover(helpers.APng(t, 10, 10, red)))
	since := helpers.MustGetCollection(t, owner.ApiClient, collectionId).LastChangedAt.Add(time.Millisecond)

	replacement := helpers.AJpeg(t, 10, 10, blue)
	second := helpers.MustPutCollectionCover(t, owner.ApiClient, collectionId,
		helpers.JpegCover(replacement))
	assert.NotEqual(t, first, second, "another image is another tag")

	listed := helpers.MustListCollections(t, owner.ApiClient, api.ListCollectionsParams{
		ChangesSince: since,
		ChangesUntil: time.Now().Add(time.Minute),
	})
	found, ok := helpers.FindCollection(listed, collectionId)
	require.True(t, ok, "a new cover should put the collection in the window")
	assert.True(t, found.HasCover)

	res, err := owner.GetCollectionCover(t.Context(), api.GetCollectionCoverParams{
		CollectionId: collectionId,
		IfNoneMatch:  api.NewOptString(first),
	})
	require.NoError(t, err)
	fresh, ok := res.(*api.GetCollectionCoverOKImageJpegHeaders)
	require.Truef(t, ok, "the old tag should no longer hold, got %#v", res)
	assert.Equal(t, second, fresh.ETag)
	content := helpers.MustReadAll(t, fresh.Response.Data)
	assert.Equal(t, string(replacement), content, "the replacement should be what is served")
}

func TestTakingTheCoverOffLeavesTheCollectionWithoutOne(t *testing.T) {
	t.Parallel()

	owner := aPlayer(t)
	collectionId := aCollectionOf(t, owner)
	helpers.MustPutCollectionCover(t, owner.ApiClient, collectionId,
		helpers.PngCover(helpers.APng(t, 10, 10, red)))

	res, err := owner.DeleteCollectionCover(t.Context(),
		api.DeleteCollectionCoverParams{CollectionId: collectionId})
	require.NoError(t, err)
	require.IsTypef(t, &api.DeleteCollectionCoverNoContent{}, res, "got %#v", res)
	assert.False(t, helpers.MustGetCollection(t, owner.ApiClient, collectionId).HasCover,
		"the collection should have no cover left")

	served, err := owner.GetCollectionCover(t.Context(),
		api.GetCollectionCoverParams{CollectionId: collectionId})
	require.NoError(t, err)
	assert.IsTypef(t, &api.GetCollectionCoverNotFound{}, served,
		"a cover that was taken off should not be served")

	// What was asked for is a collection without a cover, and that is what
	// there is.
	again, err := owner.DeleteCollectionCover(t.Context(),
		api.DeleteCollectionCoverParams{CollectionId: collectionId})
	require.NoError(t, err)
	assert.IsTypef(t, &api.DeleteCollectionCoverNoContent{}, again,
		"taking off a cover that is not there should not be a failure")
}

// ---------------------------------------------------------------------------
// WHO SEES IT, AND WHO CHANGES IT
// ---------------------------------------------------------------------------

func TestACoverIsReadByEveryoneTheCollectionIsSharedWith(t *testing.T) {
	t.Parallel()

	owner, reader, stranger := aPlayer(t), aPlayer(t), aPlayer(t)
	collectionId := aCollectionOf(t, owner, reader.Email)
	cover := helpers.APng(t, 10, 10, red)
	helpers.MustPutCollectionCover(t, owner.ApiClient, collectionId, helpers.PngCover(cover))

	assert.True(t, helpers.MustGetCollection(t, reader.ApiClient, collectionId).HasCover,
		"whoever the collection is shared with should hear it has a cover")
	served := helpers.MustGetCollectionCover(t, reader.ApiClient, collectionId)
	assert.True(t, bytes.Equal(cover, served.Content))

	res, err := stranger.GetCollectionCover(t.Context(),
		api.GetCollectionCoverParams{CollectionId: collectionId})
	require.NoError(t, err)
	notFound, ok := res.(*api.GetCollectionCoverNotFound)
	require.Truef(t, ok, "a stranger should not get the cover, got %#v", res)
	assert.Equal(t, api.ProblemDetailsErrorCodeCollectionNotFound, notFound.ErrorCode,
		"to a stranger the collection is not there, cover or not")
}

func TestOnlyTheOwnerCanChangeTheCover(t *testing.T) {
	t.Parallel()

	owner, reader := aPlayer(t), aPlayer(t)
	collectionId := aCollectionOf(t, owner, reader.Email)
	cover := helpers.APng(t, 10, 10, red)
	helpers.MustPutCollectionCover(t, owner.ApiClient, collectionId, helpers.PngCover(cover))

	put, err := reader.PutCollectionCover(t.Context(),
		helpers.PngCover(helpers.APng(t, 10, 10, blue)),
		api.PutCollectionCoverParams{CollectionId: collectionId})
	require.NoError(t, err)
	forbidden, ok := put.(*api.PutCollectionCoverForbidden)
	require.Truef(t, ok, "a reader should not be able to replace the cover, got %#v", put)
	assert.Equal(t, api.ProblemDetailsErrorCodeNotCollectionOwner, forbidden.ErrorCode)

	deleted, err := reader.DeleteCollectionCover(t.Context(),
		api.DeleteCollectionCoverParams{CollectionId: collectionId})
	require.NoError(t, err)
	assert.IsTypef(t, &api.DeleteCollectionCoverForbidden{}, deleted,
		"a reader should not be able to take the cover off")

	served := helpers.MustGetCollectionCover(t, owner.ApiClient, collectionId)
	assert.True(t, bytes.Equal(cover, served.Content), "the owner's cover should be left as it was")
}

// A deleted collection takes its cover along, and one brought back by writing
// it again comes back without it, the way it comes back without its pieces.
func TestADeletedCollectionTakesItsCoverAlong(t *testing.T) {
	t.Parallel()

	owner := aPlayer(t)
	collectionId := aCollectionOf(t, owner)
	helpers.MustPutCollectionCover(t, owner.ApiClient, collectionId,
		helpers.PngCover(helpers.APng(t, 10, 10, red)))

	res, err := owner.DeleteCollection(t.Context(),
		api.DeleteCollectionParams{CollectionId: collectionId})
	require.NoError(t, err)
	require.IsTypef(t, &api.DeleteCollectionNoContent{}, res, "got %#v", res)

	served, err := owner.GetCollectionCover(t.Context(),
		api.GetCollectionCoverParams{CollectionId: collectionId})
	require.NoError(t, err)
	notFound, ok := served.(*api.GetCollectionCoverNotFound)
	require.Truef(t, ok, "a deleted collection has no cover to serve, got %#v", served)
	assert.Equal(t, api.ProblemDetailsErrorCodeCollectionNotFound, notFound.ErrorCode)

	brought := helpers.MustPutCollection(t, owner.ApiClient, collectionId,
		helpers.WriteCollectionOf("Back again", nil))
	assert.False(t, brought.HasCover, "a collection brought back should come back without a cover")
}

// ---------------------------------------------------------------------------
// WHAT A COVER CAN BE
// ---------------------------------------------------------------------------

func TestACoverThatIsNotTheImageItSaysItIsIsRefused(t *testing.T) {
	t.Parallel()

	owner := aPlayer(t)
	collectionId := aCollectionOf(t, owner)

	tests := []struct {
		name  string
		cover api.PutCollectionCoverReq
	}{
		{name: "a JPEG sent as a PNG", cover: helpers.PngCover(helpers.AJpeg(t, 10, 10, red))},
		{name: "a PNG sent as a JPEG", cover: helpers.JpegCover(helpers.APng(t, 10, 10, red))},
		{name: "not an image at all", cover: helpers.PngCover([]byte("a picture of a book"))},
		{name: "nothing", cover: helpers.PngCover(nil)},
		{
			name:  "an image too wide to draw",
			cover: helpers.PngCover(helpers.APng(t, collection.MaxCoverSide+1, 1, red)),
		},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			res, err := owner.PutCollectionCover(t.Context(), tt.cover,
				api.PutCollectionCoverParams{CollectionId: collectionId})
			require.NoError(t, err)
			invalid, ok := res.(*api.PutCollectionCoverBadRequest)
			require.Truef(t, ok, "should have been refused, got %#v", res)
			assert.Equal(t, api.ProblemDetailsErrorCodeInvalidCollectionCover, invalid.ErrorCode)
		})
	}

	assert.False(t, helpers.MustGetCollection(t, owner.ApiClient, collectionId).HasCover,
		"nothing that was refused should have been stored")
}

func TestACoverPastTheLimitIsRefused(t *testing.T) {
	t.Parallel()

	owner := aPlayer(t)
	collectionId := aCollectionOf(t, owner)

	res, err := owner.PutCollectionCover(t.Context(),
		helpers.PngCover(make([]byte, collection.MaxCoverBytes+1)),
		api.PutCollectionCoverParams{CollectionId: collectionId})
	require.NoError(t, err)
	tooLarge, ok := res.(*api.PutCollectionCoverRequestEntityTooLarge)
	require.Truef(t, ok, "a cover past the limit should be refused, got %#v", res)
	assert.Equal(t, api.ProblemDetailsErrorCodeRequestBodyTooLarge, tooLarge.ErrorCode)
}

func TestACoverOfAnotherKindIsRefused(t *testing.T) {
	t.Parallel()

	owner := aPlayer(t)
	collectionId := aCollectionOf(t, owner)
	h := harness.NewScope()
	raw := helpers.Ensure(t, h.RawClient, "RawClient")

	res := raw.Do(t, helpers.Request{
		Method:      http.MethodPut,
		Path:        "/collections/" + collectionId.String() + "/cover",
		Token:       owner.Security.Token,
		ContentType: "image/gif",
		Body:        "GIF89a",
	})

	assert.Equalf(t, http.StatusUnsupportedMediaType, res.StatusCode,
		"a GIF is not a cover the server keeps: %s", res.Text())
	assert.Equal(t, api.ProblemDetailsErrorCodeUnsupportedMediaType, res.DecodeProblem(t).ErrorCode)
}

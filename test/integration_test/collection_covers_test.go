//go:build integration

package integration_test

import (
	"bytes"
	"image/color"
	"net/http"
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

// The collection says which cover it has; the image is handed over on its own,
// byte for byte as it was uploaded.
func TestACoverIsServedAsItWasUploaded(t *testing.T) {
	t.Parallel()

	owner := aPlayer(t)
	collectionId := aCollectionOf(t, owner)
	cover := helpers.APng(t, 40, 30, red)

	saved := helpers.MustPutCollectionCover(t, owner.ApiClient, collectionId, helpers.PngCover(cover))

	listed, ok := saved.Cover.Get()
	require.True(t, ok, "the collection should say it has a cover")
	assert.Equal(t, api.CollectionCoverMediaTypeImagePNG, listed.MediaType)
	assert.Equal(t, helpers.DigestOf(cover), listed.Digest)

	read, ok := helpers.MustGetCollection(t, owner.ApiClient, collectionId).Cover.Get()
	require.True(t, ok, "reading the collection again should say it has a cover too")
	assert.Equal(t, listed, read)

	served, mediaType := helpers.MustGetCollectionCover(t, owner.ApiClient, collectionId)
	assert.Equal(t, "image/png", mediaType)
	assert.True(t, bytes.Equal(cover, served), "the cover should come back as it was uploaded")
}

func TestACollectionWithoutACoverSaysSo(t *testing.T) {
	t.Parallel()

	owner := aPlayer(t)
	collectionId := aCollectionOf(t, owner)

	assert.False(t, helpers.MustGetCollection(t, owner.ApiClient, collectionId).Cover.IsSet(),
		"a collection nobody gave a cover has none")

	res, err := owner.GetCollectionCover(t.Context(),
		api.GetCollectionCoverParams{CollectionId: collectionId})
	require.NoError(t, err)
	notFound, ok := res.(*api.GetCollectionCoverNotFound)
	require.Truef(t, ok, "a collection without a cover has no cover to serve, got %#v", res)
	assert.Equal(t, api.ProblemDetailsErrorCodeCollectionCoverNotFound, notFound.ErrorCode)
}

// A new cover is a change to the collection for everyone who reads it, so it
// turns up in the window their next sync asks about, under a digest that is not
// the old one.
func TestReplacingACoverPutsTheCollectionInTheWindow(t *testing.T) {
	t.Parallel()

	owner := aPlayer(t)
	collectionId := aCollectionOf(t, owner)
	first := helpers.MustPutCollectionCover(t, owner.ApiClient, collectionId,
		helpers.PngCover(helpers.APng(t, 10, 10, red)))

	since := first.LastChangedAt.Add(time.Millisecond)
	replacement := helpers.AJpeg(t, 10, 10, blue)
	second := helpers.MustPutCollectionCover(t, owner.ApiClient, collectionId,
		helpers.JpegCover(replacement))

	listed := helpers.MustListCollections(t, owner.ApiClient, api.ListCollectionsParams{
		ChangesSince: since,
		ChangesUntil: time.Now().Add(time.Minute),
	})
	found, ok := helpers.FindCollection(listed, collectionId)
	require.True(t, ok, "a new cover should put the collection in the window")
	cover, ok := found.Cover.Get()
	require.True(t, ok)
	assert.Equal(t, api.CollectionCoverMediaTypeImageJpeg, cover.MediaType)
	assert.Equal(t, helpers.DigestOf(replacement), cover.Digest)
	assert.NotEqual(t, first.Cover.Value.Digest, second.Cover.Value.Digest)

	served, mediaType := helpers.MustGetCollectionCover(t, owner.ApiClient, collectionId)
	assert.Equal(t, "image/jpeg", mediaType)
	assert.True(t, bytes.Equal(replacement, served), "the replacement should be what is served")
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
	saved, ok := res.(*api.Collection)
	require.Truef(t, ok, "taking a cover off should answer the collection, got %#v", res)
	assert.False(t, saved.Cover.IsSet(), "the collection should have no cover left")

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
	assert.IsTypef(t, &api.Collection{}, again,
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

	asReader, ok := helpers.MustGetCollection(t, reader.ApiClient, collectionId).Cover.Get()
	require.True(t, ok, "whoever the collection is shared with should hear it has a cover")
	assert.Equal(t, helpers.DigestOf(cover), asReader.Digest)
	served, _ := helpers.MustGetCollectionCover(t, reader.ApiClient, collectionId)
	assert.True(t, bytes.Equal(cover, served))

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

	served, _ := helpers.MustGetCollectionCover(t, owner.ApiClient, collectionId)
	assert.True(t, bytes.Equal(cover, served), "the owner's cover should be left as it was")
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
	assert.False(t, brought.Cover.IsSet(), "a collection brought back should come back without a cover")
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

	assert.False(t, helpers.MustGetCollection(t, owner.ApiClient, collectionId).Cover.IsSet(),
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

//go:build integration

package integration_test

import (
	"testing"

	"score/internal/api"
	"score/test/integration_test/helpers"

	"github.com/google/uuid"
	"github.com/stretchr/testify/assert"
	"github.com/stretchr/testify/require"
)

// timesListed counts how often a listing names a collection, whole or as a
// headstone. A collection is in a listing once: twice is a client being told
// two things about the same collection at once.
func timesListed(collections api.GetCollectionsResponse, collectionId uuid.UUID) int {
	times := 0
	for _, item := range collections {
		if c, ok := item.GetCollection(); ok && c.ID == collectionId {
			times++
		}
		if d, ok := item.GetDeletedResource(); ok && d.ID == collectionId {
			times++
		}
	}
	return times
}

// ---------------------------------------------------------------------------
// A PUBLIC COLLECTION IS EVERYBODY'S TO READ
// ---------------------------------------------------------------------------

// Public is read by everybody who signs in, the way shared is read by the
// addresses on it: to read, to play from, and to read their own way — never to
// change.
func TestAPublicCollectionIsReadByEveryone(t *testing.T) {
	t.Parallel()

	owner, stranger := aPlayer(t), aPlayer(t)
	scoreId := aScore(t)

	collectionId := uuid.New()
	helpers.MustPutCollection(t, owner.ApiClient, collectionId,
		helpers.PublicWriteCollectionOf("Everybody's book", []string{"bas@example.com"}))
	entry := helpers.MustFillCollection(t, owner.ApiClient, collectionId, scoreId)[0]

	asOwner := helpers.MustGetCollection(t, owner.ApiClient, collectionId)
	assert.True(t, asOwner.IsPublic)
	assert.True(t, asOwner.IsOwner)

	asStranger := helpers.MustGetCollection(t, stranger.ApiClient, collectionId)
	assert.Equal(t, "Everybody's book", asStranger.Title)
	assert.True(t, asStranger.IsPublic, "whether it is public is told to whoever reads it")
	assert.False(t, asStranger.IsOwner)
	assert.False(t, asStranger.IsSharedWithCaller, "it is not shared with them; they read it because it is public")
	assert.Empty(t, asStranger.SharedWith, "who else it is shared with is still the owner's business")
	require.Len(t, asStranger.Entries, 1)

	listed := helpers.MustListCollections(t, stranger.ApiClient, api.ListCollectionsParams{
		ChangesSince: aWhileAgo(),
		ChangesUntil: soon(),
	})
	_, found := helpers.FindCollection(listed, collectionId)
	assert.True(t, found, "a public collection should reach everybody's devices")

	score := mustGetScore(t, stranger.ApiClient, scoreId)
	assert.Equal(t, scoreId, score.ID, "what is in a public collection is readable by whoever can read it")

	helpers.MustPutCollectionEntryView(t, stranger.ApiClient, collectionId, entry.ID,
		helpers.AView(3))
	assert.Equal(t, 3,
		helpers.MustGetCollection(t, stranger.ApiClient, collectionId).Entries[0].View.Transposition,
		"everybody who reads it reads it their own way")
	assert.Equal(t, 0,
		helpers.MustGetCollection(t, owner.ApiClient, collectionId).Entries[0].View.Transposition,
		"and nobody else's")

	putEntry, err := stranger.PutCollectionEntry(t.Context(), helpers.ACollectionEntry(aScore(t)),
		api.PutCollectionEntryParams{CollectionId: collectionId, EntryId: uuid.New()})
	require.NoError(t, err)
	assert.IsTypef(t, &api.PutCollectionEntryForbidden{}, putEntry,
		"what is in a public collection is still the owner's to say, got %#v", putEntry)

	putCollection, err := stranger.PutCollection(t.Context(),
		helpers.PrivateWriteCollectionOf("Mine now", nil),
		api.PutCollectionParams{CollectionId: collectionId})
	require.NoError(t, err)
	assert.IsTypef(t, &api.PutCollectionForbidden{}, putCollection,
		"a public collection is still the owner's to change, got %#v", putCollection)

	deleted, err := stranger.DeleteCollection(t.Context(),
		api.DeleteCollectionParams{CollectionId: collectionId})
	require.NoError(t, err)
	assert.IsTypef(t, &api.DeleteCollectionNotFound{}, deleted, "got %#v", deleted)
	assert.Equal(t, "Everybody's book", helpers.MustGetCollection(t, owner.ApiClient, collectionId).Title)
}

func TestACollectionIsPrivateUntilItIsMadePublic(t *testing.T) {
	t.Parallel()

	owner, stranger := aPlayer(t), aPlayer(t)

	collectionId := uuid.New()
	saved := helpers.MustPutCollection(t, owner.ApiClient, collectionId,
		helpers.WriteCollectionOf("Ours", nil))
	assert.False(t, saved.IsPublic)

	res, err := stranger.GetCollection(t.Context(),
		api.GetCollectionParams{CollectionId: collectionId})
	require.NoError(t, err)
	assert.IsTypef(t, &api.GetCollectionNotFound{}, res, "got %#v", res)
}

// A client that does not know about public collections still writes titles,
// and correcting one must not make the collection private behind the owner's
// back.
func TestWritingACollectionWithoutSayingLeavesItPublic(t *testing.T) {
	t.Parallel()

	owner, stranger := aPlayer(t), aPlayer(t)

	collectionId := uuid.New()
	helpers.MustPutCollection(t, owner.ApiClient, collectionId,
		helpers.PublicWriteCollectionOf("Everybody's book", nil))
	saved := helpers.MustPutCollection(t, owner.ApiClient, collectionId,
		helpers.WriteCollectionOf("Everybody's book, corrected", nil))

	assert.True(t, saved.IsPublic)
	assert.Equal(t, "Everybody's book, corrected",
		helpers.MustGetCollection(t, stranger.ApiClient, collectionId).Title)
}

// A public collection that is also shared with somebody is theirs the way a
// shared one is, and they are told so: it is one they keep rather than one
// they came across.
func TestAPublicCollectionSharedWithSomebodySaysSo(t *testing.T) {
	t.Parallel()

	owner, reader := aPlayer(t), aPlayer(t)

	collectionId := uuid.New()
	helpers.MustPutCollection(t, owner.ApiClient, collectionId,
		helpers.PublicWriteCollectionOf("The band's book", []string{reader.Email}))

	asReader := helpers.MustGetCollection(t, reader.ApiClient, collectionId)
	assert.True(t, asReader.IsSharedWithCaller)
	assert.True(t, asReader.IsPublic)

	asOwner := helpers.MustGetCollection(t, owner.ApiClient, collectionId)
	assert.False(t, asOwner.IsSharedWithCaller, "an owner is never on their own list")
}

// ---------------------------------------------------------------------------
// MAKING IT PRIVATE AGAIN
// ---------------------------------------------------------------------------

// Making a collection private has to reach everybody who could only read it
// because it was public, the way taking an address off it does: they are told
// it is gone. Whoever it is shared with keeps it.
func TestMakingACollectionPrivateTakesItAwayFromEverybodyElse(t *testing.T) {
	t.Parallel()

	owner, reader, stranger := aPlayer(t), aPlayer(t), aPlayer(t)
	scoreId := aScore(t)

	collectionId := uuid.New()
	helpers.MustPutCollection(t, owner.ApiClient, collectionId,
		helpers.PublicWriteCollectionOf("Public for now", []string{reader.Email}))
	helpers.MustFillCollection(t, owner.ApiClient, collectionId, scoreId)
	require.Equal(t, "Public for now",
		helpers.MustGetCollection(t, stranger.ApiClient, collectionId).Title)

	helpers.MustPutCollection(t, owner.ApiClient, collectionId,
		helpers.PrivateWriteCollectionOf("Renamed since", []string{reader.Email}))

	window := api.ListCollectionsParams{ChangesSince: aWhileAgo(), ChangesUntil: soon()}

	res, err := stranger.GetCollection(t.Context(),
		api.GetCollectionParams{CollectionId: collectionId})
	require.NoError(t, err)
	assert.IsTypef(t, &api.GetCollectionNotFound{}, res,
		"a collection that is no longer public should no longer be readable, got %#v", res)

	asStranger := helpers.MustListCollections(t, stranger.ApiClient, window)
	_, listedWhole := helpers.FindCollection(asStranger, collectionId)
	assert.False(t, listedWhole, "what the collection is like since is none of their business")
	gone, found := helpers.FindDeletedCollection(asStranger, collectionId)
	require.True(t, found, "a collection made private should be listed as deleted to everybody else, so their devices drop it")
	assert.False(t, gone.DeletedAt.IsZero(), "it is gone from the moment it was made private")

	asReader := helpers.MustListCollections(t, reader.ApiClient, window)
	kept, found := helpers.FindCollection(asReader, collectionId)
	require.True(t, found, "whoever it is shared with keeps it")
	assert.Equal(t, "Renamed since", kept.Title)
	assert.Equal(t, 1, timesListed(asReader, collectionId))

	asOwner := helpers.MustListCollections(t, owner.ApiClient, window)
	mine, found := helpers.FindCollection(asOwner, collectionId)
	require.True(t, found, "making a collection private does not delete it for the owner")
	assert.False(t, mine.IsPublic)
	assert.Len(t, mine.Entries, 1)
	assert.Equal(t, 1, timesListed(asOwner, collectionId))
}

func TestMakingACollectionPublicAgainBringsItBack(t *testing.T) {
	t.Parallel()

	owner, stranger := aPlayer(t), aPlayer(t)

	collectionId := uuid.New()
	helpers.MustPutCollection(t, owner.ApiClient, collectionId,
		helpers.PublicWriteCollectionOf("On and off", nil))
	helpers.MustPutCollection(t, owner.ApiClient, collectionId,
		helpers.PrivateWriteCollectionOf("On and off", nil))
	helpers.MustPutCollection(t, owner.ApiClient, collectionId,
		helpers.PublicWriteCollectionOf("On again", nil))

	listed := helpers.MustListCollections(t, stranger.ApiClient, api.ListCollectionsParams{
		ChangesSince: aWhileAgo(),
		ChangesUntil: soon(),
	})
	again, found := helpers.FindCollection(listed, collectionId)
	require.True(t, found, "a collection made public again should be listed")
	assert.Equal(t, "On again", again.Title)
	assert.Equal(t, 1, timesListed(listed, collectionId),
		"a collection made public again should not also be listed as gone")
}

// Taking somebody off a public collection leaves them able to read it, as
// everybody can; they are not told it is gone while it is not.
func TestTakingSomebodyOffAPublicCollectionLeavesItReadable(t *testing.T) {
	t.Parallel()

	owner, reader := aPlayer(t), aPlayer(t)

	collectionId := uuid.New()
	helpers.MustPutCollection(t, owner.ApiClient, collectionId,
		helpers.PublicWriteCollectionOf("Everybody's book", []string{reader.Email}))
	helpers.MustPutCollection(t, owner.ApiClient, collectionId,
		helpers.PublicWriteCollectionOf("Everybody's book", nil))

	asReader := helpers.MustGetCollection(t, reader.ApiClient, collectionId)
	assert.False(t, asReader.IsSharedWithCaller)

	listed := helpers.MustListCollections(t, reader.ApiClient, api.ListCollectionsParams{
		ChangesSince: aWhileAgo(),
		ChangesUntil: soon(),
	})
	_, found := helpers.FindCollection(listed, collectionId)
	assert.True(t, found)
	assert.Equal(t, 1, timesListed(listed, collectionId),
		"a collection that can still be read should not also be listed as gone")

	// And when it is made private afterwards, they hear it once.
	helpers.MustPutCollection(t, owner.ApiClient, collectionId,
		helpers.PrivateWriteCollectionOf("Everybody's book", nil))

	listed = helpers.MustListCollections(t, reader.ApiClient, api.ListCollectionsParams{
		ChangesSince: aWhileAgo(),
		ChangesUntil: soon(),
	})
	_, gone := helpers.FindDeletedCollection(listed, collectionId)
	assert.True(t, gone)
	assert.Equal(t, 1, timesListed(listed, collectionId))
}

// Taking an address off and making the collection private in the same write is
// one thing that happened to the reader, and they hear it once.
func TestTakingSomebodyOffAndMakingItPrivateAtOnceIsToldOnce(t *testing.T) {
	t.Parallel()

	owner, reader := aPlayer(t), aPlayer(t)

	collectionId := uuid.New()
	helpers.MustPutCollection(t, owner.ApiClient, collectionId,
		helpers.PublicWriteCollectionOf("Everybody's book", []string{reader.Email}))
	helpers.MustPutCollection(t, owner.ApiClient, collectionId,
		helpers.PrivateWriteCollectionOf("Everybody's book", nil))

	listed := helpers.MustListCollections(t, reader.ApiClient, api.ListCollectionsParams{
		ChangesSince: aWhileAgo(),
		ChangesUntil: soon(),
	})
	_, gone := helpers.FindDeletedCollection(listed, collectionId)
	assert.True(t, gone)
	assert.Equal(t, 1, timesListed(listed, collectionId))
}

// ---------------------------------------------------------------------------
// DELETING IT
// ---------------------------------------------------------------------------

// Anybody could be holding a copy of a public collection, so everybody is told
// when it is deleted.
func TestDeletingAPublicCollectionIsToldToEverybody(t *testing.T) {
	t.Parallel()

	owner, stranger := aPlayer(t), aPlayer(t)

	collectionId := uuid.New()
	helpers.MustPutCollection(t, owner.ApiClient, collectionId,
		helpers.PublicWriteCollectionOf("Everybody's book", nil))
	mustDeleteCollection(t, owner.ApiClient, collectionId)

	listed := helpers.MustListCollections(t, stranger.ApiClient, api.ListCollectionsParams{
		ChangesSince: aWhileAgo(),
		ChangesUntil: soon(),
	})
	_, gone := helpers.FindDeletedCollection(listed, collectionId)
	assert.True(t, gone, "a deleted public collection should be listed as gone to everybody")
	assert.Equal(t, 1, timesListed(listed, collectionId))
}

// A collection made private and then deleted takes the note that it was made
// private along; the deletion has to say the same to the same people.
func TestDeletingACollectionThatWasPublicIsToldToEverybody(t *testing.T) {
	t.Parallel()

	owner, stranger := aPlayer(t), aPlayer(t)

	collectionId := uuid.New()
	helpers.MustPutCollection(t, owner.ApiClient, collectionId,
		helpers.PublicWriteCollectionOf("Everybody's book", nil))
	helpers.MustPutCollection(t, owner.ApiClient, collectionId,
		helpers.PrivateWriteCollectionOf("Everybody's book", nil))
	mustDeleteCollection(t, owner.ApiClient, collectionId)

	listed := helpers.MustListCollections(t, stranger.ApiClient, api.ListCollectionsParams{
		ChangesSince: aWhileAgo(),
		ChangesUntil: soon(),
	})
	_, gone := helpers.FindDeletedCollection(listed, collectionId)
	assert.True(t, gone)
	assert.Equal(t, 1, timesListed(listed, collectionId))
}

// Writing a deleted public collection back as a private one keeps telling
// everybody it is gone: the headstone that told them so goes with the
// deletion, so it is written down as its being made private.
func TestBringingBackADeletedPublicCollectionAsPrivateKeepsItGone(t *testing.T) {
	t.Parallel()

	owner, stranger := aPlayer(t), aPlayer(t)

	collectionId := uuid.New()
	helpers.MustPutCollection(t, owner.ApiClient, collectionId,
		helpers.PublicWriteCollectionOf("Everybody's book", nil))
	mustDeleteCollection(t, owner.ApiClient, collectionId)
	helpers.MustPutCollection(t, owner.ApiClient, collectionId,
		helpers.WriteCollectionOf("Ours now", nil))

	listed := helpers.MustListCollections(t, stranger.ApiClient, api.ListCollectionsParams{
		ChangesSince: aWhileAgo(),
		ChangesUntil: soon(),
	})
	_, listedWhole := helpers.FindCollection(listed, collectionId)
	assert.False(t, listedWhole)
	_, gone := helpers.FindDeletedCollection(listed, collectionId)
	assert.True(t, gone)
}

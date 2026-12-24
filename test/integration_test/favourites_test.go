//go:build integration

package integration_test

import (
	"testing"
	"time"

	"score/internal/api"
	"score/test/integration_test/helpers"

	"github.com/google/uuid"
	"github.com/stretchr/testify/assert"
	"github.com/stretchr/testify/require"
)

// theNextWholeSecond waits for a second to start and answers it. A window is
// asked for as an RFC 3339 moment, which carries no fraction of a second, so
// one that has to start after something that was just written starts there.
func theNextWholeSecond() time.Time {
	next := time.Now().Add(time.Second).Truncate(time.Second)
	time.Sleep(time.Until(next) + 10*time.Millisecond)
	return next
}

func findScore(t *testing.T, client *helpers.ApiClient, since time.Time, scoreId uuid.UUID) (api.Score, bool) {
	t.Helper()

	res, err := client.ListScores(t.Context(), api.ListScoresParams{ChangesSince: since, ChangesUntil: soon()})
	require.NoError(t, err)
	page, ok := res.(*api.GetScoresResponse)
	require.Truef(t, ok, "expected a page of scores, got %#v", res)
	for _, item := range *page {
		if score, ok := item.GetScore(); ok && score.ID == scoreId {
			return score, true
		}
	}
	return api.Score{}, false
}

func TestAFavouriteScoreIsOnlyTheFavouriteOfWhoMarkedIt(t *testing.T) {
	t.Parallel()

	player, somebodyElse := aPlayer(t), aPlayer(t)
	scoreId := aScore(t)
	before := mustGetScore(t, player.ApiClient, scoreId)
	assert.False(t, before.IsFavourite)
	since := theNextWholeSecond()

	// Twice, since marking what is marked already is no mistake.
	for range 2 {
		res, err := player.PutScoreFavourite(t.Context(), api.PutScoreFavouriteParams{ScoreId: scoreId})
		require.NoError(t, err)
		require.IsType(t, &api.PutScoreFavouriteNoContent{}, res)
	}

	after := mustGetScore(t, player.ApiClient, scoreId)
	assert.True(t, after.IsFavourite)
	assert.Equal(t, before.LastChangedAt, after.LastChangedAt,
		"a device would fetch the document again for a favourite")
	assert.False(t, mustGetScore(t, somebodyElse.ApiClient, scoreId).IsFavourite)

	listed, inTheirWindow := findScore(t, player.ApiClient, since, scoreId)
	assert.True(t, inTheirWindow, "a favourite should reach the player's other devices")
	assert.True(t, listed.IsFavourite)
	_, inTheOthersWindow := findScore(t, somebodyElse.ApiClient, since, scoreId)
	assert.False(t, inTheOthersWindow, "somebody else's favourite is not a change for this caller")

	since = theNextWholeSecond()
	res, err := player.DeleteScoreFavourite(t.Context(), api.DeleteScoreFavouriteParams{ScoreId: scoreId})
	require.NoError(t, err)
	require.IsType(t, &api.DeleteScoreFavouriteNoContent{}, res)

	assert.False(t, mustGetScore(t, player.ApiClient, scoreId).IsFavourite)
	listed, inTheirWindow = findScore(t, player.ApiClient, since, scoreId)
	assert.True(t, inTheirWindow, "the player's other devices should hear it is no favourite any more")
	assert.False(t, listed.IsFavourite)
}

func TestAFavouriteSetIsOnlyTheFavouriteOfWhoMarkedIt(t *testing.T) {
	t.Parallel()

	owner, bandMember := aPlayer(t), aPlayer(t)
	setId := uuid.New()
	saved := helpers.MustPutSet(t, owner.ApiClient, setId,
		helpers.WriteSetOf("Friday", []string{bandMember.Email}))
	assert.False(t, saved.IsFavourite)
	since := theNextWholeSecond()

	res, err := bandMember.PutSetFavourite(t.Context(), api.PutSetFavouriteParams{SetId: setId})
	require.NoError(t, err)
	require.IsType(t, &api.PutSetFavouriteNoContent{}, res)

	assert.True(t, helpers.MustGetSet(t, bandMember.ApiClient, setId).IsFavourite)
	assert.False(t, helpers.MustGetSet(t, owner.ApiClient, setId).IsFavourite)

	listed, inTheirWindow := helpers.FindSet(helpers.MustListSets(t, bandMember.ApiClient,
		api.ListSetsParams{ChangesSince: since, ChangesUntil: soon()}), setId)
	assert.True(t, inTheirWindow, "a favourite should reach the player's other devices")
	assert.True(t, listed.IsFavourite)
	_, inTheOwnersWindow := helpers.FindSet(helpers.MustListSets(t, owner.ApiClient,
		api.ListSetsParams{ChangesSince: since, ChangesUntil: soon()}), setId)
	assert.False(t, inTheOwnersWindow, "somebody else's favourite is not a change for the owner")

	since = theNextWholeSecond()
	unmarked, err := bandMember.DeleteSetFavourite(t.Context(), api.DeleteSetFavouriteParams{SetId: setId})
	require.NoError(t, err)
	require.IsType(t, &api.DeleteSetFavouriteNoContent{}, unmarked)
	listed, inTheirWindow = helpers.FindSet(helpers.MustListSets(t, bandMember.ApiClient,
		api.ListSetsParams{ChangesSince: since, ChangesUntil: soon()}), setId)
	assert.True(t, inTheirWindow, "the player's other devices should hear it is no favourite any more")
	assert.False(t, listed.IsFavourite)
}

func TestAFavouriteCollectionIsOnlyTheFavouriteOfWhoMarkedIt(t *testing.T) {
	t.Parallel()

	owner, reader := aPlayer(t), aPlayer(t)
	collectionId := uuid.New()
	helpers.MustPutCollection(t, owner.ApiClient, collectionId, helpers.WriteCollectionOf("Standards", nil))
	since := theNextWholeSecond()

	find := func(client *helpers.ApiClient, since time.Time) (api.Collection, bool) {
		return helpers.FindCollection(helpers.MustListCollections(t, client,
			api.ListCollectionsParams{ChangesSince: since, ChangesUntil: soon()}), collectionId)
	}

	res, err := reader.PutCollectionFavourite(t.Context(),
		api.PutCollectionFavouriteParams{CollectionId: collectionId})
	require.NoError(t, err)
	require.IsType(t, &api.PutCollectionFavouriteNoContent{}, res)

	listed, inTheirWindow := find(reader.ApiClient, since)
	assert.True(t, inTheirWindow, "a favourite should reach the player's other devices")
	assert.True(t, listed.IsFavourite)
	_, inTheOwnersWindow := find(owner.ApiClient, since)
	assert.False(t, inTheOwnersWindow, "somebody else's favourite is not a change for the owner")
	asTheOwnerSeesIt, _ := find(owner.ApiClient, aWhileAgo())
	assert.False(t, asTheOwnerSeesIt.IsFavourite)

	since = theNextWholeSecond()
	unmarked, err := reader.DeleteCollectionFavourite(t.Context(),
		api.DeleteCollectionFavouriteParams{CollectionId: collectionId})
	require.NoError(t, err)
	require.IsType(t, &api.DeleteCollectionFavouriteNoContent{}, unmarked)
	listed, inTheirWindow = find(reader.ApiClient, since)
	assert.True(t, inTheirWindow, "the player's other devices should hear it is no favourite any more")
	assert.False(t, listed.IsFavourite)
}

func TestWhatIsNotThereCannotBeAFavourite(t *testing.T) {
	t.Parallel()

	player := aPlayer(t)

	score, err := player.PutScoreFavourite(t.Context(), api.PutScoreFavouriteParams{ScoreId: uuid.New()})
	require.NoError(t, err)
	assert.IsType(t, &api.PutScoreFavouriteNotFound{}, score)

	collection, err := player.PutCollectionFavourite(t.Context(),
		api.PutCollectionFavouriteParams{CollectionId: uuid.New()})
	require.NoError(t, err)
	assert.IsType(t, &api.PutCollectionFavouriteNotFound{}, collection)

	// A set of somebody else's is there, but that is not for this player to know.
	setId := uuid.New()
	helpers.MustPutSet(t, aPlayer(t).ApiClient, setId, helpers.WriteSetOf("Private", nil))
	set, err := player.PutSetFavourite(t.Context(), api.PutSetFavouriteParams{SetId: setId})
	require.NoError(t, err)
	assert.IsType(t, &api.PutSetFavouriteNotFound{}, set)
	unmarked, err := player.DeleteSetFavourite(t.Context(), api.DeleteSetFavouriteParams{SetId: setId})
	require.NoError(t, err)
	assert.IsType(t, &api.DeleteSetFavouriteNotFound{}, unmarked)
}

// A score is deleted whoever's favourite it is: only a set or a collection it
// is in keeps it.
func TestAFavouriteScoreCanBeDeleted(t *testing.T) {
	t.Parallel()

	player, editor := aPlayer(t), anEditor(t)
	scoreId := aScore(t)
	_, err := player.PutScoreFavourite(t.Context(), api.PutScoreFavouriteParams{ScoreId: scoreId})
	require.NoError(t, err)

	res, err := editor.DeleteScore(t.Context(), api.DeleteScoreParams{ScoreId: scoreId})
	require.NoError(t, err)
	assert.IsType(t, &api.DeleteScoreNoContent{}, res)
}

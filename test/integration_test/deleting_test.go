//go:build integration

package integration_test

import (
	"context"
	"encoding/json"
	"net/http"
	"net/url"
	"testing"
	"time"

	"score/internal/api"
	"score/internal/auth"
	"score/test/integration_test/helpers"

	"github.com/google/uuid"
	"github.com/jackc/pgx/v5"
	"github.com/stretchr/testify/assert"
	"github.com/stretchr/testify/require"
)

func mustDeleteCollection(t *testing.T, client *helpers.ApiClient, collectionId uuid.UUID) {
	t.Helper()

	res, err := client.DeleteCollection(t.Context(), api.DeleteCollectionParams{CollectionId: collectionId})
	require.NoErrorf(t, err, "failed to delete collection %s", collectionId)
	require.IsTypef(t, &api.DeleteCollectionNoContent{}, res,
		"failed to delete collection %s: %#v", collectionId, res)
}

// ---------------------------------------------------------------------------
// SETS
// ---------------------------------------------------------------------------

// Deleting a set takes everything in it with it, so writing one under the same
// id again starts from nothing rather than from what was deleted.
func TestDeletingASetRemovesWhatWasInIt(t *testing.T) {
	t.Parallel()

	owner, bandMember := aPlayer(t), aPlayer(t)
	scoreId := aScore(t)

	setId, entryId := uuid.New(), uuid.New()
	helpers.MustPutSet(t, owner.ApiClient, setId,
		helpers.WriteSetOf("Friday", []string{bandMember.Email}))
	helpers.MustPutEntry(t, owner.ApiClient, setId, entryId, helpers.AnEntry(scoreId, 0))

	mustDeleteSet(t, owner.ApiClient, setId)

	res, err := owner.GetSet(t.Context(), api.GetSetParams{SetId: setId})
	require.NoError(t, err)
	assert.IsTypef(t, &api.GetSetNotFound{}, res, "a deleted set should not be readable, got %#v", res)

	helpers.MustPutSet(t, owner.ApiClient, setId, helpers.WriteSetOf("Friday again", nil))

	revived := helpers.MustGetSet(t, owner.ApiClient, setId)
	assert.Equal(t, "Friday again", revived.Title)
	assert.Empty(t, revived.Entries, "what was played in a deleted set should be gone")
	assert.Empty(t, revived.SharedWith, "who a deleted set was shared with should be gone")

	listed := helpers.MustListSets(t, owner.ApiClient,
		api.ListSetsParams{ChangesSince: aWhileAgo(), ChangesUntil: soon()})
	_, listedAsGone := helpers.FindDeletedSet(listed, setId)
	assert.False(t, listedAsGone, "a set that was brought back should no longer be listed as gone")
}

// Whoever a set was shared with when it was deleted is told it is gone, and so
// is whoever had been taken off it before and may not have synced since.
func TestADeletedSetIsListedToWhoeverItWasSharedWith(t *testing.T) {
	t.Parallel()

	owner, bandMember, formerMember, stranger := aPlayer(t), aPlayer(t), aPlayer(t), aPlayer(t)

	setId := uuid.New()
	helpers.MustPutSet(t, owner.ApiClient, setId,
		helpers.WriteSetOf("Friday", []string{bandMember.Email, formerMember.Email}))
	helpers.MustPutSet(t, owner.ApiClient, setId,
		helpers.WriteSetOf("Friday", []string{bandMember.Email}))

	mustDeleteSet(t, owner.ApiClient, setId)

	for name, who := range map[string]player{
		"the owner":            owner,
		"a band member":        bandMember,
		"a former band member": formerMember,
	} {
		listed := helpers.MustListSets(t, who.ApiClient,
			api.ListSetsParams{ChangesSince: aWhileAgo(), ChangesUntil: soon()})
		gone, found := helpers.FindDeletedSet(listed, setId)
		assert.Truef(t, found, "%s should be told the set is gone", name)
		assert.Falsef(t, gone.DeletedAt.IsZero(), "%s should be told when the set went", name)
		_, listedWhole := helpers.FindSet(listed, setId)
		assert.Falsef(t, listedWhole, "%s should not be listed the set as if it were there", name)
	}

	listed := helpers.MustListSets(t, stranger.ApiClient,
		api.ListSetsParams{ChangesSince: aWhileAgo(), ChangesUntil: soon()})
	_, found := helpers.FindDeletedSet(listed, setId)
	assert.False(t, found, "somebody the set had nothing to do with should not hear of it")
}

func TestADeletedSetCannotBeTakenOverBySomebodyElse(t *testing.T) {
	t.Parallel()

	owner, stranger := aPlayer(t), aPlayer(t)

	setId := uuid.New()
	helpers.MustPutSet(t, owner.ApiClient, setId, helpers.WriteSetOf("Mine", nil))
	mustDeleteSet(t, owner.ApiClient, setId)

	res, err := stranger.PutSet(t.Context(), helpers.WriteSetOf("Theirs", nil),
		api.PutSetParams{SetId: setId})
	require.NoError(t, err)
	assert.IsTypef(t, &api.PutSetForbidden{}, res, "got %#v", res)
}

// Without With-Scores, the scores in a deleted set stay where they are: the
// set is the owner's, the scores everybody's.
func TestDeletingASetLeavesItsScores(t *testing.T) {
	t.Parallel()

	owner := aPlayer(t)
	scoreId := aScore(t)

	setId := uuid.New()
	helpers.MustPutSet(t, owner.ApiClient, setId, helpers.WriteSetOf("Friday", nil))
	helpers.MustPutEntry(t, owner.ApiClient, setId, uuid.New(), helpers.AnEntry(scoreId, 0))

	mustDeleteSet(t, owner.ApiClient, setId)

	assert.Equal(t, scoreId, mustGetScore(t, owner.ApiClient, scoreId).ID,
		"a score should stay when only its set is deleted")
}

// mustDeleteSetWithItsScores deletes a set along with its scores, and answers
// what the server says became of them.
func mustDeleteSetWithItsScores(t *testing.T, client *helpers.ApiClient, setId uuid.UUID) *api.DeletedScores {
	t.Helper()

	res, err := client.DeleteSet(t.Context(), api.DeleteSetParams{
		SetId:      setId,
		WithScores: api.NewOptBool(true),
	})
	require.NoErrorf(t, err, "failed to delete set %s with its scores", setId)
	scores, ok := res.(*api.DeletedScores)
	require.Truef(t, ok, "failed to delete set %s with its scores: %#v", setId, res)
	return scores
}

// The music of a one-off gig goes with it: the set and every score in it, in
// one request, each score told to every device as gone. A song played twice is
// one score, and an entry on paper has no score to delete.
func TestDeletingASetWithItsScoresDeletesThem(t *testing.T) {
	t.Parallel()

	editor, reader := anEditor(t), aPlayer(t)
	first, second := uuid.New(), uuid.New()
	helpers.MustPutScore(t, editor.ApiClient, first, helpers.MusicXmlWithWorkAndMovement)
	helpers.MustPutScore(t, editor.ApiClient, second, helpers.MusicXmlWithTwoComposers)

	setId := uuid.New()
	helpers.MustPutSet(t, editor.ApiClient, setId, helpers.WriteSetOf("A wedding", []string{reader.Email}))
	helpers.MustPutEntry(t, editor.ApiClient, setId, uuid.New(), helpers.AnEntry(first, 0))
	helpers.MustPutEntry(t, editor.ApiClient, setId, uuid.New(), helpers.APaperEntry("First dance", 1))
	helpers.MustPutEntry(t, editor.ApiClient, setId, uuid.New(), helpers.AnEntry(second, 2))
	helpers.MustPutEntry(t, editor.ApiClient, setId, uuid.New(), helpers.AnEntry(first, 3))

	scores := mustDeleteSetWithItsScores(t, editor.ApiClient, setId)

	assert.ElementsMatch(t, []uuid.UUID{first, second}, scores.Deleted)
	assert.Empty(t, scores.Kept)

	res, err := editor.GetSet(t.Context(), api.GetSetParams{SetId: setId})
	require.NoError(t, err)
	assert.IsTypef(t, &api.GetSetNotFound{}, res, "the set should be gone, got %#v", res)
	listed := helpers.MustListSets(t, reader.ApiClient, api.ListSetsParams{
		ChangesSince: aWhileAgo(),
		ChangesUntil: soon(),
	})
	_, toldItIsGone := helpers.FindDeletedSet(listed, setId)
	assert.True(t, toldItIsGone, "whoever the set was shared with should be told it is gone")

	for _, scoreId := range []uuid.UUID{first, second} {
		assert.Zero(t, harness.CountRows(t, "score_files", scoreId.String()), "the document should be gone")
		assert.Zero(t, harness.CountRows(t, "scores", scoreId.String()), "the metadata should be gone")
	}
	assert.Subset(t, deletedIdsOf(mustListScoresWithDeleted(t, reader.ApiClient, aWhileAgo(), soon())),
		[]uuid.UUID{first, second}, "every viewer should be told the scores are gone")
}

// A score that is also in another set or a collection, whoever's, is kept, and
// the rest of the gig still goes.
func TestDeletingASetWithItsScoresKeepsTheOnesThatAreElsewhere(t *testing.T) {
	t.Parallel()

	editor, stranger := anEditor(t), aPlayer(t)
	onlyHere, inAnotherSet, inACollection := uuid.New(), uuid.New(), uuid.New()
	for _, scoreId := range []uuid.UUID{onlyHere, inAnotherSet, inACollection} {
		helpers.MustPutScore(t, editor.ApiClient, scoreId, helpers.MusicXmlWithWorkAndMovement)
	}

	setId := uuid.New()
	helpers.MustPutSet(t, editor.ApiClient, setId, helpers.WriteSetOf("A wedding", nil))
	for position, scoreId := range []uuid.UUID{onlyHere, inAnotherSet, inACollection} {
		helpers.MustPutEntry(t, editor.ApiClient, setId, uuid.New(), helpers.AnEntry(scoreId, position))
	}

	otherSetId, collectionId := uuid.New(), uuid.New()
	helpers.MustPutSet(t, stranger.ApiClient, otherSetId, helpers.WriteSetOf("A secret wedding", nil))
	helpers.MustPutEntry(t, stranger.ApiClient, otherSetId, uuid.New(), helpers.AnEntry(inAnotherSet, 0))
	helpers.MustPutCollection(t, stranger.ApiClient, collectionId, helpers.WriteCollectionOf("Private book", nil))
	helpers.MustPutCollectionEntry(t, stranger.ApiClient, collectionId, uuid.New(), helpers.ACollectionEntry(inACollection))

	scores := mustDeleteSetWithItsScores(t, editor.ApiClient, setId)

	assert.Equal(t, []uuid.UUID{onlyHere}, scores.Deleted)
	assert.ElementsMatch(t, []uuid.UUID{inAnotherSet, inACollection}, scores.Kept)

	assert.Zero(t, harness.CountRows(t, "scores", onlyHere.String()), "the score only in the set should be gone")
	assert.Equal(t, inAnotherSet, mustGetScore(t, editor.ApiClient, inAnotherSet).ID,
		"a score in another set should stay")
	assert.Equal(t, inACollection, mustGetScore(t, editor.ApiClient, inACollection).ID,
		"a score in a collection should stay")
	assert.Equal(t, []uuid.UUID{inAnotherSet}, helpers.ScoreIdsOf(helpers.MustGetSet(t, stranger.ApiClient, otherSetId)),
		"nothing should have been taken out of the other set")
	assert.Len(t, helpers.MustGetCollection(t, stranger.ApiClient, collectionId).Entries, 1,
		"nothing should have been taken out of the collection")
}

// Deleting scores is the editor's, whichever way they go. A viewer asking for
// it is refused, and not even their set is deleted.
func TestDeletingASetWithItsScoresRequiresTheEditorRole(t *testing.T) {
	t.Parallel()

	owner := aPlayer(t)
	scoreId := aScore(t)

	setId := uuid.New()
	helpers.MustPutSet(t, owner.ApiClient, setId, helpers.WriteSetOf("Friday", nil))
	helpers.MustPutEntry(t, owner.ApiClient, setId, uuid.New(), helpers.AnEntry(scoreId, 0))

	res, err := owner.DeleteSet(t.Context(), api.DeleteSetParams{
		SetId:      setId,
		WithScores: api.NewOptBool(true),
	})
	require.NoError(t, err)
	forbidden, ok := res.(*api.DeleteSetForbidden)
	require.Truef(t, ok, "a viewer should not be able to delete scores with a set, got %#v", res)
	assert.Equal(t, api.ProblemDetailsErrorCodeMissingRole, forbidden.ErrorCode)

	assert.Equal(t, []uuid.UUID{scoreId}, helpers.ScoreIdsOf(helpers.MustGetSet(t, owner.ApiClient, setId)),
		"a refused delete should leave the set as it was")
	assert.Equal(t, scoreId, mustGetScore(t, owner.ApiClient, scoreId).ID,
		"a refused delete should leave the score where it was")
}

// Only the owner deletes a set, and with it its scores: an editor who plays in
// somebody else's gig cannot empty the library of it.
func TestDeletingSomebodyElsesSetWithItsScoresIsNotFound(t *testing.T) {
	t.Parallel()

	owner, editor := aPlayer(t), anEditor(t)
	scoreId := aScore(t)

	setId := uuid.New()
	helpers.MustPutSet(t, owner.ApiClient, setId, helpers.WriteSetOf("Friday", []string{editor.Email}))
	helpers.MustPutEntry(t, owner.ApiClient, setId, uuid.New(), helpers.AnEntry(scoreId, 0))

	res, err := editor.DeleteSet(t.Context(), api.DeleteSetParams{
		SetId:      setId,
		WithScores: api.NewOptBool(true),
	})
	require.NoError(t, err)
	assert.IsTypef(t, &api.DeleteSetNotFound{}, res, "somebody else's set should not be deleted, got %#v", res)
	assert.Equal(t, scoreId, mustGetScore(t, editor.ApiClient, scoreId).ID, "the score should still be there")
}

// A score in a gig that is deleted with its scores, put into a collection at
// that very moment, ends up in the collection and kept.
//
// Set up as TestAScoreBeingPutIntoASetWhileItIsDeletedIsNotDeleted is, for the
// same reasons.
func TestAScoreBeingPutIntoACollectionWhileItsSetIsDeletedWithItIsKept(t *testing.T) {
	t.Parallel()
	ctx := t.Context()

	const applicationName = "score-test-delete-set-while-entry-written"
	h := helpers.NewHarness(harness.DatabaseUrl + "&application_name=" + applicationName)
	idp := helpers.Ensure(t, h.IdentityProvider, "idp")
	editor := helpers.Ensure(t, h.ApiClient, "ApiClient")
	editor.Security.Token = idp.IssueToken(t, auth.RoleScoreViewer, auth.RoleScoreEditor)

	scoreId := uuid.New()
	helpers.MustPutScore(t, editor, scoreId, helpers.MusicXmlWithWorkAndMovement)
	setId := uuid.New()
	helpers.MustPutSet(t, editor, setId, helpers.WriteSetOf("A wedding", nil))
	helpers.MustPutEntry(t, editor, setId, uuid.New(), helpers.AnEntry(scoreId, 0))

	owner := aPlayer(t)
	collectionId := uuid.New()
	helpers.MustPutCollection(t, owner.ApiClient, collectionId, helpers.WriteCollectionOf("A book", nil))

	writer, err := pgx.Connect(ctx, harness.DatabaseUrl)
	require.NoError(t, err)
	defer func() { _ = writer.Close(context.Background()) }()

	writing, err := writer.Begin(ctx)
	require.NoError(t, err)
	defer func() { _ = writing.Rollback(context.Background()) }()
	_, err = writing.Exec(ctx, `
		INSERT INTO collection_entries (id, collection_id, score_id, description, transposition)
		VALUES ($1, $2, $3, '', 0)`,
		uuid.New(), collectionId, scoreId)
	require.NoError(t, err)

	type answer struct {
		res api.DeleteSetRes
		err error
	}
	answered := make(chan answer, 1)
	go func() {
		res, err := editor.DeleteSet(context.Background(), api.DeleteSetParams{
			SetId:      setId,
			WithScores: api.NewOptBool(true),
		})
		answered <- answer{res, err}
	}()

	require.Eventually(t, func() bool {
		var waiting int
		err := writer.QueryRow(ctx, `
			SELECT count(*) FROM pg_stat_activity
			WHERE application_name = $1 AND wait_event_type = 'Lock'`,
			applicationName).Scan(&waiting)
		return err == nil && waiting > 0
	}, 10*time.Second, 25*time.Millisecond, "the delete never got as far as waiting for the entry")

	require.NoError(t, writing.Commit(ctx))

	got := <-answered
	require.NoError(t, got.err)
	scores, ok := got.res.(*api.DeletedScores)
	require.Truef(t, ok, "the set should have been deleted, got %#v", got.res)
	assert.Empty(t, scores.Deleted)
	assert.Equal(t, []uuid.UUID{scoreId}, scores.Kept)

	assert.Equal(t, scoreId, mustGetScore(t, editor, scoreId).ID, "the score should still be there")
}

// ---------------------------------------------------------------------------
// COLLECTIONS
// ---------------------------------------------------------------------------

func TestDeletingACollectionRemovesWhatWasInIt(t *testing.T) {
	t.Parallel()

	owner, reader := aPlayer(t), aPlayer(t)
	scoreId := aScore(t)

	collectionId := uuid.New()
	helpers.MustPutCollection(t, owner.ApiClient, collectionId,
		helpers.WriteCollectionOf("Standards", []string{reader.Email}))
	helpers.MustPutCollectionEntry(t, owner.ApiClient, collectionId, uuid.New(),
		helpers.ACollectionEntry(scoreId))

	mustDeleteCollection(t, owner.ApiClient, collectionId)

	res, err := owner.GetCollection(t.Context(), api.GetCollectionParams{CollectionId: collectionId})
	require.NoError(t, err)
	assert.IsTypef(t, &api.GetCollectionNotFound{}, res,
		"a deleted collection should not be readable, got %#v", res)

	listed := helpers.MustListCollections(t, reader.ApiClient, api.ListCollectionsParams{
		ChangesSince: aWhileAgo(),
		ChangesUntil: soon(),
	})
	_, toldItIsGone := helpers.FindDeletedCollection(listed, collectionId)
	assert.True(t, toldItIsGone, "whoever a deleted collection was shared with should be told it is gone")

	helpers.MustPutCollection(t, owner.ApiClient, collectionId,
		helpers.WriteCollectionOf("Standards again", nil))

	revived := helpers.MustGetCollection(t, owner.ApiClient, collectionId)
	assert.Empty(t, revived.Entries, "what was in a deleted collection should be gone")
	assert.Empty(t, revived.SharedWith, "who a deleted collection was shared with should be gone")
}

// Without With-Scores, the scores in a deleted collection stay where they are:
// the collection is the owner's, the scores everybody's.
func TestDeletingACollectionLeavesItsScores(t *testing.T) {
	t.Parallel()

	owner := aPlayer(t)
	scoreId := aScore(t)

	collectionId := uuid.New()
	helpers.MustPutCollection(t, owner.ApiClient, collectionId, helpers.WriteCollectionOf("Standards", nil))
	helpers.MustPutCollectionEntry(t, owner.ApiClient, collectionId, uuid.New(), helpers.ACollectionEntry(scoreId))

	mustDeleteCollection(t, owner.ApiClient, collectionId)

	assert.Equal(t, scoreId, mustGetScore(t, owner.ApiClient, scoreId).ID,
		"a score should stay when only its collection is deleted")
}

// mustDeleteCollectionWithItsScores deletes a collection along with its scores,
// and answers what the server says became of them.
func mustDeleteCollectionWithItsScores(t *testing.T, client *helpers.ApiClient, collectionId uuid.UUID) *api.DeletedScores {
	t.Helper()

	res, err := client.DeleteCollection(t.Context(), api.DeleteCollectionParams{
		CollectionId: collectionId,
		WithScores:   api.NewOptBool(true),
	})
	require.NoErrorf(t, err, "failed to delete collection %s with its scores", collectionId)
	scores, ok := res.(*api.DeletedScores)
	require.Truef(t, ok, "failed to delete collection %s with its scores: %#v", collectionId, res)
	return scores
}

// A book uploaded for itself goes the same way: the collection and every score
// in it, in one request, each score told to every device as gone.
func TestDeletingACollectionWithItsScoresDeletesThem(t *testing.T) {
	t.Parallel()

	editor, reader := anEditor(t), aPlayer(t)
	first, second := uuid.New(), uuid.New()
	helpers.MustPutScore(t, editor.ApiClient, first, helpers.MusicXmlWithWorkAndMovement)
	helpers.MustPutScore(t, editor.ApiClient, second, helpers.MusicXmlWithTwoComposers)

	collectionId := uuid.New()
	helpers.MustPutCollection(t, editor.ApiClient, collectionId,
		helpers.WriteCollectionOf("A book", []string{reader.Email}))
	helpers.MustPutCollectionEntry(t, editor.ApiClient, collectionId, uuid.New(), helpers.ACollectionEntry(first))
	helpers.MustPutCollectionEntry(t, editor.ApiClient, collectionId, uuid.New(), helpers.ACollectionEntry(second))

	scores := mustDeleteCollectionWithItsScores(t, editor.ApiClient, collectionId)

	assert.ElementsMatch(t, []uuid.UUID{first, second}, scores.Deleted)
	assert.Empty(t, scores.Kept)

	res, err := editor.GetCollection(t.Context(), api.GetCollectionParams{CollectionId: collectionId})
	require.NoError(t, err)
	assert.IsTypef(t, &api.GetCollectionNotFound{}, res, "the collection should be gone, got %#v", res)
	listed := helpers.MustListCollections(t, reader.ApiClient, api.ListCollectionsParams{
		ChangesSince: aWhileAgo(),
		ChangesUntil: soon(),
	})
	_, toldItIsGone := helpers.FindDeletedCollection(listed, collectionId)
	assert.True(t, toldItIsGone, "whoever the collection was shared with should be told it is gone")

	for _, scoreId := range []uuid.UUID{first, second} {
		assert.Zero(t, harness.CountRows(t, "score_files", scoreId.String()), "the document should be gone")
		assert.Zero(t, harness.CountRows(t, "scores", scoreId.String()), "the metadata should be gone")
	}
	assert.Subset(t, deletedIdsOf(mustListScoresWithDeleted(t, reader.ApiClient, aWhileAgo(), soon())),
		[]uuid.UUID{first, second}, "every viewer should be told the scores are gone")
}

// A score that is also in a set or another collection, whoever's, is kept, and
// the rest of the book still goes.
func TestDeletingACollectionWithItsScoresKeepsTheOnesThatAreElsewhere(t *testing.T) {
	t.Parallel()

	editor, stranger := anEditor(t), aPlayer(t)
	onlyHere, inASet, inAnotherCollection := uuid.New(), uuid.New(), uuid.New()
	for _, scoreId := range []uuid.UUID{onlyHere, inASet, inAnotherCollection} {
		helpers.MustPutScore(t, editor.ApiClient, scoreId, helpers.MusicXmlWithWorkAndMovement)
	}

	collectionId := uuid.New()
	helpers.MustPutCollection(t, editor.ApiClient, collectionId, helpers.WriteCollectionOf("A book", nil))
	for _, scoreId := range []uuid.UUID{onlyHere, inASet, inAnotherCollection} {
		helpers.MustPutCollectionEntry(t, editor.ApiClient, collectionId, uuid.New(), helpers.ACollectionEntry(scoreId))
	}

	setId, otherId := uuid.New(), uuid.New()
	helpers.MustPutSet(t, stranger.ApiClient, setId, helpers.WriteSetOf("A secret wedding", nil))
	helpers.MustPutEntry(t, stranger.ApiClient, setId, uuid.New(), helpers.AnEntry(inASet, 0))
	helpers.MustPutCollection(t, stranger.ApiClient, otherId, helpers.WriteCollectionOf("Private book", nil))
	helpers.MustPutCollectionEntry(t, stranger.ApiClient, otherId, uuid.New(), helpers.ACollectionEntry(inAnotherCollection))

	scores := mustDeleteCollectionWithItsScores(t, editor.ApiClient, collectionId)

	assert.Equal(t, []uuid.UUID{onlyHere}, scores.Deleted)
	assert.ElementsMatch(t, []uuid.UUID{inASet, inAnotherCollection}, scores.Kept)

	assert.Zero(t, harness.CountRows(t, "scores", onlyHere.String()), "the score only in the book should be gone")
	assert.Equal(t, inASet, mustGetScore(t, editor.ApiClient, inASet).ID, "a score in a set should stay")
	assert.Equal(t, inAnotherCollection, mustGetScore(t, editor.ApiClient, inAnotherCollection).ID,
		"a score in another collection should stay")
	assert.Equal(t, []uuid.UUID{inASet}, helpers.ScoreIdsOf(helpers.MustGetSet(t, stranger.ApiClient, setId)),
		"nothing should have been taken out of the set")
	assert.Len(t, helpers.MustGetCollection(t, stranger.ApiClient, otherId).Entries, 1,
		"nothing should have been taken out of the other collection")
}

// Deleting scores is the editor's, whichever way they go. A viewer asking for
// it is refused, and not even their collection is deleted.
func TestDeletingACollectionWithItsScoresRequiresTheEditorRole(t *testing.T) {
	t.Parallel()

	owner := aPlayer(t)
	scoreId := aScore(t)

	collectionId := uuid.New()
	helpers.MustPutCollection(t, owner.ApiClient, collectionId, helpers.WriteCollectionOf("Standards", nil))
	helpers.MustPutCollectionEntry(t, owner.ApiClient, collectionId, uuid.New(), helpers.ACollectionEntry(scoreId))

	res, err := owner.DeleteCollection(t.Context(), api.DeleteCollectionParams{
		CollectionId: collectionId,
		WithScores:   api.NewOptBool(true),
	})
	require.NoError(t, err)
	forbidden, ok := res.(*api.DeleteCollectionForbidden)
	require.Truef(t, ok, "a viewer should not be able to delete scores with a collection, got %#v", res)
	assert.Equal(t, api.ProblemDetailsErrorCodeMissingRole, forbidden.ErrorCode)

	assert.Len(t, helpers.MustGetCollection(t, owner.ApiClient, collectionId).Entries, 1,
		"a refused delete should leave the collection as it was")
	assert.Equal(t, scoreId, mustGetScore(t, owner.ApiClient, scoreId).ID,
		"a refused delete should leave the score where it was")
}

// Only the owner deletes a collection, and with it its scores: an editor who
// can read somebody else's book cannot empty the library of it.
func TestDeletingSomebodyElsesCollectionWithItsScoresIsNotFound(t *testing.T) {
	t.Parallel()

	owner, editor := aPlayer(t), anEditor(t)
	scoreId := aScore(t)

	collectionId := uuid.New()
	helpers.MustPutCollection(t, owner.ApiClient, collectionId,
		helpers.WriteCollectionOf("Standards", []string{editor.Email}))
	helpers.MustPutCollectionEntry(t, owner.ApiClient, collectionId, uuid.New(), helpers.ACollectionEntry(scoreId))

	res, err := editor.DeleteCollection(t.Context(), api.DeleteCollectionParams{
		CollectionId: collectionId,
		WithScores:   api.NewOptBool(true),
	})
	require.NoError(t, err)
	assert.IsTypef(t, &api.DeleteCollectionNotFound{}, res,
		"somebody else's collection should not be deleted, got %#v", res)
	assert.Equal(t, scoreId, mustGetScore(t, editor.ApiClient, scoreId).ID,
		"the score should still be there")
}

// ---------------------------------------------------------------------------
// SCORES
// ---------------------------------------------------------------------------

// anEditor is a user who may upload, replace and delete scores, as well as
// look at them and build sets and collections of their own.
func anEditor(t *testing.T) player {
	t.Helper()

	h := harness.NewScope()
	idp := helpers.Ensure(t, h.IdentityProvider, "idp")
	client := helpers.Ensure(t, h.ApiClient, "ApiClient")

	user := helpers.User{Email: uuid.NewString() + "@test.localhost"}
	client.Security.Token = idp.IssueTokenFor(t, user, auth.RoleScoreViewer, auth.RoleScoreEditor)

	return player{ApiClient: client, Email: user.Email}
}

func mustDeleteScore(t *testing.T, client *helpers.ApiClient, scoreId uuid.UUID) {
	t.Helper()

	res, err := client.DeleteScore(t.Context(), api.DeleteScoreParams{ScoreId: scoreId})
	require.NoErrorf(t, err, "failed to delete score %s", scoreId)
	require.IsTypef(t, &api.DeleteScoreNoContent{}, res,
		"failed to delete score %s: %#v", scoreId, res)
}

// mustBeRefusedAsInUse deletes a score the test expects to be refused for
// being in a set or a collection, and answers the refusal.
func mustBeRefusedAsInUse(t *testing.T, client *helpers.ApiClient, scoreId uuid.UUID) *api.DeleteScoreConflict {
	t.Helper()

	res, err := client.DeleteScore(t.Context(), api.DeleteScoreParams{ScoreId: scoreId})
	require.NoErrorf(t, err, "failed to ask for score %s to be deleted", scoreId)
	refused, ok := res.(*api.DeleteScoreConflict)
	require.Truef(t, ok, "a score in use should not be deleted, got %#v", res)
	require.Equal(t, api.ProblemDetailsErrorCodeScoreInUse, refused.ErrorCode)
	return refused
}

func titlesOf(resources []api.TitledResource) []string {
	titles := make([]string, 0, len(resources))
	for _, resource := range resources {
		titles = append(titles, resource.Title)
	}
	return titles
}

// Deleting a score takes its document and its metadata, and the id is kept so
// that every device that has it is told, at its next sync, that it is gone.
func TestDeletingAScoreRemovesItAndListsItAsGone(t *testing.T) {
	t.Parallel()

	editor, viewer := anEditor(t), aPlayer(t)
	scoreId := uuid.New()
	helpers.MustPutScore(t, editor.ApiClient, scoreId, helpers.MusicXmlWithWorkAndMovement)

	mustDeleteScore(t, editor.ApiClient, scoreId)

	res, err := viewer.GetScore(t.Context(), api.GetScoreParams{ScoreId: scoreId})
	require.NoError(t, err)
	assert.IsTypef(t, &api.GetScoreNotFound{}, res, "a deleted score should not be readable, got %#v", res)

	res, err = viewer.GetScore(t.Context(), api.GetScoreParams{
		ScoreId: scoreId,
		Accept:  api.NewOptString(helpers.MusicXmlContentType),
	})
	require.NoError(t, err)
	assert.IsTypef(t, &api.GetScoreNotFound{}, res, "the document of a deleted score should be gone, got %#v", res)

	assert.Zero(t, harness.CountRows(t, "score_files", scoreId.String()), "the document should be gone")
	assert.Zero(t, harness.CountRows(t, "scores", scoreId.String()), "the metadata should be gone")

	listed := mustListScoresWithDeleted(t, viewer.ApiClient, aWhileAgo(), soon())
	assert.Contains(t, deletedIdsOf(listed), scoreId,
		"every viewer should be told a deleted score is gone")
	assert.NotContains(t, idsOf(listed), scoreId,
		"a deleted score should not be listed as there")

	before := mustListScoresWithDeleted(t, viewer.ApiClient,
		time.Now().Add(-48*time.Hour), time.Now().Add(-24*time.Hour))
	assert.NotContains(t, deletedIdsOf(before), scoreId,
		"a score deleted today is not in a window that ended yesterday")
}

// A client built before scores could be deleted reads every item of the
// listing as a score, and fails on the first one that is not. Unless it asks
// for them, the deleted ones are not listed, and the listing is written the
// way it was before: every item a whole score, and nothing else.
func TestADeletedScoreIsOnlyListedToAClientThatAsks(t *testing.T) {
	t.Parallel()

	h := harness.NewScope()
	idp := helpers.Ensure(t, h.IdentityProvider, "idp")
	raw := helpers.Ensure(t, h.RawClient, "RawClient")
	editor := anEditor(t)

	deletedId, keptId := uuid.New(), uuid.New()
	helpers.MustPutScore(t, editor.ApiClient, deletedId, helpers.MusicXmlWithWorkAndMovement)
	helpers.MustPutScore(t, editor.ApiClient, keptId, helpers.MusicXmlWithWorkAndMovement)
	mustDeleteScore(t, editor.ApiClient, deletedId)

	window := "Changes-Since=" + url.QueryEscape(aWhileAgo().Format(time.RFC3339)) +
		"&Changes-Until=" + url.QueryEscape(soon().Format(time.RFC3339))
	token := idp.IssueToken(t, auth.RoleScoreViewer)

	for name, query := range map[string]string{
		"without asking":  window,
		"asking for none": window + "&Include-Deleted=false",
	} {
		t.Run(name, func(t *testing.T) {
			res := raw.Do(t, helpers.Request{Method: http.MethodGet, Path: "/scores?" + query, Token: token})
			require.Equal(t, http.StatusOK, res.StatusCode, res.Text())

			var items []map[string]json.RawMessage
			require.NoError(t, json.Unmarshal(res.Body, &items))

			listed := make([]string, 0, len(items))
			for _, item := range items {
				keys := make([]string, 0, len(item))
				for key := range item {
					keys = append(keys, key)
				}
				assert.ElementsMatchf(t, []string{
					"id", "work", "movement", "creators", "languages", "instruments", "last_changed_at", "tags", "copyright",
				}, keys, "every item should be written as a whole score and nothing else: %v", item)

				raw, err := json.Marshal(item)
				require.NoError(t, err)
				var score api.Score
				require.NoErrorf(t, score.UnmarshalJSON(raw), "every item should read as a score: %s", raw)
				listed = append(listed, score.ID.String())
			}
			assert.Contains(t, listed, keptId.String())
			assert.NotContains(t, listed, deletedId.String(),
				"a deleted score should only be listed to a client that asks for it")
		})
	}

	asked := mustListScoresWithDeleted(t, editor.ApiClient, aWhileAgo(), soon())
	assert.Contains(t, deletedIdsOf(asked), deletedId, "a client that asks should be told the score is gone")
	assert.Contains(t, idsOf(asked), keptId)
}

func TestDeletingAScoreThatIsNotThereIsNotFound(t *testing.T) {
	t.Parallel()

	editor := anEditor(t)

	res, err := editor.DeleteScore(t.Context(), api.DeleteScoreParams{ScoreId: uuid.New()})
	require.NoError(t, err)
	notFound, ok := res.(*api.DeleteScoreNotFound)
	require.Truef(t, ok, "got %#v", res)
	assert.Equal(t, api.ProblemDetailsErrorCodeScoreNotFound, notFound.ErrorCode)

	scoreId := uuid.New()
	helpers.MustPutScore(t, editor.ApiClient, scoreId, helpers.MusicXmlWithWorkAndMovement)
	mustDeleteScore(t, editor.ApiClient, scoreId)

	res, err = editor.DeleteScore(t.Context(), api.DeleteScoreParams{ScoreId: scoreId})
	require.NoError(t, err)
	assert.IsTypef(t, &api.DeleteScoreNotFound{}, res, "a score deleted already is not there, got %#v", res)
}

// Deleting a score is the editor's, like uploading one: it is the library
// everybody reads from.
func TestDeletingAScoreRequiresTheEditorRole(t *testing.T) {
	t.Parallel()

	editor, viewer := anEditor(t), aPlayer(t)
	scoreId := uuid.New()
	helpers.MustPutScore(t, editor.ApiClient, scoreId, helpers.MusicXmlWithWorkAndMovement)

	res, err := viewer.DeleteScore(t.Context(), api.DeleteScoreParams{ScoreId: scoreId})
	require.NoError(t, err)
	forbidden, ok := res.(*api.DeleteScoreForbidden)
	require.Truef(t, ok, "a viewer should not be able to delete a score, got %#v", res)
	assert.Equal(t, api.ProblemDetailsErrorCodeMissingRole, forbidden.ErrorCode)

	assert.Equal(t, scoreId, mustGetScore(t, viewer.ApiClient, scoreId).ID,
		"a refused delete should leave the score where it was")
}

// Uploading a document under the id of a deleted score makes it a score again,
// and the listing stops saying it is gone: a device must not be told both.
func TestUploadingADeletedScoreAgainBringsItBack(t *testing.T) {
	t.Parallel()

	editor := anEditor(t)
	scoreId := uuid.New()
	helpers.MustPutScore(t, editor.ApiClient, scoreId, helpers.MusicXmlWithWorkAndMovement)
	mustDeleteScore(t, editor.ApiClient, scoreId)

	helpers.MustPutScore(t, editor.ApiClient, scoreId, helpers.MusicXmlWithTwoComposers)

	assert.Equal(t, []string{"First Composer", "Second Composer"},
		mustGetScore(t, editor.ApiClient, scoreId).Creators.Composers,
		"the score should read as the document uploaded again")
	assert.Zero(t, harness.CountRows(t, "deleted_scores", scoreId.String()),
		"a score that is back should no longer be remembered as deleted")

	listed := mustListScoresWithDeleted(t, editor.ApiClient, aWhileAgo(), soon())
	assert.Contains(t, idsOf(listed), scoreId, "a score that is back should be listed as changed")
	assert.NotContains(t, deletedIdsOf(listed), scoreId, "a score that is back should no longer be listed as gone")
}

// A score that is played in a set is not deleted, and the editor is told which
// set — by name only when it is a set they can read.
func TestAScoreInASetIsNotDeleted(t *testing.T) {
	t.Parallel()

	editor, bandLeader, stranger := anEditor(t), aPlayer(t), aPlayer(t)
	scoreId := uuid.New()
	helpers.MustPutScore(t, editor.ApiClient, scoreId, helpers.MusicXmlWithWorkAndMovement)

	own, shared, strangers := uuid.New(), uuid.New(), uuid.New()
	helpers.MustPutSet(t, editor.ApiClient, own, helpers.WriteSetOf("My Friday", nil))
	helpers.MustPutEntry(t, editor.ApiClient, own, uuid.New(), helpers.AnEntry(scoreId, 0))
	helpers.MustPutSet(t, bandLeader.ApiClient, shared,
		helpers.WriteSetOf("The band's Saturday", []string{editor.Email}))
	helpers.MustPutEntry(t, bandLeader.ApiClient, shared, uuid.New(), helpers.AnEntry(scoreId, 0))
	helpers.MustPutSet(t, stranger.ApiClient, strangers, helpers.WriteSetOf("A secret wedding", nil))
	helpers.MustPutEntry(t, stranger.ApiClient, strangers, uuid.New(), helpers.AnEntry(scoreId, 0))

	refused := mustBeRefusedAsInUse(t, editor.ApiClient, scoreId)

	assert.ElementsMatch(t, []string{"My Friday", "The band's Saturday"}, titlesOf(refused.UsedInSets),
		"the sets the editor can read should be named")
	assert.Equal(t, api.NewOptInt(1), refused.UsedInOtherSets,
		"the set of somebody the editor cannot read should be counted")
	assert.Empty(t, refused.UsedInCollections)
	assert.Equal(t, api.NewOptInt(0), refused.UsedInOtherCollections)

	raw, err := json.Marshal(refused)
	require.NoError(t, err)
	assert.NotContains(t, string(raw), "A secret wedding",
		"what a set the editor cannot read is called is none of their business")
	assert.NotContains(t, string(raw), strangers.String(),
		"which set the editor cannot read it is, is none of their business")

	assert.Equal(t, scoreId, mustGetScore(t, editor.ApiClient, scoreId).ID,
		"a score in use should still be there")
	assert.Equal(t, []uuid.UUID{scoreId}, helpers.ScoreIdsOf(helpers.MustGetSet(t, stranger.ApiClient, strangers)),
		"nothing should have been taken out of the set")
}

func TestAScoreInACollectionIsNotDeleted(t *testing.T) {
	t.Parallel()

	editor, stranger := anEditor(t), aPlayer(t)
	scoreId := uuid.New()
	helpers.MustPutScore(t, editor.ApiClient, scoreId, helpers.MusicXmlWithWorkAndMovement)

	own, strangers := uuid.New(), uuid.New()
	helpers.MustPutCollection(t, editor.ApiClient, own, helpers.WriteCollectionOf("Standards", nil))
	helpers.MustPutCollectionEntry(t, editor.ApiClient, own, uuid.New(), helpers.ACollectionEntry(scoreId))
	helpers.MustPutCollection(t, stranger.ApiClient, strangers, helpers.WriteCollectionOf("Private book", nil))
	helpers.MustPutCollectionEntry(t, stranger.ApiClient, strangers, uuid.New(), helpers.ACollectionEntry(scoreId))

	refused := mustBeRefusedAsInUse(t, editor.ApiClient, scoreId)

	require.Len(t, refused.UsedInCollections, 1)
	assert.Equal(t, own, refused.UsedInCollections[0].ID)
	assert.Equal(t, "Standards", refused.UsedInCollections[0].Title)
	assert.Equal(t, api.NewOptInt(1), refused.UsedInOtherCollections)
	assert.Empty(t, refused.UsedInSets)
	assert.Equal(t, api.NewOptInt(0), refused.UsedInOtherSets)

	raw, err := json.Marshal(refused)
	require.NoError(t, err)
	assert.NotContains(t, string(raw), "Private book")

	assert.Equal(t, scoreId, mustGetScore(t, editor.ApiClient, scoreId).ID,
		"a score in use should still be there")
	assert.Len(t, helpers.MustGetCollection(t, stranger.ApiClient, strangers).Entries, 1,
		"nothing should have been taken out of the collection")
}

// Once it is out of every set and collection, the score can go.
func TestAScoreTakenOutOfItsSetCanBeDeleted(t *testing.T) {
	t.Parallel()

	editor := anEditor(t)
	scoreId := uuid.New()
	helpers.MustPutScore(t, editor.ApiClient, scoreId, helpers.MusicXmlWithWorkAndMovement)

	setId, entryId := uuid.New(), uuid.New()
	helpers.MustPutSet(t, editor.ApiClient, setId, helpers.WriteSetOf("Friday", nil))
	helpers.MustPutEntry(t, editor.ApiClient, setId, entryId, helpers.AnEntry(scoreId, 0))
	mustBeRefusedAsInUse(t, editor.ApiClient, scoreId)

	helpers.MustDeleteEntry(t, editor.ApiClient, setId, entryId)
	mustDeleteScore(t, editor.ApiClient, scoreId)
}

// A score that is being put into a set at the moment it is deleted ends up in
// the set and not deleted, or deleted and not in the set: never deleted out
// from under an entry that names it.
//
// The entry is written straight into the database, in a transaction that is
// held open, so that the delete is certain to arrive while the entry is not
// committed yet: through the API it would have been committed before the
// delete was sent. The delete then has to wait for it, and once it commits,
// find it.
func TestAScoreBeingPutIntoASetWhileItIsDeletedIsNotDeleted(t *testing.T) {
	t.Parallel()
	ctx := t.Context()

	// A server and pool of its own, under a name of its own, so that the delete
	// below is the only query that can be found waiting under that name.
	const applicationName = "score-test-delete-while-entry-written"
	h := helpers.NewHarness(harness.DatabaseUrl + "&application_name=" + applicationName)
	idp := helpers.Ensure(t, h.IdentityProvider, "idp")
	editor := helpers.Ensure(t, h.ApiClient, "ApiClient")
	editor.Security.Token = idp.IssueToken(t, auth.RoleScoreViewer, auth.RoleScoreEditor)

	scoreId := uuid.New()
	helpers.MustPutScore(t, editor, scoreId, helpers.MusicXmlWithWorkAndMovement)

	owner := aPlayer(t)
	setId := uuid.New()
	helpers.MustPutSet(t, owner.ApiClient, setId, helpers.WriteSetOf("Friday", nil))

	writer, err := pgx.Connect(ctx, harness.DatabaseUrl)
	require.NoError(t, err)
	defer func() { _ = writer.Close(context.Background()) }()

	writing, err := writer.Begin(ctx)
	require.NoError(t, err)
	defer func() { _ = writing.Rollback(context.Background()) }()
	_, err = writing.Exec(ctx, `
		INSERT INTO set_entries (id, set_id, position, score_id, description, transposition)
		VALUES ($1, $2, 0, $3, '', 0)`,
		uuid.New(), setId, scoreId)
	require.NoError(t, err)

	type answer struct {
		res api.DeleteScoreRes
		err error
	}
	answered := make(chan answer, 1)
	go func() {
		res, err := editor.DeleteScore(context.Background(), api.DeleteScoreParams{ScoreId: scoreId})
		answered <- answer{res, err}
	}()

	require.Eventually(t, func() bool {
		var waiting int
		err := writer.QueryRow(ctx, `
			SELECT count(*) FROM pg_stat_activity
			WHERE application_name = $1 AND wait_event_type = 'Lock'`,
			applicationName).Scan(&waiting)
		return err == nil && waiting > 0
	}, 10*time.Second, 25*time.Millisecond, "the delete never got as far as waiting for the entry")

	require.NoError(t, writing.Commit(ctx))

	got := <-answered
	require.NoError(t, got.err)
	refused, ok := got.res.(*api.DeleteScoreConflict)
	require.Truef(t, ok, "a score put into a set while it was being deleted should not be deleted, got %#v", got.res)
	assert.Equal(t, api.NewOptInt(1), refused.UsedInOtherSets)

	assert.Equal(t, scoreId, mustGetScore(t, editor, scoreId).ID, "the score should still be there")
}

// A score in a book that is deleted with its scores, put into a set at that
// very moment, ends up in the set and kept, the way it does when it is deleted
// on its own: never deleted out from under an entry that names it.
//
// Set up as TestAScoreBeingPutIntoASetWhileItIsDeletedIsNotDeleted is, for the
// same reasons.
func TestAScoreBeingPutIntoASetWhileItsCollectionIsDeletedWithItIsKept(t *testing.T) {
	t.Parallel()
	ctx := t.Context()

	const applicationName = "score-test-delete-book-while-entry-written"
	h := helpers.NewHarness(harness.DatabaseUrl + "&application_name=" + applicationName)
	idp := helpers.Ensure(t, h.IdentityProvider, "idp")
	editor := helpers.Ensure(t, h.ApiClient, "ApiClient")
	editor.Security.Token = idp.IssueToken(t, auth.RoleScoreViewer, auth.RoleScoreEditor)

	scoreId := uuid.New()
	helpers.MustPutScore(t, editor, scoreId, helpers.MusicXmlWithWorkAndMovement)
	collectionId := uuid.New()
	helpers.MustPutCollection(t, editor, collectionId, helpers.WriteCollectionOf("A book", nil))
	helpers.MustPutCollectionEntry(t, editor, collectionId, uuid.New(), helpers.ACollectionEntry(scoreId))

	owner := aPlayer(t)
	setId := uuid.New()
	helpers.MustPutSet(t, owner.ApiClient, setId, helpers.WriteSetOf("Friday", nil))

	writer, err := pgx.Connect(ctx, harness.DatabaseUrl)
	require.NoError(t, err)
	defer func() { _ = writer.Close(context.Background()) }()

	writing, err := writer.Begin(ctx)
	require.NoError(t, err)
	defer func() { _ = writing.Rollback(context.Background()) }()
	_, err = writing.Exec(ctx, `
		INSERT INTO set_entries (id, set_id, position, score_id, description, transposition)
		VALUES ($1, $2, 0, $3, '', 0)`,
		uuid.New(), setId, scoreId)
	require.NoError(t, err)

	type answer struct {
		res api.DeleteCollectionRes
		err error
	}
	answered := make(chan answer, 1)
	go func() {
		res, err := editor.DeleteCollection(context.Background(), api.DeleteCollectionParams{
			CollectionId: collectionId,
			WithScores:   api.NewOptBool(true),
		})
		answered <- answer{res, err}
	}()

	require.Eventually(t, func() bool {
		var waiting int
		err := writer.QueryRow(ctx, `
			SELECT count(*) FROM pg_stat_activity
			WHERE application_name = $1 AND wait_event_type = 'Lock'`,
			applicationName).Scan(&waiting)
		return err == nil && waiting > 0
	}, 10*time.Second, 25*time.Millisecond, "the delete never got as far as waiting for the entry")

	require.NoError(t, writing.Commit(ctx))

	got := <-answered
	require.NoError(t, got.err)
	scores, ok := got.res.(*api.DeletedScores)
	require.Truef(t, ok, "the collection should have been deleted, got %#v", got.res)
	assert.Empty(t, scores.Deleted)
	assert.Equal(t, []uuid.UUID{scoreId}, scores.Kept)

	assert.Equal(t, scoreId, mustGetScore(t, editor, scoreId).ID, "the score should still be there")
}

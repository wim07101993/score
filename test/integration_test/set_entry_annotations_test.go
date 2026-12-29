//go:build integration

package integration_test

import (
	"net/http"
	"testing"
	"time"

	"score/internal/api"
	"score/test/integration_test/helpers"

	"github.com/google/uuid"
	"github.com/stretchr/testify/assert"
	"github.com/stretchr/testify/require"
)

func TestWhatAPlayerDrawsOnAnEntryIsTheirOwn(t *testing.T) {
	t.Parallel()

	owner, bandMember := aPlayer(t), aPlayer(t)
	setId := uuid.New()
	helpers.MustPutSet(t, owner.ApiClient, setId,
		helpers.WriteSetOf("Pencilled", []string{bandMember.Email}))
	entryId := helpers.MustFillSet(t, owner.ApiClient, setId, aScore(t))[0].ID

	untouched := helpers.MustGetSet(t, bandMember.ApiClient, setId)
	assert.Empty(t, untouched.Entries[0].Annotations.Strokes)

	inRed := helpers.AStroke(0)
	inRed.Color = api.NewOptString("#d32f2f")
	drawn := []api.Stroke{helpers.AStroke(3), inRed}
	saved := helpers.MustPutEntryAnnotations(t, bandMember.ApiClient, setId, entryId, drawn...)
	assert.Equal(t, drawn, saved.Strokes)

	theirs := helpers.MustGetSet(t, bandMember.ApiClient, setId)
	assert.Equal(t, drawn, theirs.Entries[0].Annotations.Strokes,
		"the strokes should come back as they were drawn, and in that order")

	asTheOwnerSeesIt := helpers.MustGetSet(t, owner.ApiClient, setId)
	assert.Empty(t, asTheOwnerSeesIt.Entries[0].Annotations.Strokes,
		"the owner was handed what somebody else drew")
}

// The player's other devices have to hear of it, of erasing it too, and nobody
// else's do.
func TestDrawingChangesTheSetForThePlayerWhoDrewAndNobodyElse(t *testing.T) {
	t.Parallel()

	owner, bandMember := aPlayer(t), aPlayer(t)
	setId := uuid.New()
	helpers.MustPutSet(t, owner.ApiClient, setId,
		helpers.WriteSetOf("Windows", []string{bandMember.Email}))
	entryId := helpers.MustFillSet(t, owner.ApiClient, setId, aScore(t))[0].ID
	helpers.MustPutEntryAnnotations(t, bandMember.ApiClient, setId, entryId, helpers.AStroke(1))

	// A window starts on a whole second.
	between := time.Now().Add(time.Second).Truncate(time.Second)
	time.Sleep(time.Until(between) + 10*time.Millisecond)
	helpers.MustPutEntryAnnotations(t, bandMember.ApiClient, setId, entryId)

	window := api.ListSetsParams{ChangesSince: between, ChangesUntil: soon()}
	listed, isListed := helpers.FindSet(helpers.MustListSets(t, bandMember.ApiClient, window), setId)
	require.True(t, isListed, "erasing should reach the player's other devices")
	assert.Empty(t, listed.Entries[0].Annotations.Strokes)

	_, isListed = helpers.FindSet(helpers.MustListSets(t, owner.ApiClient, window), setId)
	assert.False(t, isListed, "somebody else's drawing was handed to the owner as a change")
}

func TestDrawingStaysWithTheEntryUntilItsScoreIsAnother(t *testing.T) {
	t.Parallel()

	owner := aPlayer(t)
	setId := uuid.New()
	helpers.MustPutSet(t, owner.ApiClient, setId, helpers.WriteSetOf("Changing", nil))
	entry := helpers.MustFillSet(t, owner.ApiClient, setId, aScore(t))[0]
	helpers.MustPutEntryAnnotations(t, owner.ApiClient, setId, entry.ID, helpers.AStroke(1))
	helpers.MustPutEntryView(t, owner.ApiClient, setId, entry.ID, helpers.AView(2))

	changed := helpers.TheSameEntry(*entry)
	changed.Description = "straight into the next"
	saved := helpers.MustPutEntry(t, owner.ApiClient, setId, entry.ID, changed)
	assert.Equal(t, []api.Stroke{helpers.AStroke(1)}, saved.Annotations.Strokes)

	changed.ScoreID = api.NewNilUUID(aScore(t))
	saved = helpers.MustPutEntry(t, owner.ApiClient, setId, entry.ID, changed)
	assert.Empty(t, saved.Annotations.Strokes,
		"what was drawn on one score was left on the notes of another")
}

func TestDrawingOnAnEntryThatCannotBeReadIsNotFound(t *testing.T) {
	t.Parallel()

	owner, stranger := aPlayer(t), aPlayer(t)
	setId, otherSetId := uuid.New(), uuid.New()
	helpers.MustPutSet(t, owner.ApiClient, setId, helpers.WriteSetOf("Private", nil))
	helpers.MustPutSet(t, owner.ApiClient, otherSetId, helpers.WriteSetOf("Other", nil))
	entryId := helpers.MustFillSet(t, owner.ApiClient, setId, aScore(t))[0].ID

	for name, attempt := range map[string]struct {
		client  *helpers.ApiClient
		setId   uuid.UUID
		entryId uuid.UUID
	}{
		"somebody else's set": {stranger.ApiClient, setId, entryId},
		"another set":         {owner.ApiClient, otherSetId, entryId},
		"no such entry":       {owner.ApiClient, setId, uuid.New()},
	} {
		res, err := attempt.client.PutSetEntryAnnotations(t.Context(),
			helpers.AnnotationsOf(helpers.AStroke(0)),
			api.PutSetEntryAnnotationsParams{SetId: attempt.setId, EntryId: attempt.entryId})
		require.NoError(t, err, name)
		assert.IsTypef(t, &api.PutSetEntryAnnotationsNotFound{}, res, "%s: got %#v", name, res)
	}
}

func TestAStrokeThatCannotBeDrawnIsRejected(t *testing.T) {
	t.Parallel()

	owner := aPlayer(t)
	raw := helpers.Ensure(t, harness.NewScope().RawClient, "RawClient")
	setId := uuid.New()
	helpers.MustPutSet(t, owner.ApiClient, setId, helpers.WriteSetOf("Strict", nil))
	entryId := helpers.MustFillSet(t, owner.ApiClient, setId, aScore(t))[0].ID

	for name, stroke := range map[string]string{
		"no points":           `{"part_id":"P1","staff":1,"measure":0,"position":"0/1","points":[]}`,
		"half a point":        `{"part_id":"P1","staff":1,"measure":0,"position":"0/1","points":[[1]]}`,
		"no such moment":      `{"part_id":"P1","staff":1,"measure":0,"position":"1/0","points":[[1,1]]}`,
		"no such color":       `{"part_id":"P1","staff":1,"measure":0,"position":"0/1","color":"red","points":[[1,1]]}`,
		"before the score":    `{"part_id":"P1","staff":1,"measure":-1,"position":"0/1","points":[[1,1]]}`,
		"a staff that is not": `{"part_id":"P1","staff":0,"measure":0,"position":"0/1","points":[[1,1]]}`,
	} {
		res := raw.Do(t, helpers.Request{
			Method:      http.MethodPut,
			Path:        "/sets/" + setId.String() + "/entries/" + entryId.String() + "/annotations",
			Token:       tokenOf(t, owner),
			ContentType: "application/json",
			Body:        `{"strokes":[` + stroke + `]}`,
		})
		assert.Equalf(t, http.StatusBadRequest, res.StatusCode, "%s: %s", name, res.Text())
	}
}

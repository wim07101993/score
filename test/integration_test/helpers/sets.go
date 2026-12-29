package helpers

import (
	"testing"

	"score/internal/api"

	"github.com/google/uuid"
	"github.com/stretchr/testify/require"
)

// MustPutSet writes a set the test expects to be accepted.
func MustPutSet(t *testing.T, client *ApiClient, setId uuid.UUID, write *api.WriteSet) *api.Set {
	t.Helper()

	res, err := client.PutSet(t.Context(), write, api.PutSetParams{SetId: setId})
	require.NoErrorf(t, err, "failed to write set %s", setId)

	saved, ok := res.(*api.Set)
	require.Truef(t, ok, "failed to write set %s: %#v", setId, res)
	return saved
}

// MustGetSet fetches a set the test expects to be readable.
func MustGetSet(t *testing.T, client *ApiClient, setId uuid.UUID) *api.Set {
	t.Helper()

	res, err := client.GetSet(t.Context(), api.GetSetParams{SetId: setId})
	require.NoErrorf(t, err, "failed to fetch set %s", setId)

	found, ok := res.(*api.Set)
	require.Truef(t, ok, "expected set %s, got %#v", setId, res)
	return found
}

// MustListSets lists the sets that changed within the given window.
func MustListSets(t *testing.T, client *ApiClient, params api.ListSetsParams) api.GetSetsResponse {
	t.Helper()

	res, err := client.ListSets(t.Context(), params)
	require.NoError(t, err, "failed to list sets")

	page, ok := res.(*api.GetSetsResponse)
	require.Truef(t, ok, "expected a page of sets, got %#v", res)
	return *page
}

// FindSet picks one set out of a listing. Every listing is of whatever the
// caller has, which in a suite that runs in parallel is more than the set the
// test is about, so a test says which one it means rather than counting.
func FindSet(sets api.GetSetsResponse, setId uuid.UUID) (api.Set, bool) {
	for _, item := range sets {
		if s, ok := item.GetSet(); ok && s.ID == setId {
			return s, true
		}
	}
	return api.Set{}, false
}

// FindDeletedSet picks one set out of a listing that lists it as deleted.
func FindDeletedSet(sets api.GetSetsResponse, setId uuid.UUID) (api.DeletedResource, bool) {
	for _, item := range sets {
		if d, ok := item.GetDeletedResource(); ok && d.ID == setId {
			return d, true
		}
	}
	return api.DeletedResource{}, false
}

// ScoreIdsOf is the scores of a set in playing order, which is what a test
// about ordering compares. A song that is played off paper has no score and
// comes back as the nil uuid, which no score has.
func ScoreIdsOf(set *api.Set) []uuid.UUID {
	ids := make([]uuid.UUID, 0, len(set.Entries))
	for _, entry := range set.Entries {
		ids = append(ids, entry.ScoreID.Value)
	}
	return ids
}

// AnEntry is a set entry with nothing remarkable about it: a score the band
// plays as written, which nobody has said anything about how they look at.
func AnEntry(scoreId uuid.UUID, position int) *api.WriteSetEntry {
	return &api.WriteSetEntry{
		ScoreID:  api.NewNilUUID(scoreId),
		Position: position,
	}
}

// APaperEntry is a song that is played from paper rather than from here: a
// place in the running order with nothing to open, called by whatever is
// written next to it.
func APaperEntry(description string, position int) *api.WriteSetEntry {
	return &api.WriteSetEntry{
		ScoreID:     api.NilUUID{Null: true},
		Description: description,
		Position:    position,
	}
}

// TheSameEntry is an entry written again as it came back, for a test that is
// changing one thing about it.
func TheSameEntry(entry api.SetEntry) *api.WriteSetEntry {
	return &api.WriteSetEntry{
		ScoreID:       entry.ScoreID,
		Description:   entry.Description,
		Transposition: entry.Transposition,
		Position:      entry.Position,
	}
}

// MustPutEntry writes one entry of a set, which is how a score gets into one:
// a set is created empty and filled afterwards, an entry at a time.
func MustPutEntry(
	t *testing.T,
	client *ApiClient,
	setId uuid.UUID,
	entryId uuid.UUID,
	write *api.WriteSetEntry,
) *api.SetEntry {
	t.Helper()

	res, err := client.PutSetEntry(t.Context(), write, api.PutSetEntryParams{
		SetId:   setId,
		EntryId: entryId,
	})
	require.NoErrorf(t, err, "failed to write entry %s", entryId)

	saved, ok := res.(*api.SetEntry)
	require.Truef(t, ok, "failed to write entry %s: %#v", entryId, res)
	return saved
}

// MustDeleteEntry takes one score out of a set.
func MustDeleteEntry(t *testing.T, client *ApiClient, setId uuid.UUID, entryId uuid.UUID) {
	t.Helper()

	res, err := client.DeleteSetEntry(t.Context(), api.DeleteSetEntryParams{
		SetId:   setId,
		EntryId: entryId,
	})
	require.NoErrorf(t, err, "failed to delete entry %s", entryId)
	require.IsTypef(t, &api.DeleteSetEntryNoContent{}, res,
		"failed to delete entry %s: %#v", entryId, res)
}

// MustFillSet puts the given scores into a set in the order they are given,
// which is what most tests want a set to be before they start.
func MustFillSet(
	t *testing.T,
	client *ApiClient,
	setId uuid.UUID,
	scoreIds ...uuid.UUID,
) []*api.SetEntry {
	t.Helper()

	entries := make([]*api.SetEntry, 0, len(scoreIds))
	for position, scoreId := range scoreIds {
		entries = append(entries,
			MustPutEntry(t, client, setId, uuid.New(), AnEntry(scoreId, position)))
	}
	return entries
}

// MustPutEntryView writes how the caller looks at one entry, which any player
// the set is shared with may do for themselves.
func MustPutEntryView(
	t *testing.T,
	client *ApiClient,
	setId uuid.UUID,
	entryId uuid.UUID,
	view *api.WriteEntryView,
) *api.EntryView {
	t.Helper()

	res, err := client.PutSetEntryView(t.Context(), view, api.PutSetEntryViewParams{
		SetId:   setId,
		EntryId: entryId,
	})
	require.NoErrorf(t, err, "failed to write the view of entry %s", entryId)

	saved, ok := res.(*api.EntryView)
	require.Truef(t, ok, "failed to write the view of entry %s: %#v", entryId, res)
	return saved
}

// AView is how a player says they look at an entry, with the lists filled in.
// It says nothing about how big they draw it, which is a client that has never
// heard of drawing it any bigger and is read as the size it is written at.
func AView(transposition int, hiddenParts ...string) *api.WriteEntryView {
	if hiddenParts == nil {
		hiddenParts = []string{}
	}
	return &api.WriteEntryView{
		Transposition: transposition,
		HiddenParts:   hiddenParts,
	}
}

// AViewAtZoom is the same, from a player who has said how big they draw it.
func AViewAtZoom(transposition int, zoom float64, hiddenParts ...string) *api.WriteEntryView {
	view := AView(transposition, hiddenParts...)
	view.Zoom = api.NewOptFloat64(zoom)
	return view
}

// WriteSetOf is a set as a client states it, with the lists filled in. They are
// required by the API, and a test that does not care about them should not have
// to say so.
//
// It says nothing about what is played: a set is created empty, and the scores
// go in one at a time afterwards. See MustFillSet.
func WriteSetOf(title string, sharedWith []string) *api.WriteSet {
	if sharedWith == nil {
		sharedWith = []string{}
	}
	return &api.WriteSet{
		Title:       title,
		Description: "",
		SharedWith:  sharedWith,
	}
}

// MustPutEntryAnnotations writes what the caller has drawn on one entry, which
// any player the set is shared with may do for themselves.
func MustPutEntryAnnotations(
	t *testing.T,
	client *ApiClient,
	setId uuid.UUID,
	entryId uuid.UUID,
	strokes ...api.Stroke,
) *api.SetEntryAnnotations {
	t.Helper()

	res, err := client.PutSetEntryAnnotations(t.Context(), AnnotationsOf(strokes...),
		api.PutSetEntryAnnotationsParams{SetId: setId, EntryId: entryId})
	require.NoErrorf(t, err, "failed to draw on entry %s", entryId)

	saved, ok := res.(*api.SetEntryAnnotations)
	require.Truef(t, ok, "failed to draw on entry %s: %#v", entryId, res)
	return saved
}

// AnnotationsOf is what a client sends for the given strokes, and for none of
// them the empty list that erases everything.
func AnnotationsOf(strokes ...api.Stroke) *api.SetEntryAnnotations {
	if strokes == nil {
		strokes = []api.Stroke{}
	}
	return &api.SetEntryAnnotations{Strokes: strokes}
}

// AStroke is a short line of the pencil over a note in the given measure.
func AStroke(measure int) api.Stroke {
	return api.Stroke{
		PartID:   "P1",
		Staff:    1,
		Measure:  measure,
		Position: "1/12",
		Points:   [][]float64{{0, -1.25}, {0.5, -2}, {1.13, 0}},
	}
}

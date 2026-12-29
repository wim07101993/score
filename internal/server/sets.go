package server

import (
	"context"
	"errors"
	"strings"

	"score/internal"
	"score/internal/api"
	"score/internal/auth"
	"score/internal/oidc"
	"score/internal/set"

	"github.com/google/uuid"
)

func (h *Handler) GetSet(ctx context.Context, params api.GetSetParams) (api.GetSetRes, error) {
	user, err := callerOf(ctx)
	if err != nil {
		return nil, err
	}

	dbConn, err := h.db.Provide(ctx)
	if err != nil {
		return nil, ErrGetSet.WithParent(err)
	}
	defer dbConn.Release()

	found, err := set.Get(ctx, dbConn, params.SetId.String(), user)
	if err != nil {
		if errors.Is(err, set.ErrSetNotFound) {
			return nil, ErrSetNotFound
		}
		return nil, ErrGetSet.WithParent(err)
	}

	return mapSetToApi(found)
}

func (h *Handler) ListSets(ctx context.Context, params api.ListSetsParams) (api.ListSetsRes, error) {
	user, err := callerOf(ctx)
	if err != nil {
		return nil, err
	}

	dbConn, err := h.db.Provide(ctx)
	if err != nil {
		return nil, ErrListSets.WithParent(err)
	}
	defer dbConn.Release()

	sets, err := set.List(ctx, dbConn, user, params.ChangesSince, params.ChangesUntil)
	if err != nil {
		return nil, ErrListSets.WithParent(err)
	}

	page := make(api.GetSetsResponse, 0, len(sets))
	for _, stored := range sets {
		item, err := mapListedSetToApi(stored)
		if err != nil {
			return nil, err
		}
		page = append(page, item)
	}
	return &page, nil
}

func (h *Handler) PutSet(ctx context.Context, req *api.WriteSet, params api.PutSetParams) (api.PutSetRes, error) {
	user, err := callerOf(ctx)
	if err != nil {
		return nil, err
	}

	dbConn, err := h.db.Provide(ctx)
	if err != nil {
		return nil, ErrSaveSet.WithParent(err)
	}
	defer dbConn.Release()

	setId := params.SetId.String()

	if err := set.Save(ctx, dbConn, setId, user, mapWriteSetFromApi(req)); err != nil {
		return nil, saveSetFailed(err)
	}

	saved, err := set.Get(ctx, dbConn, setId, user)
	if err != nil {
		return nil, ErrSaveSet.WithParent(err)
	}
	return mapSetToApi(saved)
}

// PutSetEntry puts one score into a set, or changes how it is played.
//
// An entry is its own resource because a set is not rewritten to change one
// song in it: a client that added a song sends that song. What the band plays
// is the set and the set is the owner's, so only they may write it; how anybody
// reads it is PutSetEntryView, which everyone writes for themselves.
func (h *Handler) PutSetEntry(
	ctx context.Context,
	req *api.WriteSetEntry,
	params api.PutSetEntryParams,
) (api.PutSetEntryRes, error) {
	user, err := callerOf(ctx)
	if err != nil {
		return nil, err
	}

	dbConn, err := h.db.Provide(ctx)
	if err != nil {
		return nil, ErrSaveSetEntry.WithParent(err)
	}
	defer dbConn.Release()

	saved, err := set.SaveEntry(
		ctx,
		dbConn,
		params.SetId.String(),
		params.EntryId.String(),
		user,
		set.WriteEntry{
			ScoreId:       scoreIdFromApi(req.ScoreID),
			Description:   req.Description,
			Transposition: req.Transposition,
			Position:      req.Position,
		})
	if err != nil {
		return nil, saveSetEntryFailed(err)
	}

	entry, err := mapEntryToApi(*saved)
	if err != nil {
		return nil, err
	}
	return entry, nil
}

// DeleteSetEntry takes one score out of a set.
func (h *Handler) DeleteSetEntry(
	ctx context.Context,
	params api.DeleteSetEntryParams,
) (api.DeleteSetEntryRes, error) {
	user, err := callerOf(ctx)
	if err != nil {
		return nil, err
	}

	dbConn, err := h.db.Provide(ctx)
	if err != nil {
		return nil, ErrDeleteSetEntry.WithParent(err)
	}
	defer dbConn.Release()

	err = set.DeleteEntry(ctx, dbConn, params.SetId.String(), params.EntryId.String(), user)
	switch {
	case errors.Is(err, set.ErrSetNotFound):
		return nil, ErrSetNotFound
	case errors.Is(err, set.ErrSetEntryNotFound):
		return nil, ErrSetEntryNotFound
	case errors.Is(err, set.ErrNotSetOwner):
		return nil, ErrNotSetOwner
	case err != nil:
		return nil, ErrDeleteSetEntry.WithParent(err)
	}

	return &api.DeleteSetEntryNoContent{}, nil
}

// PutSetEntryView stores how the caller looks at one entry of a set.
//
// It asks no more of a caller than reading the set does: a view says nothing
// about the set and changes nothing anybody else sees, so everyone the set is
// shared with writes their own. Whose view it is comes from the token rather
// than from the request, so there is no way to write somebody else's.
func (h *Handler) PutSetEntryView(
	ctx context.Context,
	req *api.WriteEntryView,
	params api.PutSetEntryViewParams,
) (api.PutSetEntryViewRes, error) {
	user, err := callerOf(ctx)
	if err != nil {
		return nil, err
	}

	dbConn, err := h.db.Provide(ctx)
	if err != nil {
		return nil, ErrSaveSetEntryView.WithParent(err)
	}
	defer dbConn.Release()

	saved, err := set.SaveEntryView(
		ctx,
		dbConn,
		params.SetId.String(),
		params.EntryId.String(),
		user,
		set.WriteEntryView{
			Transposition: req.Transposition,
			HiddenParts:   req.HiddenParts,
			Zoom:          req.Zoom.Or(set.DefaultZoom),
		})
	if err != nil {
		if errors.Is(err, set.ErrSetEntryNotFound) {
			return nil, ErrSetEntryNotFound
		}
		var invalid *set.ErrInvalidSet
		if errors.As(err, &invalid) {
			return nil, ErrInvalidSet.
				WithAdditionalData("reason", invalid.Reason).
				WithParent(err)
		}
		return nil, ErrSaveSetEntryView.WithParent(err)
	}

	view := mapEntryViewToApi(*saved)
	return &view, nil
}

// PutSetEntryAnnotations stores what the caller has pencilled on the music of
// one entry of a set. Like a view it is theirs alone, and asks no more of them
// than reading the set does.
func (h *Handler) PutSetEntryAnnotations(
	ctx context.Context,
	req *api.SetEntryAnnotations,
	params api.PutSetEntryAnnotationsParams,
) (api.PutSetEntryAnnotationsRes, error) {
	user, err := callerOf(ctx)
	if err != nil {
		return nil, err
	}

	dbConn, err := h.db.Provide(ctx)
	if err != nil {
		return nil, ErrSaveSetEntryAnnotations.WithParent(err)
	}
	defer dbConn.Release()

	strokes := make([]set.Stroke, 0, len(req.Strokes))
	for _, stroke := range req.Strokes {
		strokes = append(strokes, set.Stroke{
			PartId:   stroke.PartID,
			Staff:    stroke.Staff,
			Measure:  stroke.Measure,
			Position: stroke.Position,
			Color:    stroke.Color.Or(""),
			Points:   stroke.Points,
		})
	}

	err = set.SaveEntryAnnotations(
		ctx, dbConn, params.SetId.String(), params.EntryId.String(), user, strokes)
	switch {
	case errors.Is(err, set.ErrSetEntryNotFound):
		return nil, ErrSetEntryNotFound
	case err != nil:
		return nil, ErrSaveSetEntryAnnotations.WithParent(err)
	}

	return req, nil
}

// GetSetEntryScore reads the music of an entry as the set plays it; see
// set.GetEntryScore.
func (h *Handler) GetSetEntryScore(
	ctx context.Context,
	params api.GetSetEntryScoreParams,
) (api.GetSetEntryScoreRes, error) {
	user, err := callerOf(ctx)
	if err != nil {
		return nil, err
	}

	dbConn, err := h.db.Provide(ctx)
	if err != nil {
		return nil, ErrGetSetEntryScore.WithParent(err)
	}
	defer dbConn.Release()

	mxml, err := set.GetEntryScore(ctx, dbConn, params.SetId.String(), params.EntryId.String(), user)
	switch {
	case errors.Is(err, set.ErrSetEntryNotFound):
		return nil, ErrSetEntryNotFound
	case err != nil:
		return nil, ErrGetSetEntryScore.WithParent(err)
	}
	return &api.GetSetEntryScoreOK{Data: strings.NewReader(mxml)}, nil
}

// PutSetEntryScore has an entry play the newest version of its score; see
// set.UpdateEntryScore.
func (h *Handler) PutSetEntryScore(
	ctx context.Context,
	params api.PutSetEntryScoreParams,
) (api.PutSetEntryScoreRes, error) {
	user, err := callerOf(ctx)
	if err != nil {
		return nil, err
	}

	dbConn, err := h.db.Provide(ctx)
	if err != nil {
		return nil, ErrUpdateSetEntryScore.WithParent(err)
	}
	defer dbConn.Release()

	updated, err := set.UpdateEntryScore(ctx, dbConn, params.SetId.String(), params.EntryId.String(), user)
	switch {
	case errors.Is(err, set.ErrSetNotFound):
		return nil, ErrSetNotFound
	case errors.Is(err, set.ErrSetEntryNotFound):
		return nil, ErrSetEntryNotFound
	case errors.Is(err, set.ErrNotSetOwner):
		return nil, ErrNotSetOwner
	case err != nil:
		return nil, ErrUpdateSetEntryScore.WithParent(err)
	}
	return mapEntryToApi(*updated)
}

// DeleteSet deletes a set its owner asked to delete; see set.Delete.
// With-Scores takes the scores in it along, in the same transaction, the ones
// that are also somewhere else excepted; see set.DeleteWithItsScores.
func (h *Handler) DeleteSet(ctx context.Context, params api.DeleteSetParams) (api.DeleteSetRes, error) {
	user, err := callerOf(ctx)
	if err != nil {
		return nil, err
	}

	withScores := params.WithScores.Or(false)
	// Asked here rather than by the operation's security: it only applies
	// with the parameter, and a viewer may delete their own set.
	if withScores {
		userInfo, _ := ctx.Value(internal.UserInfoKey).(*oidc.UserInfo)
		if _, isEditor := userInfo.Roles[auth.RoleScoreEditor]; !isEditor {
			return nil, auth.ErrMissingRole.WithAdditionalData("required_role", auth.RoleScoreEditor)
		}
	}

	dbConn, err := h.db.Provide(ctx)
	if err != nil {
		return nil, ErrDeleteSet.WithParent(err)
	}
	defer dbConn.Release()

	if !withScores {
		if err := set.Delete(ctx, dbConn, params.SetId.String(), user); err != nil {
			if errors.Is(err, set.ErrSetNotFound) {
				return nil, ErrSetNotFound
			}
			return nil, ErrDeleteSet.WithParent(err)
		}
		return &api.DeleteSetNoContent{}, nil
	}

	deleted, kept, err := set.DeleteWithItsScores(ctx, dbConn, params.SetId.String(), user)
	if err != nil {
		if errors.Is(err, set.ErrSetNotFound) {
			return nil, ErrSetNotFound
		}
		return nil, ErrDeleteSet.WithParent(err)
	}

	scores := api.DeletedScores{
		Deleted: make([]uuid.UUID, 0, len(deleted)),
		Kept:    make([]uuid.UUID, 0, len(kept)),
	}
	for _, id := range deleted {
		parsed, err := uuid.Parse(id)
		if err != nil {
			return nil, ErrDeleteSet.WithParent(err)
		}
		scores.Deleted = append(scores.Deleted, parsed)
	}
	for _, id := range kept {
		parsed, err := uuid.Parse(id)
		if err != nil {
			return nil, ErrDeleteSet.WithParent(err)
		}
		scores.Kept = append(scores.Kept, parsed)
	}
	return &scores, nil
}

func saveSetFailed(err error) error {
	var invalid *set.ErrInvalidSet
	if errors.As(err, &invalid) {
		return ErrInvalidSet.
			WithAdditionalData("reason", invalid.Reason).
			WithParent(err)
	}

	if errors.Is(err, set.ErrNotSetOwner) {
		return ErrNotSetOwner
	}

	return ErrSaveSet.WithParent(err)
}

func saveSetEntryFailed(err error) error {
	var invalid *set.ErrInvalidSetEntry
	if errors.As(err, &invalid) {
		return ErrInvalidSetEntry.
			WithAdditionalData("reason", invalid.Reason).
			WithParent(err)
	}

	var unknownScore *set.ErrUnknownScore
	if errors.As(err, &unknownScore) {
		return ErrUnknownScore.
			WithAdditionalData("scoreId", unknownScore.ScoreId).
			WithParent(err)
	}

	switch {
	case errors.Is(err, set.ErrSetNotFound):
		return ErrSetNotFound
	case errors.Is(err, set.ErrNotSetOwner):
		return ErrNotSetOwner
	}

	return ErrSaveSetEntry.WithParent(err)
}

// callerOf is who is asking, as the sets know a caller. Only an address the
// provider has verified is passed on: sets are shared by address, and one the
// caller merely typed onto their account proves nothing about whose it is.
func callerOf(ctx context.Context) (set.User, error) {
	user, ok := ctx.Value(internal.UserInfoKey).(*oidc.UserInfo)
	if !ok {
		return set.User{}, ErrNoUserInfo
	}
	return set.NewUser(user.Subject, user.VerifiedEmail()), nil
}

func mapListedSetToApi(stored *set.Set) (api.ListedSet, error) {
	if stored.DeletedAt != nil {
		deleted, err := mapDeletedToApi(stored.Id, *stored.DeletedAt)
		if err != nil {
			return api.ListedSet{}, err
		}
		return api.NewDeletedResourceListedSet(deleted), nil
	}

	apiSet, err := mapSetToApi(stored)
	if err != nil {
		return api.ListedSet{}, err
	}
	return api.NewSetListedSet(*apiSet), nil
}

func mapSetToApi(stored *set.Set) (*api.Set, error) {
	id, err := uuid.Parse(stored.Id)
	if err != nil {
		return nil, ErrUnknown.WithParent(err)
	}

	entries := make([]api.SetEntry, 0, len(stored.Entries))
	for _, entry := range stored.Entries {
		mapped, err := mapEntryToApi(entry)
		if err != nil {
			return nil, err
		}
		entries = append(entries, *mapped)
	}

	return &api.Set{
		ID:            id,
		Title:         stored.Title,
		Description:   stored.Description,
		Entries:       entries,
		SharedWith:    stored.SharedWith,
		IsOwner:       stored.IsOwner,
		HasPoster:     stored.HasPoster,
		IsFavourite:   stored.IsFavourite,
		LastChangedAt: stored.LastChangedAt,
	}, nil
}

func mapEntryToApi(entry set.Entry) (*api.SetEntry, error) {
	entryId, err := uuid.Parse(entry.Id)
	if err != nil {
		return nil, ErrUnknown.WithParent(err)
	}

	scoreId := api.NilUUID{Null: true}
	if entry.ScoreId != nil {
		parsed, err := uuid.Parse(*entry.ScoreId)
		if err != nil {
			return nil, ErrUnknown.WithParent(err)
		}
		scoreId = api.NewNilUUID(parsed)
	}

	scoreDigest := api.NilString{Null: true}
	if entry.ScoreDigest != nil {
		scoreDigest = api.NewNilString(*entry.ScoreDigest)
	}

	return &api.SetEntry{
		ID:            entryId,
		ScoreID:       scoreId,
		ScoreDigest:   scoreDigest,
		HasNewerScore: entry.HasNewerScore,
		Description:   entry.Description,
		Position:      entry.Position,
		Transposition: entry.Transposition,
		View:          mapEntryViewToApi(entry.View),
		Annotations:   mapStrokesToApi(entry.Strokes),
	}, nil
}

// scoreIdFromApi is the score an entry names, and nothing at all for a song
// that has none.
func scoreIdFromApi(scoreId api.NilUUID) *string {
	if scoreId.Null {
		return nil
	}
	asString := scoreId.Value.String()
	return &asString
}

// mapEntryViewToApi keeps an absent list an empty one: an entry nobody has
// looked at differently has every part on screen, which is a list of no parts
// rather than no list.
func mapEntryViewToApi(view set.EntryView) api.EntryView {
	hidden := view.HiddenParts
	if hidden == nil {
		hidden = []string{}
	}
	zoom := view.Zoom
	if zoom == 0 {
		zoom = set.DefaultZoom
	}

	return api.EntryView{
		Transposition: view.Transposition,
		HiddenParts:   hidden,
		Zoom:          zoom,
	}
}

func mapStrokesToApi(strokes []set.Stroke) api.SetEntryAnnotations {
	mapped := make([]api.Stroke, 0, len(strokes))
	for _, stroke := range strokes {
		mapped = append(mapped, api.Stroke{
			PartID:   stroke.PartId,
			Staff:    stroke.Staff,
			Measure:  stroke.Measure,
			Position: stroke.Position,
			Color:    api.OptString{Value: stroke.Color, Set: stroke.Color != ""},
			Points:   stroke.Points,
		})
	}
	return api.SetEntryAnnotations{Strokes: mapped}
}

func mapWriteSetFromApi(req *api.WriteSet) set.WriteSet {
	return set.WriteSet{
		Title:       req.Title,
		Description: req.Description,
		SharedWith:  req.SharedWith,
	}
}

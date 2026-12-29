package server

import (
	"context"
	"errors"

	"score/internal"
	"score/internal/api"
	"score/internal/auth"
	"score/internal/collection"
	"score/internal/oidc"

	"github.com/google/uuid"
)

func (h *Handler) GetCollection(
	ctx context.Context,
	params api.GetCollectionParams,
) (api.GetCollectionRes, error) {
	user, err := collectionCallerOf(ctx)
	if err != nil {
		return nil, err
	}

	dbConn, err := h.db.Provide(ctx)
	if err != nil {
		return nil, ErrGetCollection.WithParent(err)
	}
	defer dbConn.Release()

	found, err := collection.Get(ctx, dbConn, params.CollectionId.String(), user)
	if err != nil {
		if errors.Is(err, collection.ErrCollectionNotFound) {
			return nil, ErrCollectionNotFound
		}
		return nil, ErrGetCollection.WithParent(err)
	}

	return mapCollectionToApi(found)
}

func (h *Handler) ListCollections(
	ctx context.Context,
	params api.ListCollectionsParams,
) (api.ListCollectionsRes, error) {
	user, err := collectionCallerOf(ctx)
	if err != nil {
		return nil, err
	}

	dbConn, err := h.db.Provide(ctx)
	if err != nil {
		return nil, ErrListCollections.WithParent(err)
	}
	defer dbConn.Release()

	collections, err := collection.List(ctx, dbConn, user, params.ChangesSince, params.ChangesUntil)
	if err != nil {
		return nil, ErrListCollections.WithParent(err)
	}

	page := make(api.GetCollectionsResponse, 0, len(collections))
	for _, stored := range collections {
		item, err := mapListedCollectionToApi(stored)
		if err != nil {
			return nil, err
		}
		page = append(page, item)
	}
	return &page, nil
}

func (h *Handler) PutCollection(
	ctx context.Context,
	req *api.WriteCollection,
	params api.PutCollectionParams,
) (api.PutCollectionRes, error) {
	user, err := collectionCallerOf(ctx)
	if err != nil {
		return nil, err
	}

	dbConn, err := h.db.Provide(ctx)
	if err != nil {
		return nil, ErrSaveCollection.WithParent(err)
	}
	defer dbConn.Release()

	collectionId := params.CollectionId.String()

	write := collection.WriteCollection{
		Title:       req.Title,
		Description: req.Description,
		SharedWith:  req.SharedWith,
	}
	if err := collection.Save(ctx, dbConn, collectionId, user, write); err != nil {
		return nil, saveCollectionFailed(err)
	}

	saved, err := collection.Get(ctx, dbConn, collectionId, user)
	if err != nil {
		return nil, ErrSaveCollection.WithParent(err)
	}
	return mapCollectionToApi(saved)
}

// PutCollectionEntry puts one piece into a collection, or changes what the
// group does with it.
//
// An entry is its own resource because a collection is not rewritten to change
// one piece in it: a client that added a piece sends that piece. Whoever may
// change the collection may write it; how anybody reads it is
// PutCollectionEntryView, which everyone writes for themselves.
func (h *Handler) PutCollectionEntry(
	ctx context.Context,
	req *api.WriteCollectionEntry,
	params api.PutCollectionEntryParams,
) (api.PutCollectionEntryRes, error) {
	user, err := collectionCallerOf(ctx)
	if err != nil {
		return nil, err
	}

	dbConn, err := h.db.Provide(ctx)
	if err != nil {
		return nil, ErrSaveCollectionEntry.WithParent(err)
	}
	defer dbConn.Release()

	write := collection.WriteEntry{}
	if scoreId, ok := req.ScoreID.Get(); ok {
		id := scoreId.String()
		write.ScoreId = &id
	}
	if title, ok := req.Title.Get(); ok {
		write.Title = &title
	}
	if description, ok := req.Description.Get(); ok {
		write.Description = &description
	}
	if transposition, ok := req.Transposition.Get(); ok {
		write.Transposition = &transposition
	}

	saved, err := collection.SaveEntry(
		ctx,
		dbConn,
		params.CollectionId.String(),
		params.EntryId.String(),
		user,
		write)
	if err != nil {
		return nil, saveCollectionEntryFailed(err)
	}

	entry, err := mapCollectionEntryToApi(*saved)
	if err != nil {
		return nil, err
	}
	return entry, nil
}

// DeleteCollectionEntry takes one piece out of a collection.
func (h *Handler) DeleteCollectionEntry(
	ctx context.Context,
	params api.DeleteCollectionEntryParams,
) (api.DeleteCollectionEntryRes, error) {
	user, err := collectionCallerOf(ctx)
	if err != nil {
		return nil, err
	}

	dbConn, err := h.db.Provide(ctx)
	if err != nil {
		return nil, ErrDeleteCollectionEntry.WithParent(err)
	}
	defer dbConn.Release()

	err = collection.DeleteEntry(
		ctx, dbConn, params.CollectionId.String(), params.EntryId.String(), user)
	switch {
	case errors.Is(err, collection.ErrCollectionNotFound):
		return nil, ErrCollectionNotFound
	case errors.Is(err, collection.ErrCollectionEntryNotFound):
		return nil, ErrCollectionEntryNotFound
	case errors.Is(err, collection.ErrNotCollectionEditor):
		return nil, ErrNotCollectionEditor
	case err != nil:
		return nil, ErrDeleteCollectionEntry.WithParent(err)
	}

	return &api.DeleteCollectionEntryNoContent{}, nil
}

// PutCollectionEntryView stores how the caller looks at one entry of a
// collection.
//
// It asks no more of a caller than reading the collection does: a view says
// nothing about the collection and changes nothing anybody else sees, so
// everyone writes their own. Whose view it is comes from the
// token rather than from the request, so there is no way to write somebody
// else's.
func (h *Handler) PutCollectionEntryView(
	ctx context.Context,
	req *api.WriteEntryView,
	params api.PutCollectionEntryViewParams,
) (api.PutCollectionEntryViewRes, error) {
	user, err := collectionCallerOf(ctx)
	if err != nil {
		return nil, err
	}

	dbConn, err := h.db.Provide(ctx)
	if err != nil {
		return nil, ErrSaveCollectionEntryView.WithParent(err)
	}
	defer dbConn.Release()

	saved, err := collection.SaveEntryView(
		ctx,
		dbConn,
		params.CollectionId.String(),
		params.EntryId.String(),
		user,
		collection.WriteEntryView{
			Transposition: req.Transposition,
			HiddenParts:   req.HiddenParts,
			Zoom:          req.Zoom.Or(collection.DefaultZoom),
		})
	if err != nil {
		if errors.Is(err, collection.ErrCollectionEntryNotFound) {
			return nil, ErrCollectionEntryNotFound
		}
		var invalid *collection.ErrInvalidCollection
		if errors.As(err, &invalid) {
			return nil, ErrInvalidCollection.
				WithAdditionalData("reason", invalid.Reason).
				WithParent(err)
		}
		return nil, ErrSaveCollectionEntryView.WithParent(err)
	}

	view := mapCollectionEntryViewToApi(*saved)
	return &view, nil
}

// DeleteCollection deletes a collection its owner asked to delete; see
// collection.Delete. With-Scores takes the scores in it along, in the same
// transaction, the ones that are also somewhere else excepted; see
// collection.DeleteWithItsScores.
func (h *Handler) DeleteCollection(
	ctx context.Context,
	params api.DeleteCollectionParams,
) (api.DeleteCollectionRes, error) {
	user, err := collectionCallerOf(ctx)
	if err != nil {
		return nil, err
	}

	withScores := params.WithScores.Or(false)
	// Asked here rather than by the operation's security: it only applies
	// with the parameter, and a viewer may delete their own collection.
	if withScores {
		userInfo, _ := ctx.Value(internal.UserInfoKey).(*oidc.UserInfo)
		if _, isEditor := userInfo.Roles[auth.RoleScoreEditor]; !isEditor {
			return nil, auth.ErrMissingRole.WithAdditionalData("required_role", auth.RoleScoreEditor)
		}
	}

	dbConn, err := h.db.Provide(ctx)
	if err != nil {
		return nil, ErrDeleteCollection.WithParent(err)
	}
	defer dbConn.Release()

	if !withScores {
		if err := collection.Delete(ctx, dbConn, params.CollectionId.String(), user); err != nil {
			if errors.Is(err, collection.ErrCollectionNotFound) {
				return nil, ErrCollectionNotFound
			}
			return nil, ErrDeleteCollection.WithParent(err)
		}
		return &api.DeleteCollectionNoContent{}, nil
	}

	deleted, kept, err := collection.DeleteWithItsScores(ctx, dbConn, params.CollectionId.String(), user)
	if err != nil {
		if errors.Is(err, collection.ErrCollectionNotFound) {
			return nil, ErrCollectionNotFound
		}
		return nil, ErrDeleteCollection.WithParent(err)
	}

	scores := api.DeletedScores{
		Deleted: make([]uuid.UUID, 0, len(deleted)),
		Kept:    make([]uuid.UUID, 0, len(kept)),
	}
	for _, id := range deleted {
		parsed, err := uuid.Parse(id)
		if err != nil {
			return nil, ErrDeleteCollection.WithParent(err)
		}
		scores.Deleted = append(scores.Deleted, parsed)
	}
	for _, id := range kept {
		parsed, err := uuid.Parse(id)
		if err != nil {
			return nil, ErrDeleteCollection.WithParent(err)
		}
		scores.Kept = append(scores.Kept, parsed)
	}
	return &scores, nil
}

func saveCollectionFailed(err error) error {
	var invalid *collection.ErrInvalidCollection
	if errors.As(err, &invalid) {
		return ErrInvalidCollection.
			WithAdditionalData("reason", invalid.Reason).
			WithParent(err)
	}

	if errors.Is(err, collection.ErrNotCollectionEditor) {
		return ErrNotCollectionEditor
	}

	return ErrSaveCollection.WithParent(err)
}

func saveCollectionEntryFailed(err error) error {
	// The piece is already in the collection. The entry it is already in goes
	// along with the refusal: a client that has just been told a piece is in
	// the book wants that page, not a second copy of it.
	var alreadyIn *collection.ErrScoreAlreadyInCollection
	if errors.As(err, &alreadyIn) {
		refusal := ErrScoreAlreadyInCollection.
			WithAdditionalData("scoreId", alreadyIn.ScoreId)
		if alreadyIn.EntryId != "" {
			refusal = refusal.WithAdditionalData("entryId", alreadyIn.EntryId)
		}
		return refusal.WithParent(err)
	}

	var invalid *collection.ErrInvalidCollectionEntry
	if errors.As(err, &invalid) {
		return ErrInvalidCollectionEntry.
			WithAdditionalData("reason", invalid.Reason).
			WithParent(err)
	}

	var unknownScore *collection.ErrUnknownScore
	if errors.As(err, &unknownScore) {
		return ErrUnknownScoreInCollection.
			WithAdditionalData("scoreId", unknownScore.ScoreId).
			WithParent(err)
	}

	switch {
	case errors.Is(err, collection.ErrCollectionNotFound):
		return ErrCollectionNotFound
	case errors.Is(err, collection.ErrCollectionEntryNotFound):
		return ErrCollectionEntryNotFound
	case errors.Is(err, collection.ErrNotCollectionEditor):
		return ErrNotCollectionEditor
	}

	return ErrSaveCollectionEntry.WithParent(err)
}

// collectionCallerOf is who is asking, as this package's collections know a
// caller. It is the same person the sets know, asked for in the terms that
// package uses: neither of them has to hear about how somebody proved who they
// are. As for the sets, only an address the provider has verified is passed on.
func collectionCallerOf(ctx context.Context) (collection.User, error) {
	user, ok := ctx.Value(internal.UserInfoKey).(*oidc.UserInfo)
	if !ok {
		return collection.User{}, ErrNoUserInfo
	}
	return collection.NewUser(user.Subject, user.VerifiedEmail()), nil
}

func mapListedCollectionToApi(stored *collection.Collection) (api.ListedCollection, error) {
	if stored.DeletedAt != nil {
		deleted, err := mapDeletedToApi(stored.Id, *stored.DeletedAt)
		if err != nil {
			return api.ListedCollection{}, err
		}
		return api.NewDeletedResourceListedCollection(deleted), nil
	}

	apiCollection, err := mapCollectionToApi(stored)
	if err != nil {
		return api.ListedCollection{}, err
	}
	return api.NewCollectionListedCollection(*apiCollection), nil
}

func mapCollectionToApi(stored *collection.Collection) (*api.Collection, error) {
	id, err := uuid.Parse(stored.Id)
	if err != nil {
		return nil, ErrUnknown.WithParent(err)
	}

	entries := make([]api.CollectionEntry, 0, len(stored.Entries))
	for _, entry := range stored.Entries {
		mapped, err := mapCollectionEntryToApi(entry)
		if err != nil {
			return nil, err
		}
		entries = append(entries, *mapped)
	}

	return &api.Collection{
		ID:            id,
		Title:         stored.Title,
		Description:   stored.Description,
		Entries:       entries,
		SharedWith:    stored.SharedWith,
		IsOwner:       stored.IsOwner,
		CanEdit:       stored.CanEdit,
		IsFavourite:   stored.IsFavourite,
		LastChangedAt: stored.LastChangedAt,
		HasCover:      stored.HasCover,
	}, nil
}

func mapCollectionEntryToApi(entry collection.Entry) (*api.CollectionEntry, error) {
	entryId, err := uuid.Parse(entry.Id)
	if err != nil {
		return nil, ErrUnknown.WithParent(err)
	}

	scoreId, err := uuid.Parse(entry.ScoreId)
	if err != nil {
		return nil, ErrUnknown.WithParent(err)
	}

	return &api.CollectionEntry{
		ID:            entryId,
		ScoreID:       scoreId,
		Title:         api.NewOptString(entry.Title),
		Description:   entry.Description,
		Transposition: entry.Transposition,
		View:          mapCollectionEntryViewToApi(entry.View),
	}, nil
}

// mapCollectionEntryViewToApi keeps an absent list an empty one: an entry
// nobody has looked at differently has every part on screen, which is a list of
// no parts rather than no list.
func mapCollectionEntryViewToApi(view collection.EntryView) api.EntryView {
	hidden := view.HiddenParts
	if hidden == nil {
		hidden = []string{}
	}
	zoom := view.Zoom
	if zoom == 0 {
		zoom = collection.DefaultZoom
	}

	return api.EntryView{
		Transposition: view.Transposition,
		HiddenParts:   hidden,
		Zoom:          zoom,
	}
}

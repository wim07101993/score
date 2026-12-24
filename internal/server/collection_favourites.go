package server

import (
	"context"
	"errors"

	"score/internal/api"
	"score/internal/collection"
)

// PutCollectionFavourite makes a collection one of the caller's favourites; see
// collection.MarkFavourite.
func (h *Handler) PutCollectionFavourite(
	ctx context.Context,
	params api.PutCollectionFavouriteParams,
) (api.PutCollectionFavouriteRes, error) {
	user, err := collectionCallerOf(ctx)
	if err != nil {
		return nil, err
	}

	dbConn, err := h.db.Provide(ctx)
	if err != nil {
		return nil, ErrSaveCollectionFavourite.WithParent(err)
	}
	defer dbConn.Release()

	if err := collection.MarkFavourite(ctx, dbConn, params.CollectionId.String(), user); err != nil {
		if errors.Is(err, collection.ErrCollectionNotFound) {
			return nil, ErrCollectionNotFound
		}
		return nil, ErrSaveCollectionFavourite.WithParent(err)
	}
	return &api.PutCollectionFavouriteNoContent{}, nil
}

// DeleteCollectionFavourite makes a collection no longer one of the caller's favourites; see
// collection.UnmarkFavourite.
func (h *Handler) DeleteCollectionFavourite(
	ctx context.Context,
	params api.DeleteCollectionFavouriteParams,
) (api.DeleteCollectionFavouriteRes, error) {
	user, err := collectionCallerOf(ctx)
	if err != nil {
		return nil, err
	}

	dbConn, err := h.db.Provide(ctx)
	if err != nil {
		return nil, ErrSaveCollectionFavourite.WithParent(err)
	}
	defer dbConn.Release()

	if err := collection.UnmarkFavourite(ctx, dbConn, params.CollectionId.String(), user); err != nil {
		if errors.Is(err, collection.ErrCollectionNotFound) {
			return nil, ErrCollectionNotFound
		}
		return nil, ErrSaveCollectionFavourite.WithParent(err)
	}
	return &api.DeleteCollectionFavouriteNoContent{}, nil
}

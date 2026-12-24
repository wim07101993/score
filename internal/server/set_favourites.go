package server

import (
	"context"
	"errors"

	"score/internal/api"
	"score/internal/set"
)

// PutSetFavourite makes a set one of the caller's favourites; see
// set.MarkFavourite.
func (h *Handler) PutSetFavourite(
	ctx context.Context,
	params api.PutSetFavouriteParams,
) (api.PutSetFavouriteRes, error) {
	user, err := callerOf(ctx)
	if err != nil {
		return nil, err
	}

	dbConn, err := h.db.Provide(ctx)
	if err != nil {
		return nil, ErrSaveSetFavourite.WithParent(err)
	}
	defer dbConn.Release()

	if err := set.MarkFavourite(ctx, dbConn, params.SetId.String(), user); err != nil {
		if errors.Is(err, set.ErrSetNotFound) {
			return nil, ErrSetNotFound
		}
		return nil, ErrSaveSetFavourite.WithParent(err)
	}
	return &api.PutSetFavouriteNoContent{}, nil
}

// DeleteSetFavourite makes a set no longer one of the caller's favourites; see
// set.UnmarkFavourite.
func (h *Handler) DeleteSetFavourite(
	ctx context.Context,
	params api.DeleteSetFavouriteParams,
) (api.DeleteSetFavouriteRes, error) {
	user, err := callerOf(ctx)
	if err != nil {
		return nil, err
	}

	dbConn, err := h.db.Provide(ctx)
	if err != nil {
		return nil, ErrSaveSetFavourite.WithParent(err)
	}
	defer dbConn.Release()

	if err := set.UnmarkFavourite(ctx, dbConn, params.SetId.String(), user); err != nil {
		if errors.Is(err, set.ErrSetNotFound) {
			return nil, ErrSetNotFound
		}
		return nil, ErrSaveSetFavourite.WithParent(err)
	}
	return &api.DeleteSetFavouriteNoContent{}, nil
}

package server

import (
	"context"
	"errors"

	"score/internal/api"
	"score/internal/score"
)

// PutScoreFavourite makes a score one of the caller's favourites; see
// score.MarkFavourite.
func (h *Handler) PutScoreFavourite(
	ctx context.Context,
	params api.PutScoreFavouriteParams,
) (api.PutScoreFavouriteRes, error) {
	user, err := scoreCallerOf(ctx)
	if err != nil {
		return nil, err
	}

	dbConn, err := h.db.Provide(ctx)
	if err != nil {
		return nil, ErrSaveScoreFavourite.WithParent(err)
	}
	defer dbConn.Release()

	if err := score.MarkFavourite(ctx, dbConn, params.ScoreId.String(), user); err != nil {
		if errors.Is(err, score.ErrScoreNotFound) {
			return nil, ErrScoreNotFound
		}
		return nil, ErrSaveScoreFavourite.WithParent(err)
	}
	return &api.PutScoreFavouriteNoContent{}, nil
}

// DeleteScoreFavourite makes a score no longer one of the caller's favourites; see
// score.UnmarkFavourite.
func (h *Handler) DeleteScoreFavourite(
	ctx context.Context,
	params api.DeleteScoreFavouriteParams,
) (api.DeleteScoreFavouriteRes, error) {
	user, err := scoreCallerOf(ctx)
	if err != nil {
		return nil, err
	}

	dbConn, err := h.db.Provide(ctx)
	if err != nil {
		return nil, ErrSaveScoreFavourite.WithParent(err)
	}
	defer dbConn.Release()

	if err := score.UnmarkFavourite(ctx, dbConn, params.ScoreId.String(), user); err != nil {
		if errors.Is(err, score.ErrScoreNotFound) {
			return nil, ErrScoreNotFound
		}
		return nil, ErrSaveScoreFavourite.WithParent(err)
	}
	return &api.DeleteScoreFavouriteNoContent{}, nil
}

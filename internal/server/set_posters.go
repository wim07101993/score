package server

import (
	"bytes"
	"context"
	"errors"
	"io"
	"net/http"

	"score/internal/api"
	"score/internal/set"
)

// GetSetPoster hands over the picture a set's poster is, in the media type it
// was uploaded in, to anyone who can read the set.
//
// What the set says about the poster — and the digest that tells a client
// whether it already has this picture — comes with the set. This is only ever
// asked for by a client that has seen a digest it has not kept.
func (h *Handler) GetSetPoster(ctx context.Context, params api.GetSetPosterParams) (api.GetSetPosterRes, error) {
	user, err := callerOf(ctx)
	if err != nil {
		return nil, err
	}

	dbConn, err := h.db.Provide(ctx)
	if err != nil {
		return nil, ErrGetSetPoster.WithParent(err)
	}
	defer dbConn.Release()

	poster, err := set.GetPoster(ctx, dbConn, params.SetId.String(), user)
	switch {
	case errors.Is(err, set.ErrSetNotFound):
		return nil, ErrSetNotFound
	case errors.Is(err, set.ErrSetPosterNotFound):
		return nil, ErrSetPosterNotFound
	case err != nil:
		return nil, ErrGetSetPoster.WithParent(err)
	}

	picture := bytes.NewReader(poster.Content)
	switch api.SetPosterMediaType(poster.MediaType) {
	case api.SetPosterMediaTypeImageJpeg:
		return &api.GetSetPosterOKImageJpeg{Data: picture}, nil
	case api.SetPosterMediaTypeImagePNG:
		return &api.GetSetPosterOKImagePNG{Data: picture}, nil
	case api.SetPosterMediaTypeImageWEBP:
		return &api.GetSetPosterOKImageWEBP{Data: picture}, nil
	default:
		// Nothing is stored that was not one of the three, so a fourth is a
		// fault here rather than anything the caller can act on.
		return nil, ErrGetSetPoster.WithAdditionalData("mediaType", poster.MediaType)
	}
}

// PutSetPoster puts up a poster for a set, or replaces it.
//
// The picture is read whole, but never more of it than a poster may be: the
// server's own bound on a body is there for the largest score, which is a good
// deal more than a poster is allowed, and reading up to that only to refuse it
// would be the server spending memory on a picture it was always going to
// turn down.
func (h *Handler) PutSetPoster(
	ctx context.Context,
	req api.PutSetPosterReq,
	params api.PutSetPosterParams,
) (api.PutSetPosterRes, error) {
	user, err := callerOf(ctx)
	if err != nil {
		return nil, err
	}

	var (
		mediaType api.SetPosterMediaType
		picture   io.Reader
	)
	switch body := req.(type) {
	case *api.PutSetPosterReqImageJpeg:
		mediaType, picture = api.SetPosterMediaTypeImageJpeg, body.Data
	case *api.PutSetPosterReqImagePNG:
		mediaType, picture = api.SetPosterMediaTypeImagePNG, body.Data
	case *api.PutSetPosterReqImageWEBP:
		mediaType, picture = api.SetPosterMediaTypeImageWEBP, body.Data
	default:
		return nil, ErrUnsupportedMediaType
	}

	content, err := io.ReadAll(io.LimitReader(picture, set.MaxPosterBytes+1))
	if err != nil {
		var tooLarge *http.MaxBytesError
		if errors.As(err, &tooLarge) {
			return nil, ErrRequestBodyTooLarge.
				WithAdditionalData("maxBytes", min(tooLarge.Limit, set.MaxPosterBytes)).
				WithParent(err)
		}
		return nil, ErrReadRequestBody.WithParent(err)
	}
	if len(content) > set.MaxPosterBytes {
		return nil, ErrRequestBodyTooLarge.
			WithAdditionalData("maxBytes", set.MaxPosterBytes)
	}

	dbConn, err := h.db.Provide(ctx)
	if err != nil {
		return nil, ErrSaveSetPoster.WithParent(err)
	}
	defer dbConn.Release()

	saved, err := set.SavePoster(ctx, dbConn, params.SetId.String(), user, set.WritePoster{
		MediaType: string(mediaType),
		Content:   content,
	})
	if err != nil {
		var invalid *set.ErrInvalidSetPoster
		if errors.As(err, &invalid) {
			return nil, ErrInvalidSetPoster.
				WithAdditionalData("reason", invalid.Reason).
				WithParent(err)
		}
		switch {
		case errors.Is(err, set.ErrSetNotFound):
			return nil, ErrSetNotFound
		case errors.Is(err, set.ErrNotSetOwner):
			return nil, ErrNotSetOwner
		}
		return nil, ErrSaveSetPoster.WithParent(err)
	}

	poster := mapPosterToApi(saved)
	return &poster.Value, nil
}

// DeleteSetPoster takes the poster of a set down.
func (h *Handler) DeleteSetPoster(
	ctx context.Context,
	params api.DeleteSetPosterParams,
) (api.DeleteSetPosterRes, error) {
	user, err := callerOf(ctx)
	if err != nil {
		return nil, err
	}

	dbConn, err := h.db.Provide(ctx)
	if err != nil {
		return nil, ErrDeleteSetPoster.WithParent(err)
	}
	defer dbConn.Release()

	err = set.DeletePoster(ctx, dbConn, params.SetId.String(), user)
	switch {
	case errors.Is(err, set.ErrSetNotFound):
		return nil, ErrSetNotFound
	case errors.Is(err, set.ErrNotSetOwner):
		return nil, ErrNotSetOwner
	case err != nil:
		return nil, ErrDeleteSetPoster.WithParent(err)
	}

	return &api.DeleteSetPosterNoContent{}, nil
}

// mapPosterToApi is what a set says about its poster, which is null for a set
// that has none.
func mapPosterToApi(poster *set.Poster) api.NilSetPoster {
	if poster == nil {
		return api.NilSetPoster{Null: true}
	}
	return api.NewNilSetPoster(api.SetPoster{
		MediaType: api.SetPosterMediaType(poster.MediaType),
		Width:     poster.Width,
		Height:    poster.Height,
		Digest:    poster.Digest,
	})
}

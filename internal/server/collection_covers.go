package server

import (
	"bytes"
	"context"
	"errors"
	"io"
	"net/http"

	"score/internal/api"
	"score/internal/collection"
)

// GetCollectionCover hands over the cover art of a collection, as the image it
// was uploaded as. Whoever can read the collection can read its cover.
func (h *Handler) GetCollectionCover(
	ctx context.Context,
	params api.GetCollectionCoverParams,
) (api.GetCollectionCoverRes, error) {
	user, err := collectionCallerOf(ctx)
	if err != nil {
		return nil, err
	}

	dbConn, err := h.db.Provide(ctx)
	if err != nil {
		return nil, ErrGetCollectionCover.WithParent(err)
	}
	defer dbConn.Release()

	mediaType, content, err := collection.GetCover(ctx, dbConn, params.CollectionId.String(), user)
	switch {
	case errors.Is(err, collection.ErrCollectionNotFound):
		return nil, ErrCollectionNotFound
	case errors.Is(err, collection.ErrCollectionCoverNotFound):
		return nil, ErrCollectionCoverNotFound
	case err != nil:
		return nil, ErrGetCollectionCover.WithParent(err)
	}

	switch mediaType {
	case collection.CoverPNG:
		return &api.GetCollectionCoverOKImagePNG{Data: bytes.NewReader(content)}, nil
	case collection.CoverJPEG:
		return &api.GetCollectionCoverOKImageJpeg{Data: bytes.NewReader(content)}, nil
	default:
		// The table only takes the two above; anything else got in some other
		// way, and is not something to serve under a media type it is not.
		return nil, ErrGetCollectionCover.WithAdditionalData("mediaType", mediaType)
	}
}

// PutCollectionCover gives a collection cover art, or replaces the cover it
// has, and hands the collection back as it now reads — with the digest of the
// new cover in it, which is what the client keeps the image under.
//
// A cover is read whole before it is stored, so it is read up to the largest
// one the server keeps and no further: one that is larger is answered as too
// large without the rest of it being read.
func (h *Handler) PutCollectionCover(
	ctx context.Context,
	req api.PutCollectionCoverReq,
	params api.PutCollectionCoverParams,
) (api.PutCollectionCoverRes, error) {
	user, err := collectionCallerOf(ctx)
	if err != nil {
		return nil, err
	}

	var (
		mediaType string
		image     io.Reader
	)
	switch body := req.(type) {
	case *api.PutCollectionCoverReqImagePNG:
		mediaType, image = collection.CoverPNG, body.Data
	case *api.PutCollectionCoverReqImageJpeg:
		mediaType, image = collection.CoverJPEG, body.Data
	default:
		return nil, ErrUnsupportedMediaType
	}

	content, err := io.ReadAll(io.LimitReader(image, collection.MaxCoverBytes+1))
	if err != nil {
		var tooLarge *http.MaxBytesError
		if errors.As(err, &tooLarge) {
			return nil, ErrRequestBodyTooLarge.
				WithAdditionalData("maxBytes", tooLarge.Limit).
				WithParent(err)
		}
		return nil, ErrReadRequestBody.WithParent(err)
	}
	if len(content) > collection.MaxCoverBytes {
		return nil, ErrRequestBodyTooLarge.
			WithAdditionalData("maxBytes", collection.MaxCoverBytes)
	}

	dbConn, err := h.db.Provide(ctx)
	if err != nil {
		return nil, ErrSaveCollectionCover.WithParent(err)
	}
	defer dbConn.Release()

	collectionId := params.CollectionId.String()
	err = collection.SaveCover(ctx, dbConn, collectionId, user, mediaType, content)
	var invalid *collection.ErrInvalidCollectionCover
	switch {
	case errors.As(err, &invalid):
		return nil, ErrInvalidCollectionCover.
			WithAdditionalData("reason", invalid.Reason).
			WithParent(err)
	case errors.Is(err, collection.ErrCollectionNotFound):
		return nil, ErrCollectionNotFound
	case errors.Is(err, collection.ErrNotCollectionOwner):
		return nil, ErrNotCollectionOwner
	case err != nil:
		return nil, ErrSaveCollectionCover.WithParent(err)
	}

	saved, err := collection.Get(ctx, dbConn, collectionId, user)
	if err != nil {
		return nil, ErrSaveCollectionCover.WithParent(err)
	}
	return mapCollectionToApi(saved)
}

// DeleteCollectionCover takes the cover art off a collection and hands the
// collection back as it now reads, without one.
func (h *Handler) DeleteCollectionCover(
	ctx context.Context,
	params api.DeleteCollectionCoverParams,
) (api.DeleteCollectionCoverRes, error) {
	user, err := collectionCallerOf(ctx)
	if err != nil {
		return nil, err
	}

	dbConn, err := h.db.Provide(ctx)
	if err != nil {
		return nil, ErrDeleteCollectionCover.WithParent(err)
	}
	defer dbConn.Release()

	collectionId := params.CollectionId.String()
	err = collection.DeleteCover(ctx, dbConn, collectionId, user)
	switch {
	case errors.Is(err, collection.ErrCollectionNotFound):
		return nil, ErrCollectionNotFound
	case errors.Is(err, collection.ErrNotCollectionOwner):
		return nil, ErrNotCollectionOwner
	case err != nil:
		return nil, ErrDeleteCollectionCover.WithParent(err)
	}

	saved, err := collection.Get(ctx, dbConn, collectionId, user)
	if err != nil {
		return nil, ErrDeleteCollectionCover.WithParent(err)
	}
	return mapCollectionToApi(saved)
}

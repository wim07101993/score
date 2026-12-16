package server

import (
	"bytes"
	"context"
	"errors"
	"io"
	"net/http"
	"strconv"
	"strings"

	"score/internal/api"
	"score/internal/collection"
)

// GetCollectionCover hands over the cover art of a collection, as the image it
// was uploaded as and tagged with its digest. Whoever can read the collection
// can read its cover.
//
// A caller that already has the cover says so in If-None-Match, and is told
// 304 rather than sent it again: what a device checks after a sync is whether
// its copy is still the one, and an image is a lot to send to say yes.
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

	cover, err := collection.GetCover(ctx, dbConn, params.CollectionId.String(), user)
	switch {
	case errors.Is(err, collection.ErrCollectionNotFound):
		return nil, ErrCollectionNotFound
	case errors.Is(err, collection.ErrCollectionCoverNotFound):
		return nil, ErrCollectionCoverNotFound
	case err != nil:
		return nil, ErrGetCollectionCover.WithParent(err)
	}

	etag := strconv.Quote(cover.Digest)
	if ifNoneMatch, ok := params.IfNoneMatch.Get(); ok && ifNoneMatchNames(ifNoneMatch, etag) {
		return &api.GetCollectionCoverNotModified{ETag: etag}, nil
	}

	// ogen gives the two media types one type for the headers they share, and
	// names it, and the body inside it, after whichever media type it happens
	// to meet first, which is not the same from one generation to the next. So
	// neither is named here: the answer is made by the type the media type is
	// answered with, and its body filled in through the field it has either way.
	switch cover.MediaType {
	case collection.CoverPNG:
		answer := &api.GetCollectionCoverImagePNGOK{ETag: etag}
		answer.Response.Data = bytes.NewReader(cover.Content)
		return answer, nil
	case collection.CoverJPEG:
		answer := &api.GetCollectionCoverImageJpegOK{ETag: etag}
		answer.Response.Data = bytes.NewReader(cover.Content)
		return answer, nil
	default:
		// The table only takes the two above; anything else got in some other
		// way, and is not something to serve under a media type it is not.
		return nil, ErrGetCollectionCover.WithAdditionalData("mediaType", cover.MediaType)
	}
}

// ifNoneMatchNames answers whether an If-None-Match header names the given
// tag, the way RFC 9110 compares them for it: weakly, so that a tag a proxy
// marked weak on the way still counts, and `*` for whatever is there.
func ifNoneMatchNames(header string, etag string) bool {
	for _, candidate := range strings.Split(header, ",") {
		candidate = strings.TrimPrefix(strings.TrimSpace(candidate), "W/")
		if candidate == "*" || candidate == etag {
			return true
		}
	}
	return false
}

// PutCollectionCover gives a collection cover art, or replaces the cover it
// has, and answers the tag it is served under from now on, which is what the
// client that uploaded it keeps its copy under.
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

	digest, err := collection.SaveCover(ctx, dbConn, params.CollectionId.String(), user, mediaType, content)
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

	return &api.PutCollectionCoverNoContent{ETag: strconv.Quote(digest)}, nil
}

// DeleteCollectionCover takes the cover art off a collection. One that has no
// cover is answered the same way: it has none, which is what was asked for.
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

	err = collection.DeleteCover(ctx, dbConn, params.CollectionId.String(), user)
	switch {
	case errors.Is(err, collection.ErrCollectionNotFound):
		return nil, ErrCollectionNotFound
	case errors.Is(err, collection.ErrNotCollectionOwner):
		return nil, ErrNotCollectionOwner
	case err != nil:
		return nil, ErrDeleteCollectionCover.WithParent(err)
	}

	return &api.DeleteCollectionCoverNoContent{}, nil
}

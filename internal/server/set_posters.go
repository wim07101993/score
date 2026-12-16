package server

import (
	"bytes"
	"context"
	"errors"
	"io"
	"net/http"
	"strings"

	"score/internal/api"
	"score/internal/set"
)

// GetSetPoster hands over the picture a set's poster is, in the media type it
// was uploaded in and with its digest as its entity tag, to anyone who can read
// the set.
//
// The set says only whether it has a poster, so a client that kept the picture
// asks again whenever the set changed, with the tag it was given. While that is
// still the poster it is answered 304 and nothing else, and the picture is not
// even read out of the database.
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

	posterLookupFailed := func(err error) error {
		switch {
		case errors.Is(err, set.ErrSetNotFound):
			return ErrSetNotFound
		case errors.Is(err, set.ErrSetPosterNotFound):
			return ErrSetPosterNotFound
		}
		return ErrGetSetPoster.WithParent(err)
	}

	if ifNoneMatch, asked := params.IfNoneMatch.Get(); asked {
		digest, err := set.GetPosterDigest(ctx, dbConn, params.SetId.String(), user)
		if err != nil {
			return nil, posterLookupFailed(err)
		}
		if entityTagIsAmong(digest, ifNoneMatch) {
			return &api.GetSetPosterNotModified{ETag: entityTagOf(digest)}, nil
		}
	}

	poster, err := set.GetPoster(ctx, dbConn, params.SetId.String(), user)
	if err != nil {
		return nil, posterLookupFailed(err)
	}

	// The three are one type underneath, the picture and its tag; which of
	// them it is decides the Content-Type it is answered with. ogen names that
	// one type, and the body inside it, after whichever media type it happens
	// to meet first, which is not the same from one generation to the next, so
	// neither is named here: each answer is made by its own type, and its body
	// filled in through the field it has either way.
	etag := entityTagOf(poster.Digest)
	switch poster.MediaType {
	case set.PosterMediaTypeJpeg:
		answer := &api.GetSetPosterImageJpegOK{ETag: etag}
		answer.Response.Data = bytes.NewReader(poster.Content)
		return answer, nil
	case set.PosterMediaTypePng:
		answer := &api.GetSetPosterImagePNGOK{ETag: etag}
		answer.Response.Data = bytes.NewReader(poster.Content)
		return answer, nil
	case set.PosterMediaTypeWebp:
		answer := &api.GetSetPosterImageWEBPOK{ETag: etag}
		answer.Response.Data = bytes.NewReader(poster.Content)
		return answer, nil
	default:
		// Nothing is stored that was not one of the three, so a fourth is a
		// fault here rather than anything the caller can act on.
		return nil, ErrGetSetPoster.WithAdditionalData("mediaType", poster.MediaType)
	}
}

// PutSetPoster puts up a poster for a set, or replaces it, and answers with
// nothing but the entity tag the picture is now known by.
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
		mediaType string
		picture   io.Reader
	)
	switch body := req.(type) {
	case *api.PutSetPosterReqImageJpeg:
		mediaType, picture = set.PosterMediaTypeJpeg, body.Data
	case *api.PutSetPosterReqImagePNG:
		mediaType, picture = set.PosterMediaTypePng, body.Data
	case *api.PutSetPosterReqImageWEBP:
		mediaType, picture = set.PosterMediaTypeWebp, body.Data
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

	digest, err := set.SavePoster(ctx, dbConn, params.SetId.String(), user, set.WritePoster{
		MediaType: mediaType,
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

	return &api.PutSetPosterNoContent{ETag: entityTagOf(digest)}, nil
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

// entityTagOf is the entity tag of a poster with the given digest, which is
// the digest, quoted, as RFC 9110 writes a strong tag.
func entityTagOf(digest string) string {
	return `"` + digest + `"`
}

// entityTagIsAmong answers whether an If-None-Match header names the poster
// with the given digest: `*`, which is any poster at all, or a list of tags one
// of which is its own. A weak tag is compared as the strong one it is weak
// for, which is the comparison RFC 9110 asks of If-None-Match.
func entityTagIsAmong(digest string, ifNoneMatch string) bool {
	for _, tag := range strings.Split(ifNoneMatch, ",") {
		tag = strings.TrimPrefix(strings.TrimSpace(tag), "W/")
		if tag == "*" || tag == entityTagOf(digest) {
			return true
		}
	}
	return false
}

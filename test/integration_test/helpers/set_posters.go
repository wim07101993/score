package helpers

import (
	"bytes"
	"encoding/base64"
	"image"
	"image/color"
	"image/jpeg"
	"image/png"
	"io"
	"testing"

	"score/internal/api"

	"github.com/google/uuid"
	"github.com/stretchr/testify/require"
)

// PosterPng is a picture of the given size, as a PNG. Two pictures of the same
// size are the same picture, byte for byte.
func PosterPng(t *testing.T, width, height int) []byte {
	t.Helper()

	var out bytes.Buffer
	require.NoError(t, png.Encode(&out, aPicture(width, height)), "failed to draw a png")
	return out.Bytes()
}

// PosterJpeg is a picture of the given size, as a JPEG.
func PosterJpeg(t *testing.T, width, height int) []byte {
	t.Helper()

	var out bytes.Buffer
	require.NoError(t, jpeg.Encode(&out, aPicture(width, height), nil), "failed to draw a jpeg")
	return out.Bytes()
}

// PosterWebp is a WebP of 2 by 3 pixels. There is no WebP encoder in Go, so it
// is one made elsewhere and written down here.
func PosterWebp(t *testing.T) []byte {
	t.Helper()

	picture, err := base64.StdEncoding.DecodeString(
		"UklGRh4AAABXRUJQVlA4TBEAAAAvAYAAAAdQjyLXo/+BiOh/AAA=")
	require.NoError(t, err, "failed to read the webp")
	return picture
}

func aPicture(width, height int) image.Image {
	picture := image.NewRGBA(image.Rect(0, 0, width, height))
	fill := color.RGBA{R: uint8(width), G: uint8(height), B: 0x80, A: 0xff}
	for x := range width {
		for y := range height {
			picture.Set(x, y, fill)
		}
	}
	return picture
}

// PngPoster is a picture as the API reads a PNG poster.
func PngPoster(picture []byte) *api.PutSetPosterReqImagePNG {
	return &api.PutSetPosterReqImagePNG{Data: bytes.NewReader(picture)}
}

// MustPutPoster puts up a PNG poster the test expects to be accepted, and
// answers the entity tag it was given.
func MustPutPoster(t *testing.T, client *ApiClient, setId uuid.UUID, picture []byte) string {
	t.Helper()

	res, err := client.PutSetPoster(t.Context(), PngPoster(picture), api.PutSetPosterParams{SetId: setId})
	require.NoErrorf(t, err, "failed to put up the poster of set %s", setId)

	saved, ok := res.(*api.PutSetPosterNoContent)
	require.Truef(t, ok, "failed to put up the poster of set %s: %#v", setId, res)
	return saved.ETag
}

// FetchedPoster is a poster as GET /sets/{setId}/poster answered it.
type FetchedPoster struct {
	Content   []byte
	MediaType string
	ETag      string
}

// MustGetPoster fetches the picture of a poster the test expects to be there.
func MustGetPoster(t *testing.T, client *ApiClient, setId uuid.UUID) FetchedPoster {
	t.Helper()

	res, err := client.GetSetPoster(t.Context(), api.GetSetPosterParams{SetId: setId})
	require.NoErrorf(t, err, "failed to fetch the poster of set %s", setId)

	// The three answers are one type underneath, but ogen names it after
	// whichever media type it meets first, which changes from one generation
	// to the next; so it is not named here, and each answer is read through
	// the fields it has either way.
	var (
		body      io.Reader
		etag      string
		mediaType string
	)
	switch found := res.(type) {
	case *api.GetSetPosterImageJpegOK:
		body, etag, mediaType = found.Response.Data, found.ETag, "image/jpeg"
	case *api.GetSetPosterImagePNGOK:
		body, etag, mediaType = found.Response.Data, found.ETag, "image/png"
	case *api.GetSetPosterImageWEBPOK:
		body, etag, mediaType = found.Response.Data, found.ETag, "image/webp"
	default:
		require.Failf(t, "no poster", "expected the poster of set %s, got %#v", setId, res)
	}

	content, err := io.ReadAll(body)
	require.NoError(t, err, "failed to read the poster")
	return FetchedPoster{Content: content, MediaType: mediaType, ETag: etag}
}

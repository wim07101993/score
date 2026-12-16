package helpers

import (
	"bytes"
	"crypto/sha256"
	"encoding/hex"
	"image"
	"image/color"
	"image/jpeg"
	"image/png"
	"io"
	"strconv"
	"testing"

	"score/internal/api"

	"github.com/google/uuid"
	"github.com/stretchr/testify/require"
)

// APng is a PNG of the given size, one colour all over. Which colour is the
// test's to say, so that two covers of the same size are still two images.
func APng(t *testing.T, width, height int, fill color.Color) []byte {
	t.Helper()

	var encoded bytes.Buffer
	require.NoError(t, png.Encode(&encoded, aFilledImage(width, height, fill)))
	return encoded.Bytes()
}

// AJpeg is a JPEG of the given size, one colour all over.
func AJpeg(t *testing.T, width, height int, fill color.Color) []byte {
	t.Helper()

	var encoded bytes.Buffer
	require.NoError(t, jpeg.Encode(&encoded, aFilledImage(width, height, fill), nil))
	return encoded.Bytes()
}

func aFilledImage(width, height int, fill color.Color) image.Image {
	img := image.NewRGBA(image.Rect(0, 0, width, height))
	for y := range height {
		for x := range width {
			img.Set(x, y, fill)
		}
	}
	return img
}

// ETagOf is the tag a cover is served under: the SHA-256 of the image, in
// lower-case hex, in quotes.
func ETagOf(content []byte) string {
	sum := sha256.Sum256(content)
	return strconv.Quote(hex.EncodeToString(sum[:]))
}

// PngCover is an image as the API reads a PNG cover.
func PngCover(content []byte) *api.PutCollectionCoverReqImagePNG {
	return &api.PutCollectionCoverReqImagePNG{Data: bytes.NewReader(content)}
}

// JpegCover is an image as the API reads a JPEG cover.
func JpegCover(content []byte) *api.PutCollectionCoverReqImageJpeg {
	return &api.PutCollectionCoverReqImageJpeg{Data: bytes.NewReader(content)}
}

// MustPutCollectionCover gives a collection a cover the test expects to be
// accepted, and answers the tag it is now served under.
func MustPutCollectionCover(
	t *testing.T,
	client *ApiClient,
	collectionId uuid.UUID,
	cover api.PutCollectionCoverReq,
) (etag string) {
	t.Helper()

	res, err := client.PutCollectionCover(t.Context(), cover,
		api.PutCollectionCoverParams{CollectionId: collectionId})
	require.NoErrorf(t, err, "failed to put the cover of collection %s", collectionId)

	stored, ok := res.(*api.PutCollectionCoverNoContent)
	require.Truef(t, ok, "failed to put the cover of collection %s: %#v", collectionId, res)
	return stored.ETag
}

// ServedCover is a cover as it came back: the image, the media type it was
// served as and the tag it was served under.
type ServedCover struct {
	Content   []byte
	MediaType string
	ETag      string
}

// MustGetCollectionCover fetches the cover of a collection the test expects
// to have one the caller can read.
func MustGetCollectionCover(
	t *testing.T,
	client *ApiClient,
	collectionId uuid.UUID,
) ServedCover {
	t.Helper()

	res, err := client.GetCollectionCover(t.Context(),
		api.GetCollectionCoverParams{CollectionId: collectionId})
	require.NoErrorf(t, err, "failed to fetch the cover of collection %s", collectionId)

	var (
		served ServedCover
		body   io.Reader
	)
	switch cover := res.(type) {
	case *api.GetCollectionCoverOKImagePNGHeaders:
		body, served.MediaType, served.ETag = cover.Response.Data, "image/png", cover.ETag
	case *api.GetCollectionCoverOKImageJpegHeaders:
		body, served.MediaType, served.ETag = cover.Response.Data, "image/jpeg", cover.ETag
	default:
		require.Failf(t, "expected a cover", "collection %s: %#v", collectionId, res)
	}

	served.Content, err = io.ReadAll(body)
	require.NoError(t, err, "failed to read the cover")
	return served
}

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

// DigestOf is the digest a cover is listed under: the SHA-256 of the image, in
// lower-case hex.
func DigestOf(content []byte) string {
	sum := sha256.Sum256(content)
	return hex.EncodeToString(sum[:])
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
// accepted, and answers the collection as it then reads.
func MustPutCollectionCover(
	t *testing.T,
	client *ApiClient,
	collectionId uuid.UUID,
	cover api.PutCollectionCoverReq,
) *api.Collection {
	t.Helper()

	res, err := client.PutCollectionCover(t.Context(), cover,
		api.PutCollectionCoverParams{CollectionId: collectionId})
	require.NoErrorf(t, err, "failed to put the cover of collection %s", collectionId)

	saved, ok := res.(*api.Collection)
	require.Truef(t, ok, "failed to put the cover of collection %s: %#v", collectionId, res)
	return saved
}

// MustGetCollectionCover fetches the cover of a collection the test expects
// to have one the caller can read, and answers the image and the media type it
// came back as.
func MustGetCollectionCover(
	t *testing.T,
	client *ApiClient,
	collectionId uuid.UUID,
) (content []byte, mediaType string) {
	t.Helper()

	res, err := client.GetCollectionCover(t.Context(),
		api.GetCollectionCoverParams{CollectionId: collectionId})
	require.NoErrorf(t, err, "failed to fetch the cover of collection %s", collectionId)

	var body io.Reader
	switch cover := res.(type) {
	case *api.GetCollectionCoverOKImagePNG:
		body, mediaType = cover.Data, "image/png"
	case *api.GetCollectionCoverOKImageJpeg:
		body, mediaType = cover.Data, "image/jpeg"
	default:
		require.Failf(t, "expected a cover", "collection %s: %#v", collectionId, res)
	}

	content, err = io.ReadAll(body)
	require.NoError(t, err, "failed to read the cover")
	return content, mediaType
}

package server

import (
	"context"
	"mime"
	"net/http"
)

type contentTypeKey struct{}

// KeepContentTypeInContext puts the Content-Type the request was sent with
// into its context, where NewError can read it.
//
// The API decodes a body by its media type, and a body sent without one, or
// with one that cannot be read, fails there as a request it could not decode.
// That is a body of an unsupported media type, 415, not a malformed request,
// 400; but the API hands such a failure to NewError with nothing but the
// context of the request, not the request itself. It is asked there rather
// than refused up front, so that whatever is wrong with the request before its
// body is read, such as an id that is not one, is still what it is refused
// for.
func KeepContentTypeInContext(handler http.Handler) http.HandlerFunc {
	return func(res http.ResponseWriter, req *http.Request) {
		ctx := context.WithValue(req.Context(), contentTypeKey{}, req.Header.Get("Content-Type"))
		handler.ServeHTTP(res, req.WithContext(ctx))
	}
}

// hasParsableMediaType answers whether the request whose context this is was
// sent with a media type that can be read.
func hasParsableMediaType(ctx context.Context) bool {
	contentType, _ := ctx.Value(contentTypeKey{}).(string)
	_, _, err := mime.ParseMediaType(contentType)
	return err == nil
}

package server

import (
	"context"
	"errors"
	"net/http"
	"score/internal/api"
	"score/internal/logging"

	"github.com/ogen-go/ogen/ogenerrors"
	slogctx "github.com/veqryn/slog-context"
)

func ErrorHandler(ctx context.Context, w http.ResponseWriter, req *http.Request, err error) {
	// The caller is gone, so this is not a failure of the server, and there is
	// nobody to answer.
	if ctx.Err() != nil {
		slogctx.Info(ctx, "the request was cancelled", slogctx.Err(err))
		return
	}

	pderr := withInstance(ctx, errToProblemDetails(err))

	pderr.Log(ctx)

	data, err := new(pderr.ProblemDetails(ctx)).MarshalJSON()
	if err != nil {
		slogctx.Error(ctx, "failed to marshal error response", slogctx.Err(err))
		http.Error(w, http.StatusText(http.StatusInternalServerError), http.StatusInternalServerError)
		return
	}

	w.Header().Set("Content-Type", "application/problem+json")
	w.WriteHeader(pderr.Status)
	if _, err = w.Write(data); err != nil {
		slogctx.Error(ctx, "failed to write error response", slogctx.Err(err))
	}
}

func errToProblemDetails(err error) api.ProblemDetailsError {
	var problemDetailsErr api.ProblemDetailsError
	if errors.As(err, &problemDetailsErr) {
		return problemDetailsErr
	}

	var ogenErr ogenerrors.Error
	if errors.As(err, &ogenErr) {
		return ogenErrToProblemDetails(ogenErr)
	}

	return ErrUnknown.WithParent(err)
}

func ogenErrToProblemDetails(err ogenerrors.Error) api.ProblemDetailsError {
	status := ogenerrors.ErrorCode(err)
	if status < http.StatusInternalServerError {
		return api.NewProblemDetailsError(status, errorCodeOfStatus(status), err.Error()).
			WithParent(err)
	}

	return ErrUnknown.WithParent(err)
}

func errorCodeOfStatus(status int) api.ProblemDetailsErrorCode {
	switch status {
	case http.StatusUnauthorized:
		return api.ProblemDetailsErrorCodeInvalidCredentials
	case http.StatusForbidden:
		return api.ProblemDetailsErrorCodeMissingRole
	case http.StatusNotFound:
		return api.ProblemDetailsErrorCodeEndpointNotFound
	case http.StatusMethodNotAllowed:
		return api.ProblemDetailsErrorCodeMethodNotAllowed
	case http.StatusUnsupportedMediaType:
		return api.ProblemDetailsErrorCodeUnsupportedMediaType
	default:
		return api.ProblemDetailsErrorCodeInvalidRequest
	}
}

func withInstance(ctx context.Context, pderr api.ProblemDetailsError) api.ProblemDetailsError {
	correlationId, ok := logging.CorrelationIdFromContext(ctx)
	if !ok {
		return pderr
	}
	pderr.Instance = "urn:uuid:" + correlationId
	return pderr
}

func NotFound(w http.ResponseWriter, req *http.Request) {
	ErrorHandler(req.Context(), w, req, ErrEndpointNotFound)
}

func MethodNotAllowed(w http.ResponseWriter, req *http.Request, allowed string) {
	w.Header().Set("Allow", allowed)
	ErrorHandler(req.Context(), w, req, ErrMethodNotAllowed)
}

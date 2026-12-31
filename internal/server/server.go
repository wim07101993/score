package server

import (
	"context"
	"errors"
	"fmt"
	"net/http"
	"score/internal/api"
	"score/internal/score"
	"score/internal/sound"
	"score/internal/storage"
	"time"

	"github.com/ogen-go/ogen/ogenerrors"
)

type Config struct {
	Port                int
	MaxRequestBodyBytes int64
	// SoundsDirectory is where the sounds playback plays with are.
	SoundsDirectory string
}

const (
	readHeaderTimeout = 10 * time.Second
	readTimeout       = 60 * time.Second
	// writeTimeout is how long a client may take over one piece of an answer,
	// see extendWriteDeadline.
	writeTimeout = 120 * time.Second
	idleTimeout  = 120 * time.Second
)

func NewHttpServer(config Config, handler http.Handler) *http.Server {
	return &http.Server{
		Addr:              fmt.Sprintf(":%d", config.Port),
		Handler:           extendWriteDeadline(writeTimeout, handler),
		ReadHeaderTimeout: readHeaderTimeout,
		ReadTimeout:       readTimeout,
		WriteTimeout:      writeTimeout,
		IdleTimeout:       idleTimeout,
	}
}

type Handler struct {
	db           storage.DBConnProvider
	recalculator *score.Recalculator
	sounds       *sound.Library
}

var _ api.Handler = (*Handler)(nil)

func New(db storage.DBConnProvider, recalculator *score.Recalculator, sounds *sound.Library) *Handler {
	return &Handler{
		db:           db,
		recalculator: recalculator,
		sounds:       sounds,
	}
}

// NewError is what the API answers a failure with, whether one of the
// handlers returned it or the API could not get as far as calling one.
//
// A body the API could not decode because it was sent without a media type
// that can be read is answered as one of an unsupported media type; see
// KeepContentTypeInContext.
func (h *Handler) NewError(ctx context.Context, err error) *api.XxxUnknownErrorStatusCode {
	problem := errToProblemDetails(err)
	var decodeErr *ogenerrors.DecodeRequestError
	if errors.As(err, &decodeErr) && !hasParsableMediaType(ctx) {
		problem = ErrUnsupportedMediaType.WithParent(err)
	}
	problemDetails := withInstance(ctx, problem)

	problemDetails.Log(ctx)

	return &api.XxxUnknownErrorStatusCode{
		StatusCode: problemDetails.Status,
		Response:   problemDetails.ProblemDetails(ctx),
	}
}

package server

import (
	"bytes"
	"context"
	"errors"
	"log/slog"
	"net/http"
	"net/http/httptest"
	"testing"

	"github.com/stretchr/testify/assert"
	slogctx "github.com/veqryn/slog-context"
)

func TestACancelledRequestIsNotAnErrorOfTheServer(t *testing.T) {
	var log bytes.Buffer
	ctx, cancel := context.WithCancel(slogctx.NewCtx(t.Context(), slog.New(slog.NewTextHandler(&log, nil))))
	req := httptest.NewRequestWithContext(ctx, http.MethodGet, "/", nil)
	cancel()

	res := httptest.NewRecorder()
	ErrorHandler(ctx, res, req, errors.New("connection reset by peer"))

	assert.Empty(t, res.Body.String())
	assert.Contains(t, log.String(), "level=INFO")
	assert.NotContains(t, log.String(), "level=ERROR")
}

func TestAFailureIsAnswered(t *testing.T) {
	req := httptest.NewRequestWithContext(t.Context(), http.MethodGet, "/", nil)

	res := httptest.NewRecorder()
	ErrorHandler(t.Context(), res, req, errors.New("the disk is broken"))

	assert.Equal(t, http.StatusInternalServerError, res.Code)
	assert.Contains(t, res.Body.String(), "internal_error")
}

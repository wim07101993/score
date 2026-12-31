package logging

import (
	"bytes"
	"log/slog"
	"net/http"
	"net/http/httptest"
	"testing"

	"github.com/ogen-go/ogen/middleware"
	"github.com/stretchr/testify/assert"
	"github.com/stretchr/testify/require"
	slogctx "github.com/veqryn/slog-context"
)

func TestTheLogSaysWhichOperationARequestWas(t *testing.T) {
	handler := Wrap(http.HandlerFunc(func(_ http.ResponseWriter, req *http.Request) {
		_, err := AddOperationIdToContext()(
			middleware.Request{Context: req.Context(), OperationID: "getScore"},
			func(middleware.Request) (middleware.Response, error) { return middleware.Response{}, nil },
		)
		require.NoError(t, err)
	}))

	var log bytes.Buffer
	ctx := slogctx.NewCtx(t.Context(), slog.New(slog.NewTextHandler(&log, nil)))
	handler.ServeHTTP(httptest.NewRecorder(), httptest.NewRequestWithContext(ctx, http.MethodGet, "/", nil))

	assert.Contains(t, log.String(), "operation_id=getScore")
}

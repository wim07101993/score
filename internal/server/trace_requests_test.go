package server

import (
	"bytes"
	"context"
	"log/slog"
	"net/http"
	"net/http/httptest"
	"testing"

	"score/internal/api"
	"score/internal/logging"
	"score/internal/telemetry"

	"github.com/google/uuid"
	"github.com/ogen-go/ogen/otelogen"
	"github.com/stretchr/testify/assert"
	"github.com/stretchr/testify/require"
	slogctx "github.com/veqryn/slog-context"
	"go.opentelemetry.io/otel"
	"go.opentelemetry.io/otel/propagation"
	sdktrace "go.opentelemetry.io/otel/sdk/trace"
	"go.opentelemetry.io/otel/sdk/trace/tracetest"
)

type anyoneMay struct{}

func (anyoneMay) HandleOAuth2(ctx context.Context, _ api.OperationName, _ api.OAuth2) (context.Context, error) {
	return ctx, nil
}

func TestRequestsAreTraced(t *testing.T) {
	spans := tracetest.NewSpanRecorder()
	previousProvider, previousPropagator := otel.GetTracerProvider(), otel.GetTextMapPropagator()
	otel.SetTracerProvider(sdktrace.NewTracerProvider(sdktrace.WithSpanProcessor(spans)))
	otel.SetTextMapPropagator(propagation.TraceContext{})
	t.Cleanup(func() {
		otel.SetTracerProvider(previousProvider)
		otel.SetTextMapPropagator(previousPropagator)
	})

	apiServer, err := api.NewServer(api.UnimplementedHandler{}, anyoneMay{},
		api.WithTracerProvider(telemetry.CurrentSpanTracerProvider{}))
	require.NoError(t, err)
	handler := SetRequestPattern(apiServer, TraceRequests(logging.Wrap(apiServer)))

	const traceId = "4bf92f3577b34da6a3ce929d0e0e4736"
	var log bytes.Buffer
	ctx := slogctx.NewCtx(t.Context(), slog.New(slog.NewTextHandler(&log, nil)))
	req := httptest.NewRequestWithContext(ctx, http.MethodGet, "/scores/"+uuid.NewString(), nil)
	req.Header.Set("Authorization", "Bearer token")
	req.Header.Set("traceparent", "00-"+traceId+"-00f067aa0ba902b7-01")
	handler.ServeHTTP(httptest.NewRecorder(), req)
	handler.ServeHTTP(httptest.NewRecorder(), httptest.NewRequestWithContext(ctx, http.MethodGet, "/healthz", nil))

	require.Len(t, spans.Ended(), 1, "the request is traced, the health check is not")
	span := spans.Ended()[0]
	assert.Equal(t, "GET /scores/{scoreId}", span.Name())
	assert.Equal(t, traceId, span.SpanContext().TraceID().String(), "the request is part of the trace of its caller")
	assert.Contains(t, span.Attributes(), otelogen.OperationID("getScore"), "the API server writes to the same span")
	assert.Contains(t, log.String(), "trace_id="+traceId)
}

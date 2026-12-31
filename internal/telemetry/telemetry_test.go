package telemetry

import (
	"net/http"
	"net/http/httptest"
	"sync"
	"testing"

	"github.com/stretchr/testify/assert"
	"github.com/stretchr/testify/require"
	"go.opentelemetry.io/otel"
)

func TestShutdownSendsWhatIsStillWaiting(t *testing.T) {
	var mutex sync.Mutex
	var paths []string
	collector := httptest.NewServer(http.HandlerFunc(func(_ http.ResponseWriter, req *http.Request) {
		mutex.Lock()
		defer mutex.Unlock()
		paths = append(paths, req.URL.Path)
	}))
	defer collector.Close()

	shutdown, err := Start(t.Context(), Config{OtlpEndpoint: collector.URL + "/otlp"})
	require.NoError(t, err)

	_, span := otel.Tracer("test").Start(t.Context(), "a span")
	span.End()

	require.NoError(t, shutdown(t.Context()))
	mutex.Lock()
	defer mutex.Unlock()
	assert.Contains(t, paths, "/otlp/v1/traces")
	assert.Contains(t, paths, "/otlp/v1/metrics")
}

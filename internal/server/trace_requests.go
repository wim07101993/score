package server

import (
	"net/http"

	"go.opentelemetry.io/contrib/instrumentation/net/http/otelhttp"
)

// TraceRequests traces and measures every request but the health checks, which
// come so often that they would bury the rest.
func TraceRequests(handler http.Handler) http.Handler {
	return otelhttp.NewHandler(handler, "http request",
		otelhttp.WithFilter(func(req *http.Request) bool {
			return req.URL.Path != "/healthz"
		}))
}

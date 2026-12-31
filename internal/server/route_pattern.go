package server

import (
	"net/http"
	"net/url"

	"score/internal/api"
)

type RouteFinder interface {
	FindPath(method string, u *url.URL) (api.Route, bool)
}

// SetRequestPattern writes the route a request is for into its pattern, as
// http.ServeMux does. The API only does that once it handles the request, on a
// copy of it, which is too late for the access log and the telemetry around it.
func SetRequestPattern(routes RouteFinder, handler http.Handler) http.HandlerFunc {
	return func(res http.ResponseWriter, req *http.Request) {
		if route, ok := routes.FindPath(req.Method, req.URL); ok {
			req.Pattern = req.Method + " " + route.PathPattern()
		}
		handler.ServeHTTP(res, req)
	}
}

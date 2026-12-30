package server

import (
	"net/http"
	"time"
)

// extendWriteDeadline gives a client timeout for every piece of an answer
// rather than for the whole of it. That way a large file reaches a client on a
// slow connection, while one that no longer reads anything is still let go.
func extendWriteDeadline(timeout time.Duration, handler http.Handler) http.HandlerFunc {
	return func(res http.ResponseWriter, req *http.Request) {
		handler.ServeHTTP(&deadlineExtendingResponseWriter{
			ResponseWriter: res,
			controller:     http.NewResponseController(res),
			timeout:        timeout,
		}, req)
	}
}

const deadlinePieceBytes = 64 << 10

type deadlineExtendingResponseWriter struct {
	http.ResponseWriter
	controller *http.ResponseController
	timeout    time.Duration
}

func (w *deadlineExtendingResponseWriter) Write(b []byte) (int, error) {
	written := 0
	for {
		piece := b[written:min(written+deadlinePieceBytes, len(b))]
		if err := w.controller.SetWriteDeadline(time.Now().Add(w.timeout)); err != nil {
			return written, err
		}
		n, err := w.ResponseWriter.Write(piece)
		written += n
		if err != nil || written == len(b) {
			return written, err
		}
	}
}

// Unwrap is how http.ResponseController reaches the connection.
func (w *deadlineExtendingResponseWriter) Unwrap() http.ResponseWriter {
	return w.ResponseWriter
}

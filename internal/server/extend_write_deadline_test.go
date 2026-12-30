package server

import (
	"context"
	"io"
	"net"
	"net/http"
	"net/http/httptest"
	"testing"
	"time"

	"github.com/stretchr/testify/assert"
	"github.com/stretchr/testify/require"
)

const testWriteTimeout = 400 * time.Millisecond

// startSlowConnectionServer answers with body over a connection that holds
// next to nothing, so that the answer is written no faster than it is read.
func startSlowConnectionServer(t *testing.T, body []byte) (_ *http.Response, wrote <-chan error) {
	t.Helper()
	result := make(chan error, 1)
	server := httptest.NewUnstartedServer(extendWriteDeadline(testWriteTimeout,
		http.HandlerFunc(func(res http.ResponseWriter, _ *http.Request) {
			_, err := res.Write(body)
			result <- err
		})))
	server.Config.WriteTimeout = testWriteTimeout
	server.Config.ConnContext = func(ctx context.Context, conn net.Conn) context.Context {
		assert.NoError(t, conn.(*net.TCPConn).SetWriteBuffer(64<<10))
		return ctx
	}
	server.Start()
	t.Cleanup(server.Close)

	client := &http.Client{Transport: &http.Transport{
		DialContext: func(ctx context.Context, network, address string) (net.Conn, error) {
			conn, err := (&net.Dialer{}).DialContext(ctx, network, address)
			if err != nil {
				return nil, err
			}
			return conn, conn.(*net.TCPConn).SetReadBuffer(64 << 10)
		},
	}}
	t.Cleanup(client.CloseIdleConnections)
	res, err := client.Get(server.URL)
	require.NoError(t, err)
	t.Cleanup(func() { _ = res.Body.Close() })
	return res, result
}

func TestExtendWriteDeadline_SlowClientGetsEverything(t *testing.T) {
	body := make([]byte, 3<<20)
	res, wrote := startSlowConnectionServer(t, body)

	start := time.Now()
	received := 0
	piece := make([]byte, 64<<10)
	for {
		n, err := io.ReadFull(res.Body, piece)
		received += n
		if err != nil {
			break
		}
		time.Sleep(40 * time.Millisecond)
	}

	assert.Equal(t, len(body), received)
	assert.NoError(t, <-wrote)
	assert.Greater(t, time.Since(start), 2*testWriteTimeout, "it has to take longer than the timeout")
}

func TestExtendWriteDeadline_ClientThatStoppedReadingIsLetGo(t *testing.T) {
	_, wrote := startSlowConnectionServer(t, make([]byte, 8<<20))

	select {
	case err := <-wrote:
		assert.Error(t, err)
	case <-time.After(20 * testWriteTimeout):
		t.Fatal("the server still waits for the client")
	}
}

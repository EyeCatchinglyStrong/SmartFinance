package main

import (
	"bytes"
	"context"
	"net"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
	"time"
)

func TestHealthcheckURL(t *testing.T) {
	t.Parallel()

	cases := []struct {
		addr    string
		want    string
		wantErr bool
	}{
		{addr: ":8080", want: "http://127.0.0.1:8080/healthz"},
		{addr: "0.0.0.0:9000", want: "http://127.0.0.1:9000/healthz"},
		{addr: "127.0.0.1:1234", want: "http://127.0.0.1:1234/healthz"},
		{addr: "[::]:8081", want: "http://127.0.0.1:8081/healthz"},
		{addr: "8080", wantErr: true},
		{addr: "host:", wantErr: true},
		{addr: "host:http", wantErr: true},
		{addr: ":0", wantErr: true},
		{addr: ":70000", wantErr: true},
	}
	for _, tc := range cases {
		got, err := healthcheckURL(tc.addr)
		if tc.wantErr {
			if err == nil {
				t.Errorf("healthcheckURL(%q) = %q, want an error", tc.addr, got)
			}
			continue
		}
		if err != nil || got != tc.want {
			t.Errorf("healthcheckURL(%q) = %q, %v; want %q", tc.addr, got, err, tc.want)
		}
	}
}

func newServer(status int, delay time.Duration) *httptest.Server {
	return httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if r.URL.Path != "/healthz" {
			http.NotFound(w, r)
			return
		}
		time.Sleep(delay)
		w.WriteHeader(status)
	}))
}

func TestCheckHealth(t *testing.T) {
	t.Parallel()

	ok := newServer(http.StatusOK, 0)
	defer ok.Close()
	down := newServer(http.StatusServiceUnavailable, 0)
	defer down.Close()
	slow := newServer(http.StatusOK, 300*time.Millisecond)
	defer slow.Close()

	client := &http.Client{Timeout: 100 * time.Millisecond}
	ctx := context.Background()

	if err := checkHealth(ctx, client, ok.URL+"/healthz"); err != nil {
		t.Errorf("200 should be healthy: %v", err)
	}
	if err := checkHealth(ctx, client, down.URL+"/healthz"); err == nil {
		t.Error("503 should be unhealthy")
	}
	if err := checkHealth(ctx, client, slow.URL+"/healthz"); err == nil {
		t.Error("a response slower than the timeout should be unhealthy")
	}
}

func TestRunHealthcheckCommand(t *testing.T) {
	t.Parallel()

	srv := newServer(http.StatusOK, 0)
	defer srv.Close()
	env := func(addr string) func(string) string {
		return func(key string) string {
			if key == "HTTP_ADDR" {
				return addr
			}
			return ""
		}
	}

	var stderr bytes.Buffer
	if code := runHealthcheckCommand(env(srv.Listener.Addr().String()), &stderr); code != 0 {
		t.Fatalf("healthy server: exit %d, stderr %q", code, stderr.String())
	}
	if stderr.Len() != 0 {
		t.Errorf("success must be silent, got %q", stderr.String())
	}

	// A port with nothing listening: reserve one, then release it.
	l, err := net.Listen("tcp", "127.0.0.1:0")
	if err != nil {
		t.Fatal(err)
	}
	closedAddr := l.Addr().String()
	_ = l.Close()

	stderr.Reset()
	if code := runHealthcheckCommand(env(closedAddr), &stderr); code != 1 {
		t.Errorf("nothing listening: exit %d, want 1", code)
	}
	if !strings.Contains(stderr.String(), "healthcheck:") {
		t.Errorf("failure should explain itself on stderr, got %q", stderr.String())
	}

	stderr.Reset()
	if code := runHealthcheckCommand(env("not-an-address"), &stderr); code != 1 {
		t.Errorf("bad HTTP_ADDR: exit %d, want 1", code)
	}
}

package main

import (
	"bytes"
	"context"
	"os"
	"path/filepath"
	"strings"
	"sync/atomic"
	"testing"
	"time"
)

func TestLivenessPath(t *testing.T) {
	t.Parallel()

	custom := func(key string) string {
		if key == "WORKER_LIVENESS_FILE" {
			return "/run/worker.alive"
		}
		return ""
	}
	if got := livenessPath(custom); got != "/run/worker.alive" {
		t.Errorf("custom path = %q", got)
	}
	got := livenessPath(func(string) string { return "" })
	if filepath.Base(got) != "core-worker.alive" {
		t.Errorf("default path = %q, want a core-worker.alive file", got)
	}
}

func TestCheckLiveness(t *testing.T) {
	t.Parallel()

	path := filepath.Join(t.TempDir(), "alive")
	now := time.Now()

	if err := checkLiveness(path, now, livenessMaxAge); err == nil {
		t.Error("a missing file should be unhealthy")
	}

	if err := touchLiveness(path, now); err != nil {
		t.Fatal(err)
	}
	if err := checkLiveness(path, now.Add(5*time.Second), livenessMaxAge); err != nil {
		t.Errorf("a fresh file should be healthy: %v", err)
	}
	if err := checkLiveness(path, now.Add(livenessMaxAge+time.Second), livenessMaxAge); err == nil {
		t.Error("a stale file should be unhealthy")
	}
}

func TestRunHeartbeatRefreshesAndStops(t *testing.T) {
	t.Parallel()

	path := filepath.Join(t.TempDir(), "alive")
	ctx, cancel := context.WithCancel(context.Background())
	done := make(chan struct{})
	var errs atomic.Int32
	go func() {
		defer close(done)
		runHeartbeat(ctx, path, 10*time.Millisecond, func(error) { errs.Add(1) })
	}()

	deadline := time.Now().Add(2 * time.Second)
	for {
		if _, err := os.Stat(path); err == nil {
			break
		}
		if time.Now().After(deadline) {
			t.Fatal("heartbeat did not create the liveness file")
		}
		time.Sleep(5 * time.Millisecond)
	}

	cancel()
	select {
	case <-done:
	case <-time.After(2 * time.Second):
		t.Fatal("heartbeat did not stop after cancel")
	}
	if errs.Load() != 0 {
		t.Errorf("unexpected heartbeat errors: %d", errs.Load())
	}
}

func TestRunHeartbeatReportsErrors(t *testing.T) {
	t.Parallel()

	// The parent directory does not exist, so every touch fails.
	path := filepath.Join(t.TempDir(), "missing", "alive")
	ctx, cancel := context.WithCancel(context.Background())
	defer cancel()
	got := make(chan error, 1)
	go runHeartbeat(ctx, path, 10*time.Millisecond, func(err error) {
		select {
		case got <- err:
		default:
		}
	})
	select {
	case err := <-got:
		if err == nil {
			t.Error("expected a non-nil error")
		}
	case <-time.After(2 * time.Second):
		t.Fatal("heartbeat failure was not reported")
	}
}

func TestRunHealthcheckCommand(t *testing.T) {
	t.Parallel()

	path := filepath.Join(t.TempDir(), "alive")
	env := func(key string) string {
		if key == "WORKER_LIVENESS_FILE" {
			return path
		}
		return ""
	}

	var stderr bytes.Buffer
	if code := runHealthcheckCommand(env, &stderr); code != 1 {
		t.Errorf("no liveness file: exit %d, want 1", code)
	}
	if !strings.Contains(stderr.String(), "healthcheck:") {
		t.Errorf("failure should explain itself on stderr, got %q", stderr.String())
	}

	if err := touchLiveness(path, time.Now()); err != nil {
		t.Fatal(err)
	}
	stderr.Reset()
	if code := runHealthcheckCommand(env, &stderr); code != 0 {
		t.Errorf("fresh liveness file: exit %d, stderr %q", code, stderr.String())
	}
	if stderr.Len() != 0 {
		t.Errorf("success must be silent, got %q", stderr.String())
	}

	old := time.Now().Add(-time.Minute)
	if err := os.Chtimes(path, old, old); err != nil {
		t.Fatal(err)
	}
	stderr.Reset()
	if code := runHealthcheckCommand(env, &stderr); code != 1 {
		t.Errorf("stale liveness file: exit %d, want 1", code)
	}
}

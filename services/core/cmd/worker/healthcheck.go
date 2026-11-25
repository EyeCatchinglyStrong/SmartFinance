package main

import (
	"context"
	"fmt"
	"io"
	"os"
	"path/filepath"
	"time"
)

// The worker serves no HTTP, and `worker healthcheck` runs as a separate
// process, so liveness is a heartbeat file: the running worker refreshes its
// modification time every heartbeatInterval, and the probe passes while that
// time is newer than livenessMaxAge.
const (
	heartbeatInterval = 10 * time.Second
	livenessMaxAge    = 30 * time.Second
)

// livenessPath returns WORKER_LIVENESS_FILE, or a file in the temp directory.
func livenessPath(getenv func(string) string) string {
	if p := getenv("WORKER_LIVENESS_FILE"); p != "" {
		return p
	}
	return filepath.Join(os.TempDir(), "core-worker.alive")
}

// touchLiveness creates the file if needed and sets its modification time.
func touchLiveness(path string, now time.Time) error {
	if err := os.WriteFile(path, nil, 0o600); err != nil {
		return err
	}
	return os.Chtimes(path, now, now)
}

// checkLiveness returns nil when the file exists and is not older than maxAge.
func checkLiveness(path string, now time.Time, maxAge time.Duration) error {
	info, err := os.Stat(path)
	if err != nil {
		return fmt.Errorf("liveness file: %w", err)
	}
	if age := now.Sub(info.ModTime()); age > maxAge {
		return fmt.Errorf("liveness file is %s old, limit %s", age.Round(time.Second), maxAge)
	}
	return nil
}

// runHeartbeat refreshes the liveness file every interval until ctx ends.
func runHeartbeat(ctx context.Context, path string, interval time.Duration, onError func(error)) {
	ticker := time.NewTicker(interval)
	defer ticker.Stop()
	for {
		select {
		case <-ctx.Done():
			return
		case now := <-ticker.C:
			if err := touchLiveness(path, now); err != nil {
				onError(err)
			}
		}
	}
}

// runHealthcheckCommand implements `worker healthcheck`: silent and 0 when the
// worker is alive, otherwise one line on stderr and 1.
func runHealthcheckCommand(getenv func(string) string, stderr io.Writer) int {
	if err := checkLiveness(livenessPath(getenv), time.Now(), livenessMaxAge); err != nil {
		_, _ = fmt.Fprintln(stderr, "healthcheck:", err)
		return 1
	}
	return 0
}

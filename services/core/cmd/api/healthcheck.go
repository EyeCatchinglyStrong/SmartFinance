package main

import (
	"context"
	"fmt"
	"io"
	"net"
	"net/http"
	"strconv"
	"time"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/bootstrap"
)

// healthcheckTimeout bounds the whole probe, so a hung server cannot hold a
// container healthcheck open.
const healthcheckTimeout = 2 * time.Second

// healthcheckURL builds the probe URL from HTTP_ADDR. Only the port is used:
// the probe always goes to 127.0.0.1, because it runs inside the container.
func healthcheckURL(httpAddr string) (string, error) {
	_, port, err := net.SplitHostPort(httpAddr)
	if err != nil {
		return "", fmt.Errorf("invalid HTTP_ADDR %q: %w", httpAddr, err)
	}
	if n, convErr := strconv.Atoi(port); convErr != nil || n < 1 || n > 65535 {
		return "", fmt.Errorf("invalid port in HTTP_ADDR %q", httpAddr)
	}
	return "http://" + net.JoinHostPort("127.0.0.1", port) + "/healthz", nil
}

// checkHealth returns nil only when GET url answers 200.
func checkHealth(ctx context.Context, client *http.Client, url string) error {
	req, err := http.NewRequestWithContext(ctx, http.MethodGet, url, nil)
	if err != nil {
		return err
	}
	resp, err := client.Do(req)
	if err != nil {
		return err
	}
	defer resp.Body.Close()
	_, _ = io.Copy(io.Discard, io.LimitReader(resp.Body, 1<<16))
	if resp.StatusCode != http.StatusOK {
		return fmt.Errorf("unexpected status %d", resp.StatusCode)
	}
	return nil
}

// runHealthcheckCommand implements `api healthcheck`. It prints nothing and
// returns 0 when healthy; otherwise it prints one line to stderr and returns 1.
// It needs no database, so it works while the rest of the service is starting.
func runHealthcheckCommand(getenv func(string) string, stderr io.Writer) int {
	addr := getenv("HTTP_ADDR")
	if addr == "" {
		addr = bootstrap.DefaultHTTPAddr
	}
	url, err := healthcheckURL(addr)
	if err != nil {
		_, _ = fmt.Fprintln(stderr, "healthcheck:", err)
		return 1
	}
	ctx, cancel := context.WithTimeout(context.Background(), healthcheckTimeout)
	defer cancel()
	if err := checkHealth(ctx, &http.Client{Timeout: healthcheckTimeout}, url); err != nil {
		_, _ = fmt.Fprintln(stderr, "healthcheck:", err)
		return 1
	}
	return 0
}

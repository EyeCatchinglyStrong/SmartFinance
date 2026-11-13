//go:build integration

package integration

import (
	"errors"
	"fmt"
	"net/url"
	"os"
	"os/exec"
	"path/filepath"
	"strings"
	"testing"

	"github.com/golang-migrate/migrate/v4"
	_ "github.com/golang-migrate/migrate/v4/database/postgres"
	_ "github.com/golang-migrate/migrate/v4/source/file"
)

func findMigrationsPath(t *testing.T) string {
	candidates := []string{
		"../../migrations",
		"../migrations",
		"migrations",
		"services/core/migrations",
	}
	for _, c := range candidates {
		if stat, err := os.Stat(c); err == nil && stat.IsDir() {
			abs, err := filepath.Abs(c)
			if err == nil {
				return abs
			}
			return c
		}
	}
	t.Fatal("migrations directory not found")
	return ""
}

func dumpSchema(t *testing.T, dbURL string, schema string) string {
	t.Helper()
	u, err := url.Parse(dbURL)
	if err != nil {
		t.Fatalf("failed to parse DB URL: %v", err)
	}

	args := []string{
		"--schema-only",
		"-n", schema,
		"--no-owner",
		"--no-privileges",
	}

	host := u.Hostname()
	port := u.Port()
	if host != "" {
		args = append(args, "-h", host)
	}
	if port != "" {
		args = append(args, "-p", port)
	}
	if u.User != nil {
		args = append(args, "-U", u.User.Username())
	}
	dbName := strings.TrimPrefix(u.Path, "/")
	if dbName != "" {
		args = append(args, dbName)
	}

	cmd := exec.Command("pg_dump", args...)
	if u.User != nil {
		if pass, ok := u.User.Password(); ok {
			cmd.Env = append(os.Environ(), fmt.Sprintf("PGPASSWORD=%s", pass))
		}
	}

	out, err := cmd.CombinedOutput()
	if err != nil {
		t.Fatalf("pg_dump failed: %v, output: %s", err, string(out))
	}

	return normalizeDump(string(out))
}

// normalizeDump drops everything from a pg_dump that legitimately differs
// between two dumps of the same schema: comments, blank lines, the \restrict
// tokens newer pg_dump versions add, and per-column pg_attver options. Some
// Postgres builds (including the CI image) dump `ALTER TABLE ... ALTER COLUMN
// x SET (pg_attver=N)` where N is a version counter that changes every time
// the table is recreated, so the round trip never produces the same number.
func normalizeDump(out string) string {
	var clean []string
	for _, line := range strings.Split(out, "\n") {
		trimmed := strings.TrimSpace(line)
		if strings.HasPrefix(trimmed, "--") ||
			strings.HasPrefix(trimmed, "\\restrict") ||
			strings.HasPrefix(trimmed, "\\unrestrict") ||
			strings.Contains(trimmed, "(pg_attver=") ||
			trimmed == "" {
			continue
		}
		clean = append(clean, trimmed)
	}
	return strings.Join(clean, "\n")
}

// diffLines lists the lines that appear in only one of a and b, so a failure
// shows what changed instead of two whole dumps.
func diffLines(a, b string) string {
	count := func(s string) map[string]int {
		m := map[string]int{}
		for _, l := range strings.Split(s, "\n") {
			m[l]++
		}
		return m
	}
	ca, cb := count(a), count(b)
	var out []string
	for _, l := range strings.Split(a, "\n") {
		if ca[l] > cb[l] {
			out = append(out, "- "+l)
		}
	}
	for _, l := range strings.Split(b, "\n") {
		if cb[l] > ca[l] {
			out = append(out, "+ "+l)
		}
	}
	return strings.Join(out, "\n")
}

func TestMigrationsRoundTrip(t *testing.T) {
	dbURL := os.Getenv("CORE_MIGRATE_DATABASE_URL")
	if dbURL == "" {
		dbURL = os.Getenv("CORE_DATABASE_URL")
	}
	if dbURL == "" {
		t.Skip("skipping migration round-trip integration test: CORE_DATABASE_URL not set")
	}

	if _, err := exec.LookPath("pg_dump"); err != nil {
		t.Skip("pg_dump not available in PATH")
	}

	migrationsDir := findMigrationsPath(t)
	sourceURL := fmt.Sprintf("file://%s", migrationsDir)

	m, err := migrate.New(sourceURL, dbURL)
	if err != nil {
		t.Fatalf("failed to initialize migrate: %v", err)
	}
	defer m.Close()

	// 1. Run migrations Up
	if err := m.Up(); err != nil && !errors.Is(err, migrate.ErrNoChange) {
		t.Fatalf("migration Up (1st pass) failed: %v", err)
	}

	dump1 := dumpSchema(t, dbURL, "core")

	// 2. Rollback to version 0 (Down all)
	if err := m.Down(); err != nil && !errors.Is(err, migrate.ErrNoChange) {
		t.Fatalf("migration Down failed: %v", err)
	}

	// 3. Run migrations Up again
	if err := m.Up(); err != nil && !errors.Is(err, migrate.ErrNoChange) {
		t.Fatalf("migration Up (2nd pass) failed: %v", err)
	}

	dump2 := dumpSchema(t, dbURL, "core")

	if dump1 != dump2 {
		t.Errorf("schema mismatch after round-trip migration (- first pass, + second pass):\n%s", diffLines(dump1, dump2))
	}
}

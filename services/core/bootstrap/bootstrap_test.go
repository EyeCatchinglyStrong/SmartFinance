package bootstrap

import (
	"bufio"
	"encoding/json"
	"io"
	"log/slog"
	"os"
	"strings"
	"testing"
)

// captureStdout runs fn with os.Stdout redirected and returns what it wrote.
func captureStdout(t *testing.T, fn func()) string {
	t.Helper()
	orig := os.Stdout
	r, w, err := os.Pipe()
	if err != nil {
		t.Fatal(err)
	}
	os.Stdout = w
	t.Cleanup(func() { os.Stdout = orig })

	done := make(chan string)
	go func() {
		b, _ := io.ReadAll(r)
		done <- string(b)
	}()
	fn()
	_ = w.Close()
	os.Stdout = orig
	return <-done
}

func TestInitLogger_ErrorTrackingDisabledLine(t *testing.T) {
	prev := slog.Default()
	t.Cleanup(func() { slog.SetDefault(prev) })

	t.Run("empty DSN logs one INFO line", func(t *testing.T) {
		out := captureStdout(t, func() {
			InitLogger("core-api", &Config{AppEnv: "ci", LogLevel: "INFO"})
		})
		var lines []map[string]any
		sc := bufio.NewScanner(strings.NewReader(out))
		for sc.Scan() {
			var m map[string]any
			if err := json.Unmarshal(sc.Bytes(), &m); err != nil {
				t.Fatalf("log line is not JSON: %q", sc.Text())
			}
			lines = append(lines, m)
		}
		if len(lines) != 1 {
			t.Fatalf("got %d log lines, want exactly 1: %q", len(lines), out)
		}
		m := lines[0]
		if m["msg"] != "error tracking disabled" || m["level"] != "INFO" {
			t.Errorf("line = %v, want INFO 'error tracking disabled'", m)
		}
		if m["service"] != "core-api" || m["env"] != "ci" {
			t.Errorf("line should carry service and env: %v", m)
		}
	})

	t.Run("configured DSN logs nothing", func(t *testing.T) {
		out := captureStdout(t, func() {
			InitLogger("core-api", &Config{AppEnv: "ci", LogLevel: "INFO", SentryDSN: "https://k@example.invalid/1"})
		})
		if out != "" {
			t.Errorf("expected no output, got %q", out)
		}
	})
}

func TestInitLogger_RedactsCryptoAddresses(t *testing.T) {
	prev := slog.Default()
	t.Cleanup(func() { slog.SetDefault(prev) })

	const evm = "0x52908400098527886E0F7030069857D2E4169EE7"
	const tron = "TNPeeaaTK7K93GdchkKyQVs5qnxLpmETPF"

	out := captureStdout(t, func() {
		logger := InitLogger("core-api", &Config{AppEnv: "ci", LogLevel: "INFO", SentryDSN: "https://k@example.invalid/1"})
		logger.Info("checking "+evm, "address", tron)
	})

	if strings.Contains(out, evm) || strings.Contains(out, tron) {
		t.Fatalf("InitLogger leaked crypto address: %s", out)
	}
	if !strings.Contains(out, "[REDACTED_CRYPTO_ADDRESS]") {
		t.Fatalf("expected redaction marker in output: %s", out)
	}
}

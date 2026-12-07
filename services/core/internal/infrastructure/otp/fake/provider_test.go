package fake

import (
	"bytes"
	"context"
	"log/slog"
	"strings"
	"testing"
)

func TestProvider_MasksPhoneAndNeverLogsOTPCode(t *testing.T) {
	var buf bytes.Buffer
	logger := slog.New(slog.NewJSONHandler(&buf, nil))
	p := NewProvider(logger)

	if err := p.Send(context.Background(), "+989123456789", "sms", "48213"); err != nil {
		t.Fatalf("Send: %v", err)
	}
	code, ok := p.LastCode("+989123456789")
	if !ok || code != "48213" {
		t.Fatalf("expected LastCode=48213, got %q (ok=%v)", code, ok)
	}

	logged := buf.String()
	if !strings.Contains(logged, "0912***6789") {
		t.Fatalf("expected masked phone in log, got %s", logged)
	}
	if strings.Contains(logged, "9123456789") || strings.Contains(logged, "48213") {
		t.Fatalf("raw phone or OTP code leaked into log: %s", logged)
	}
}

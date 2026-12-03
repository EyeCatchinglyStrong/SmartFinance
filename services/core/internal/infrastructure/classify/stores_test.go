package classify_test

import (
	"bytes"
	"context"
	"strings"
	"testing"
	"time"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports"
	infraclassify "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/classify"
)

func TestMemoryQuotaStore(t *testing.T) {
	ctx := context.Background()
	q := infraclassify.NewMemoryQuotaStore()

	rem, ok, err := q.Consume(ctx, "dev-1", "2026-12-03", 3, 5)
	if err != nil || !ok || rem != 2 {
		t.Fatalf("first consume: rem=%d ok=%v err=%v", rem, ok, err)
	}
	rem, ok, err = q.Consume(ctx, "dev-1", "2026-12-03", 3, 5)
	if err != nil || ok || rem != 2 {
		t.Fatalf("exceeded consume should not mutate: rem=%d ok=%v err=%v", rem, ok, err)
	}
	if err := q.Release(ctx, "dev-1", "2026-12-03", 2); err != nil {
		t.Fatalf("release: %v", err)
	}
	rem, ok, err = q.Consume(ctx, "dev-1", "2026-12-03", 3, 5)
	if err != nil || !ok || rem != 1 {
		t.Fatalf("after release consume: rem=%d ok=%v err=%v", rem, ok, err)
	}
}

func TestMemoryIdempotencyStore(t *testing.T) {
	ctx := context.Background()
	s := infraclassify.NewMemoryIdempotencyStore()

	got, err := s.Get(ctx, "dev-1", "k1")
	if err != nil || got != nil {
		t.Fatalf("expected nil, got %+v err=%v", got, err)
	}
	if err := s.Put(ctx, "dev-1", "k1", ports.IdempotencyRecord{RequestHash: "h1", Body: []byte(`{"ok":true}`)}, time.Minute); err != nil {
		t.Fatalf("put: %v", err)
	}
	got, err = s.Get(ctx, "dev-1", "k1")
	if err != nil || got == nil || got.RequestHash != "h1" || string(got.Body) != `{"ok":true}` {
		t.Fatalf("unexpected record: %+v err=%v", got, err)
	}
}

func TestPIIScrubber(t *testing.T) {
	scrubber := infraclassify.NewPIIScrubber()
	cases := []struct {
		name  string
		input string
		bad   string
	}{
		{"card", "خرید با کارت 6104-3378-1234-5678 در کافه", "6104"},
		{"iban", "واریز به IR820540102680020817909002", "IR820540"},
		{"phone", "تماس 09121234567 اسنپ", "09121234567"},
		{"account", "حساب 1234567890123", "1234567890123"},
	}
	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			out := scrubber.Scrub(tc.input)
			if strings.Contains(out, tc.bad) {
				t.Fatalf("PII %q leaked in %q", tc.bad, out)
			}
			if !strings.Contains(out, "[REDACTED]") {
				t.Fatalf("expected [REDACTED] in %q", out)
			}
		})
	}
}

func TestHMACContributorHasher(t *testing.T) {
	h1 := infraclassify.NewHMACContributorHasher("secret-a")
	h2 := infraclassify.NewHMACContributorHasher("secret-b")
	s1 := h1.Sum("user-1")
	if len(s1) != 32 {
		t.Fatalf("expected 32-byte HMAC, got %d", len(s1))
	}
	if !bytes.Equal(s1, h1.Sum("user-1")) {
		t.Fatal("expected deterministic HMAC")
	}
	if bytes.Equal(s1, h2.Sum("user-1")) {
		t.Fatal("different keys must produce different HMACs")
	}
}

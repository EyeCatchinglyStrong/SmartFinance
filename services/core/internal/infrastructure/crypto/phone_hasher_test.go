package crypto

import (
	"errors"
	"strings"
	"testing"
)

func TestPhoneHasher(t *testing.T) {
	if _, err := NewPhoneHasher([]byte("short")); !errors.Is(err, ErrInvalidPepper) {
		t.Fatalf("expected ErrInvalidPepper, got %v", err)
	}

	h1, err := NewPhoneHasher([]byte("pepper-secret-0123456789"))
	if err != nil {
		t.Fatalf("NewPhoneHasher: %v", err)
	}
	h2, _ := NewPhoneHasher([]byte("different-pepper-0123456"))

	d1, err := h1.Hash("+989123456789")
	if err != nil {
		t.Fatalf("Hash: %v", err)
	}
	d1Again, _ := h1.Hash("+989123456789")
	d2, _ := h2.Hash("+989123456789")

	if len(d1) != 64 || d1 != d1Again || d1 == d2 {
		t.Fatalf("unexpected digests: d1=%q d1Again=%q d2=%q", d1, d1Again, d2)
	}
	if strings.Contains(d1, "9123456789") {
		t.Fatal("digest must not contain raw phone digits")
	}

	if _, err := h1.Hash("09123456789"); !errors.Is(err, ErrInvalidPhoneE164) {
		t.Fatalf("expected ErrInvalidPhoneE164 for non-E164 input, got %v", err)
	}
}

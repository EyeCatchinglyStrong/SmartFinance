package envelope

import (
	"bytes"
	"crypto/rand"
	"errors"
	"testing"
)

func TestUserFieldCipher_RoundTripAndAAD(t *testing.T) {
	dek1 := make([]byte, 32)
	dek2 := make([]byte, 32)
	_, _ = rand.Read(dek1)
	_, _ = rand.Read(dek2)

	c := NewUserFieldCipher()
	pt := []byte("اسنپ‌فود")
	ct, err := c.Encrypt(dek1, "u1", "transactions", "tx1", "merchant_name", pt)
	if err != nil {
		t.Fatalf("Encrypt: %v", err)
	}
	if bytes.Contains(ct, pt) {
		t.Fatal("ciphertext contains plaintext")
	}

	got, err := c.Decrypt(dek1, "u1", "transactions", "tx1", "merchant_name", ct)
	if err != nil {
		t.Fatalf("Decrypt: %v", err)
	}
	if !bytes.Equal(got, pt) {
		t.Fatalf("got %q, want %q", got, pt)
	}

	// Wrong user DEK fails
	if _, err := c.Decrypt(dek2, "u1", "transactions", "tx1", "merchant_name", ct); !errors.Is(err, ErrDecryptFailed) {
		t.Fatalf("expected ErrDecryptFailed with wrong DEK, got %v", err)
	}

	// AAD mismatch on table/id/field fails
	for _, tc := range [][4]string{
		{"u2", "transactions", "tx1", "merchant_name"},
		{"u1", "accounts", "tx1", "merchant_name"},
		{"u1", "transactions", "tx2", "merchant_name"},
		{"u1", "transactions", "tx1", "note"},
	} {
		if _, err := c.Decrypt(dek1, tc[0], tc[1], tc[2], tc[3], ct); !errors.Is(err, ErrDecryptFailed) {
			t.Fatalf("expected ErrDecryptFailed for AAD %v, got %v", tc, err)
		}
	}
}

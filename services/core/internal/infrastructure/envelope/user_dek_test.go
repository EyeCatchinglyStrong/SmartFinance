package envelope

import (
	"bytes"
	"errors"
	"testing"
)

func TestUserKeyring_RoundTripAndTamperRejection(t *testing.T) {
	kek1, err := NewLocalKEKProvider("kek-2026-a", bytes.Repeat([]byte{0x11}, 32))
	if err != nil {
		t.Fatalf("kek1: %v", err)
	}
	kek2, err := NewLocalKEKProvider("kek-2026-b", bytes.Repeat([]byte{0x22}, 32))
	if err != nil {
		t.Fatalf("kek2: %v", err)
	}

	kr1 := NewUserKeyring(kek1)
	kr2 := NewUserKeyring(kek2)

	dek, wrapped, kekID, err := kr1.NewDEK()
	if err != nil {
		t.Fatalf("NewDEK: %v", err)
	}
	if len(dek) != 32 || len(wrapped) == 0 || kekID != "kek-2026-a" {
		t.Fatalf("unexpected NewDEK output: len(dek)=%d len(wrapped)=%d kekID=%q", len(dek), len(wrapped), kekID)
	}

	unwrapped, err := kr1.UnwrapDEK(wrapped, kekID)
	if err != nil {
		t.Fatalf("UnwrapDEK: %v", err)
	}
	if !bytes.Equal(dek, unwrapped) {
		t.Fatal("unwrapped DEK mismatch")
	}

	// Wrong KEK must fail
	if _, err := kr2.UnwrapDEK(wrapped, kekID); !errors.Is(err, ErrDecryptFailed) {
		t.Fatalf("expected ErrDecryptFailed with wrong KEK, got %v", err)
	}

	// Encrypt & decrypt round-trip
	aad := []byte("user-1|phone")
	plain := []byte("+989123456789")
	ct, err := kr1.Encrypt(dek, aad, plain)
	if err != nil {
		t.Fatalf("Encrypt: %v", err)
	}
	got, err := kr1.Decrypt(dek, aad, ct)
	if err != nil {
		t.Fatalf("Decrypt: %v", err)
	}
	if !bytes.Equal(got, plain) {
		t.Fatalf("plaintext mismatch: got %q, want %q", got, plain)
	}

	// Tampered ciphertext must fail
	ct[len(ct)-1] ^= 0xff
	if _, err := kr1.Decrypt(dek, aad, ct); !errors.Is(err, ErrDecryptFailed) {
		t.Fatalf("expected ErrDecryptFailed on tampered ciphertext, got %v", err)
	}

	// Wrong AAD must fail
	ct2, _ := kr1.Encrypt(dek, aad, plain)
	if _, err := kr1.Decrypt(dek, []byte("user-2|phone"), ct2); !errors.Is(err, ErrDecryptFailed) {
		t.Fatalf("expected ErrDecryptFailed on wrong AAD, got %v", err)
	}
}

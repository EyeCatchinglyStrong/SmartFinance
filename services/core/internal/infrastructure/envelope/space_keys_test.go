package envelope_test

import (
	"bytes"
	"errors"
	"testing"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/envelope"
)

func TestSpaceKeyring_RoundTripAADAndDestroy(t *testing.T) {
	kekBytes := bytes.Repeat([]byte{0x42}, 32)
	kek, err := envelope.NewLocalKEKProvider("kek-test-1", kekBytes)
	if err != nil {
		t.Fatalf("NewLocalKEKProvider: %v", err)
	}
	kr := envelope.NewSpaceKeyring(kek)

	dek, wrapped, kekID, err := kr.NewSpaceDEK()
	if err != nil {
		t.Fatalf("NewSpaceDEK: %v", err)
	}

	unwrapped, err := kr.UnwrapSpaceDEK(wrapped, kekID)
	if err != nil {
		t.Fatalf("UnwrapSpaceDEK: %v", err)
	}
	if !bytes.Equal(dek, unwrapped) {
		t.Fatal("unwrapped DEK mismatch")
	}

	ct, err := kr.EncryptField(dek, []byte("سفر شمال"), "space-1", "spaces", "name_enc", "space-1")
	if err != nil {
		t.Fatalf("EncryptField: %v", err)
	}

	// 1. Round-trip succeeds with matching AAD
	pt, err := kr.DecryptField(unwrapped, ct, "space-1", "spaces", "name_enc", "space-1")
	if err != nil {
		t.Fatalf("DecryptField: %v", err)
	}
	if string(pt) != "سفر شمال" {
		t.Fatalf("got %q, want %q", pt, "سفر شمال")
	}

	// 2. AAD mismatch fails (wrong row_id, column, or space_id)
	if _, err := kr.DecryptField(unwrapped, ct, "space-1", "spaces", "name_enc", "space-2"); !errors.Is(err, envelope.ErrDecryptFailed) {
		t.Fatalf("expected ErrDecryptFailed on row_id mismatch, got %v", err)
	}
	if _, err := kr.DecryptField(unwrapped, ct, "space-2", "spaces", "name_enc", "space-1"); !errors.Is(err, envelope.ErrDecryptFailed) {
		t.Fatalf("expected ErrDecryptFailed on space_id mismatch, got %v", err)
	}

	// 3. Destroying wrapped DEK makes ciphertext unreadable
	if _, err := kr.UnwrapSpaceDEK(nil, kekID); !errors.Is(err, envelope.ErrDestroyedKey) {
		t.Fatalf("expected ErrDestroyedKey for destroyed wrapped DEK, got %v", err)
	}
}

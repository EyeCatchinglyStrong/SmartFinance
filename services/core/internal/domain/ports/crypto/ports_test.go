package crypto_test

import (
	"testing"

	ports "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports/crypto"
)

func TestHashWalletKey(t *testing.T) {
	key1 := ports.HashWalletKey("ethereum", "0x52908400098527886E0F7030069857D2E4169EE7")
	key2 := ports.HashWalletKey("ethereum", "0x52908400098527886E0F7030069857D2E4169EE7")
	key3 := ports.HashWalletKey("bitcoin", "0x52908400098527886E0F7030069857D2E4169EE7")

	if key1 == "" || len(key1) != 64 {
		t.Errorf("expected 64-char hex sha256 hash, got: %s", key1)
	}
	if key1 != key2 {
		t.Errorf("expected deterministic hash output")
	}
	if key1 == key3 {
		t.Errorf("different networks must produce different hashes")
	}
}

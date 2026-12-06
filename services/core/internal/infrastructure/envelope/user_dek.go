package envelope

import (
	"crypto/rand"
	"fmt"
	"io"
)

// UserKeyring generates, wraps, and unwraps per-user 256-bit DEKs under a KEK
// and encrypts/decrypts user-scoped payloads with AES-256-GCM (005/T004, FR-064).
type UserKeyring struct {
	kek KEKProvider
}

// NewUserKeyring constructs a UserKeyring backed by kek.
func NewUserKeyring(kek KEKProvider) *UserKeyring {
	return &UserKeyring{kek: kek}
}

// NewDEK generates a random 32-byte user DEK and wraps it under the active KEK.
func (k *UserKeyring) NewDEK() (plaintextDEK, wrappedDEK []byte, kekID string, err error) {
	dek := make([]byte, 32)
	if _, err := io.ReadFull(rand.Reader, dek); err != nil {
		return nil, nil, "", fmt.Errorf("generate user DEK: %w", err)
	}
	wrapped, err := k.kek.WrapDEK(dek)
	if err != nil {
		return nil, nil, "", err
	}
	return dek, wrapped, k.kek.KeyID(), nil
}

// UnwrapDEK unwraps a wrapped user DEK using the matching KEK ID.
func (k *UserKeyring) UnwrapDEK(wrapped []byte, kekID string) ([]byte, error) {
	if len(wrapped) == 0 {
		return nil, ErrDestroyedKey
	}
	return k.kek.UnwrapDEK(wrapped, kekID)
}

// Encrypt encrypts plaintext under a 32-byte user DEK bound to aad.
func (k *UserKeyring) Encrypt(dek, aad, plaintext []byte) ([]byte, error) {
	if len(dek) != 32 {
		return nil, ErrInvalidKey
	}
	return sealGCM(dek, plaintext, aad)
}

// Decrypt decrypts ciphertext under a 32-byte user DEK bound to aad.
func (k *UserKeyring) Decrypt(dek, aad, ciphertext []byte) ([]byte, error) {
	if len(dek) != 32 {
		return nil, ErrInvalidKey
	}
	return openGCM(dek, ciphertext, aad)
}

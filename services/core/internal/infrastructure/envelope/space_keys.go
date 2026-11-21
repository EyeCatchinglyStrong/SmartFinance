package envelope

import (
	"crypto/aes"
	"crypto/cipher"
	"crypto/rand"
	"errors"
	"fmt"
	"io"
)

var (
	ErrInvalidKey    = errors.New("invalid encryption key length: must be 32 bytes")
	ErrDecryptFailed = errors.New("envelope decryption failed")
	ErrDestroyedKey  = errors.New("space DEK has been destroyed")
)

// KEKProvider wraps and unwraps 256-bit Data Encryption Keys using an external KEK.
type KEKProvider interface {
	KeyID() string
	WrapDEK(dek []byte) ([]byte, error)
	UnwrapDEK(wrapped []byte, kekID string) ([]byte, error)
}

// LocalKEKProvider is an AES-256-GCM KEKProvider backed by a 32-byte in-memory KEK.
type LocalKEKProvider struct {
	kekID string
	key   []byte
}

// NewLocalKEKProvider constructs a LocalKEKProvider from a 32-byte key.
func NewLocalKEKProvider(kekID string, key []byte) (*LocalKEKProvider, error) {
	if len(key) != 32 {
		return nil, ErrInvalidKey
	}
	cp := append([]byte(nil), key...)
	return &LocalKEKProvider{kekID: kekID, key: cp}, nil
}

func (p *LocalKEKProvider) KeyID() string { return p.kekID }

func (p *LocalKEKProvider) WrapDEK(dek []byte) ([]byte, error) {
	return sealGCM(p.key, dek, []byte("kek|"+p.kekID))
}

func (p *LocalKEKProvider) UnwrapDEK(wrapped []byte, kekID string) ([]byte, error) {
	if kekID != p.kekID {
		return nil, ErrDecryptFailed
	}
	return openGCM(p.key, wrapped, []byte("kek|"+kekID))
}

// SpaceKeyring encrypts/decrypts per-space fields with AES-256-GCM and AAD binding
// (`space_id|table|column|row_id`) per 013 FR-003 / R4.
type SpaceKeyring struct {
	kek KEKProvider
}

func NewSpaceKeyring(kek KEKProvider) *SpaceKeyring {
	return &SpaceKeyring{kek: kek}
}

// NewSpaceDEK generates a random 32-byte DEK and returns (plaintextDEK, wrappedDEK, kekID).
func (k *SpaceKeyring) NewSpaceDEK() ([]byte, []byte, string, error) {
	dek := make([]byte, 32)
	if _, err := io.ReadFull(rand.Reader, dek); err != nil {
		return nil, nil, "", fmt.Errorf("generate space DEK: %w", err)
	}
	wrapped, err := k.kek.WrapDEK(dek)
	if err != nil {
		return nil, nil, "", err
	}
	return dek, wrapped, k.kek.KeyID(), nil
}

// UnwrapSpaceDEK unwraps a space DEK; returns ErrDestroyedKey if wrapped is empty.
func (k *SpaceKeyring) UnwrapSpaceDEK(wrapped []byte, kekID string) ([]byte, error) {
	if len(wrapped) == 0 {
		return nil, ErrDestroyedKey
	}
	return k.kek.UnwrapDEK(wrapped, kekID)
}

// EncryptField encrypts plaintext under dek with AAD = spaceID|table|column|rowID.
func (k *SpaceKeyring) EncryptField(dek, plaintext []byte, spaceID, table, column, rowID string) ([]byte, error) {
	if len(dek) != 32 {
		return nil, ErrInvalidKey
	}
	aad := []byte(spaceID + "|" + table + "|" + column + "|" + rowID)
	return sealGCM(dek, plaintext, aad)
}

// DecryptField decrypts ciphertext under dek with AAD = spaceID|table|column|rowID.
func (k *SpaceKeyring) DecryptField(dek, ciphertext []byte, spaceID, table, column, rowID string) ([]byte, error) {
	if len(dek) != 32 {
		return nil, ErrInvalidKey
	}
	aad := []byte(spaceID + "|" + table + "|" + column + "|" + rowID)
	return openGCM(dek, ciphertext, aad)
}

func sealGCM(key, plaintext, aad []byte) ([]byte, error) {
	block, err := aes.NewCipher(key)
	if err != nil {
		return nil, err
	}
	aead, err := cipher.NewGCM(block)
	if err != nil {
		return nil, err
	}
	nonce := make([]byte, aead.NonceSize())
	if _, err := io.ReadFull(rand.Reader, nonce); err != nil {
		return nil, err
	}
	return aead.Seal(nonce, nonce, plaintext, aad), nil
}

func openGCM(key, sealed, aad []byte) ([]byte, error) {
	block, err := aes.NewCipher(key)
	if err != nil {
		return nil, ErrDecryptFailed
	}
	aead, err := cipher.NewGCM(block)
	if err != nil {
		return nil, ErrDecryptFailed
	}
	ns := aead.NonceSize()
	if len(sealed) < ns {
		return nil, ErrDecryptFailed
	}
	pt, err := aead.Open(nil, sealed[:ns], sealed[ns:], aad)
	if err != nil {
		return nil, ErrDecryptFailed
	}
	return pt, nil
}

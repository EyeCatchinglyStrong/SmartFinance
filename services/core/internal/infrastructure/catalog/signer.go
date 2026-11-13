package catalog

import (
	"bytes"
	"crypto/ed25519"
	"encoding/base64"
	"encoding/json"
	"errors"
	"fmt"

	"github.com/gowebpki/jcs"
)

// Canonicalize returns the RFC 8785 (JCS) form of v's JSON encoding. Devices
// verify signatures over exactly these bytes (FR-034, research R3), so the
// output must be byte-stable for equal values.
func Canonicalize(v any) ([]byte, error) {
	raw, err := json.Marshal(v)
	if err != nil {
		return nil, fmt.Errorf("catalog: encode: %w", err)
	}
	out, err := jcs.Transform(raw)
	if err != nil {
		return nil, fmt.Errorf("catalog: canonicalize: %w", err)
	}
	return out, nil
}

// Signer signs canonical bundle bytes with an Ed25519 key. The private key
// comes from a secret file at publish time and is never logged (FR-036).
type Signer struct {
	keyID string
	key   ed25519.PrivateKey
}

// NewSigner returns a Signer for key, identified to devices by keyID.
func NewSigner(keyID string, key ed25519.PrivateKey) (*Signer, error) {
	if keyID == "" {
		return nil, errors.New("catalog: key id is required")
	}
	if len(key) != ed25519.PrivateKeySize {
		return nil, errors.New("catalog: signing key has the wrong size")
	}
	return &Signer{keyID: keyID, key: key}, nil
}

// KeyID names the key; devices look up the public key by this ID.
func (s *Signer) KeyID() string { return s.keyID }

// PublicKey returns the verification key.
func (s *Signer) PublicKey() ed25519.PublicKey {
	return s.key.Public().(ed25519.PublicKey)
}

// Sign returns the Ed25519 signature of canonical.
func (s *Signer) Sign(canonical []byte) []byte {
	return ed25519.Sign(s.key, canonical)
}

// Verify reports whether sig is a valid signature of canonical under pub.
// Malformed keys or signatures return false rather than panicking.
func Verify(pub ed25519.PublicKey, canonical, sig []byte) bool {
	if len(pub) != ed25519.PublicKeySize || len(sig) != ed25519.SignatureSize {
		return false
	}
	return ed25519.Verify(pub, canonical, sig)
}

// ParsePrivateKey reads a signing key from the content of a secret file: the
// base64 (standard or URL-safe, padded or not) of either the 32-byte seed or
// the 64-byte private key. Errors never include the input.
func ParsePrivateKey(content []byte) (ed25519.PrivateKey, error) {
	text := string(bytes.TrimSpace(content))
	if text == "" {
		return nil, errors.New("catalog: signing key file is empty")
	}
	var raw []byte
	for _, enc := range []*base64.Encoding{base64.StdEncoding, base64.RawStdEncoding, base64.URLEncoding, base64.RawURLEncoding} {
		if b, err := enc.DecodeString(text); err == nil {
			raw = b
			break
		}
	}
	switch len(raw) {
	case ed25519.SeedSize:
		return ed25519.NewKeyFromSeed(raw), nil
	case ed25519.PrivateKeySize:
		return ed25519.PrivateKey(raw), nil
	default:
		return nil, errors.New("catalog: signing key must be base64 of a 32-byte seed or 64-byte key")
	}
}

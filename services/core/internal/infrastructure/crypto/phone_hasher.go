package crypto

import (
	"crypto/hmac"
	"crypto/sha256"
	"encoding/hex"
	"errors"
	"regexp"
)

var (
	// ErrInvalidPepper indicates an empty or too-short HMAC pepper.
	ErrInvalidPepper = errors.New("phone_hasher: pepper must be at least 16 bytes")
	// ErrInvalidPhoneE164 indicates a phone number that is not Iranian E.164 (+989xxxxxxxxx).
	ErrInvalidPhoneE164 = errors.New("phone_hasher: phone must match +989xxxxxxxxx")

	reIranE164 = regexp.MustCompile(`^\+989[0-9]{9}$`)
)

// PhoneHasher computes deterministic HMAC-SHA256 digests over E.164 phone numbers
// using a secret server pepper so raw phone numbers are never stored or indexed (005/T004, INV-2).
type PhoneHasher struct {
	pepper []byte
}

// NewPhoneHasher constructs a PhoneHasher with a >= 16-byte secret pepper.
func NewPhoneHasher(pepper []byte) (*PhoneHasher, error) {
	if len(pepper) < 16 {
		return nil, ErrInvalidPepper
	}
	cp := append([]byte(nil), pepper...)
	return &PhoneHasher{pepper: cp}, nil
}

// Hash returns the lowercase hex HMAC-SHA256 of an Iranian E.164 mobile number.
func (h *PhoneHasher) Hash(e164 string) (string, error) {
	if !reIranE164.MatchString(e164) {
		return "", ErrInvalidPhoneE164
	}
	mac := hmac.New(sha256.New, h.pepper)
	mac.Write([]byte(e164))
	return hex.EncodeToString(mac.Sum(nil)), nil
}

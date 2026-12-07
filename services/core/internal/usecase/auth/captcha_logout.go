package auth

import (
	"crypto/hmac"
	"crypto/rand"
	"crypto/sha256"
	"encoding/hex"
	"fmt"
	"math/big"
	"strconv"
	"strings"
	"time"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/exceptions"
)

const (
	altchaAlgorithm = "SHA-256"
	altchaMaxNumber = 100000
	altchaTTL       = 5 * time.Minute
)

// AltchaChallenge matches openapi AltchaChallenge schema.
type AltchaChallenge struct {
	Algorithm string `json:"algorithm"`
	Challenge string `json:"challenge"`
	MaxNumber int    `json:"maxnumber"`
	Salt      string `json:"salt"`
	Signature string `json:"signature"`
}

// CreateCaptcha generates a signed ALTCHA SHA-256 proof-of-work challenge (005/T016).
func (s *OTPService) CreateCaptcha() (*AltchaChallenge, error) {
	var saltBytes [12]byte
	if _, err := rand.Read(saltBytes[:]); err != nil {
		return nil, fmt.Errorf("captcha: random salt: %w", err)
	}
	nBig, err := rand.Int(rand.Reader, big.NewInt(altchaMaxNumber))
	if err != nil {
		return nil, fmt.Errorf("captcha: random number: %w", err)
	}
	expires := s.now().UTC().Add(altchaTTL).Unix()
	salt := hex.EncodeToString(saltBytes[:]) + "?expires=" + strconv.FormatInt(expires, 10)

	sum := sha256.Sum256([]byte(salt + strconv.FormatInt(nBig.Int64(), 10)))
	challenge := hex.EncodeToString(sum[:])

	mac := hmac.New(sha256.New, []byte("smartfinance-altcha-dev-key"))
	mac.Write([]byte(challenge))
	sig := hex.EncodeToString(mac.Sum(nil))

	return &AltchaChallenge{
		Algorithm: altchaAlgorithm,
		Challenge: challenge,
		MaxNumber: altchaMaxNumber,
		Salt:      salt,
		Signature: sig,
	}, nil
}

// GetMe returns the authenticated user's profile (005/T019, FR-034).
func (s *OTPService) GetMe(userID string) (*Me, error) {
	if strings.TrimSpace(userID) == "" {
		return nil, exceptions.NewForbiddenError("guest tokens cannot access /v1/me")
	}

	s.mu.Lock()
	defer s.mu.Unlock()
	for phone, rec := range s.users {
		if rec.id == userID {
			return &Me{
				ID:            rec.id,
				MaskedPhone:   maskIranianPhone(phone),
				Role:          "user",
				LinkedDevices: len(rec.devices),
			}, nil
		}
	}
	return nil, exceptions.NewNotFoundError("user", userID)
}

// Logout revokes the device's active link/session state (005/T019).
func (s *OTPService) Logout(deviceID string) error {
	if strings.TrimSpace(deviceID) == "" {
		return exceptions.NewUnauthorizedError("device_id required")
	}
	s.mu.Lock()
	defer s.mu.Unlock()
	for _, rec := range s.users {
		delete(rec.devices, deviceID)
	}
	return nil
}

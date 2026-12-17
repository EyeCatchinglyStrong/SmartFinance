// Package devices implements anonymous device challenge, registration, and
// guest token refresh (feature 005, #856).
package devices

import (
	"context"
	"crypto/ed25519"
	"crypto/rand"
	"crypto/x509"
	"encoding/base64"
	"fmt"
	"regexp"
	"strings"
	"sync"
	"time"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/entities"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/exceptions"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/uuidv7"
)

const (
	challengeTTL = 60 * time.Second
	refreshTTL   = 30 * 24 * time.Hour
)

var reSemver = regexp.MustCompile(`^[0-9]+\.[0-9]+\.[0-9]+([-+][0-9A-Za-z.-]+)?$`)

// TokenIssuer mints EdDSA access tokens and opaque refresh tokens.
type TokenIssuer interface {
	IssueGuest(deviceID string) (accessToken string, expiresIn int, err error)
	IssueUser(deviceID, userID string) (accessToken string, expiresIn int, err error)
	NewRefreshToken() (string, error)
}

// ChallengeResponse matches openapi DeviceChallenge.
type ChallengeResponse struct {
	Nonce     string    `json:"nonce"`
	ExpiresAt time.Time `json:"expires_at"`
}

// RegisterRequest matches openapi RegisterDeviceRequest.
type RegisterRequest struct {
	PublicKey  string `json:"public_key"`
	Nonce      string `json:"nonce"`
	Signature  string `json:"signature"`
	Platform   string `json:"platform"`
	AppVersion string `json:"app_version"`
}

// TokenPair matches openapi TokenPair.
type TokenPair struct {
	AccessToken  string `json:"access_token"`
	TokenType    string `json:"token_type"`
	ExpiresIn    int    `json:"expires_in"`
	RefreshToken string `json:"refresh_token"`
}

// RegisterResponse matches openapi RegisterDeviceResponse.
type RegisterResponse struct {
	DeviceID string    `json:"device_id"`
	Tokens   TokenPair `json:"tokens"`
}

// RefreshRequest matches openapi RefreshRequest.
type RefreshRequest struct {
	RefreshToken string `json:"refresh_token"`
}

type refreshEntry struct {
	deviceID  string
	familyID  string
	used      bool
	expiresAt time.Time
}

// RefreshTokenStore persists refresh-token families across restarts (005/T006).
type RefreshTokenStore interface {
	Issue(ctx context.Context, deviceID, userID, familyID, rawToken string, ttl time.Duration, now time.Time) error
	Rotate(ctx context.Context, rawToken, nextToken string, ttl time.Duration, now time.Time) (deviceID, userID, familyID, effectiveNext string, err error)
}

// Service handles /v1/devices/challenge, /v1/devices/register, and /v1/auth/token/refresh.
type Service struct {
	uow          ports.UnitOfWork
	issuer       TokenIssuer
	now          func() time.Time
	refreshStore RefreshTokenStore

	mu              sync.Mutex
	challenges      map[string]time.Time
	refreshTokens   map[string]*refreshEntry
	revokedFamilies map[string]bool
}

// NewService creates a devices Service. uow may be nil in DB-less test runs.
func NewService(uow ports.UnitOfWork, issuer TokenIssuer) *Service {
	return &Service{
		uow:             uow,
		issuer:          issuer,
		now:             time.Now,
		challenges:      make(map[string]time.Time),
		refreshTokens:   make(map[string]*refreshEntry),
		revokedFamilies: make(map[string]bool),
	}
}

// WithRefreshStore attaches an external (e.g. Redis-backed) refresh token store.
func (s *Service) WithRefreshStore(store RefreshTokenStore) *Service {
	s.refreshStore = store
	return s
}

// Challenge mints a single-use 60-second registration nonce.
func (s *Service) Challenge(_ context.Context) (*ChallengeResponse, error) {
	var buf [24]byte
	if _, err := rand.Read(buf[:]); err != nil {
		return nil, fmt.Errorf("devices: random nonce: %w", err)
	}
	nonce := base64.RawURLEncoding.EncodeToString(buf[:])
	exp := s.now().UTC().Add(challengeTTL)

	s.mu.Lock()
	s.challenges[nonce] = exp
	s.mu.Unlock()

	return &ChallengeResponse{Nonce: nonce, ExpiresAt: exp}, nil
}

// Register verifies the Ed25519 signature over a single-use nonce, persists the
// device when DB is configured, and returns a guest TokenPair.
func (s *Service) Register(ctx context.Context, req RegisterRequest) (*RegisterResponse, error) {
	if err := validateRegister(req); err != nil {
		return nil, err
	}

	if !s.consumeChallenge(req.Nonce) {
		return nil, exceptions.NewUnauthorizedError("invalid or expired registration nonce")
	}

	pub, err := parseEd25519PublicKey(req.PublicKey)
	if err != nil {
		return nil, exceptions.NewValidationError("invalid public_key",
			exceptions.InvalidParam{Name: "public_key", Reason: "must be base64url Ed25519 SPKI DER or 32-byte key"})
	}
	sig, err := decodeBase64Flexible(req.Signature)
	if err != nil || len(sig) != ed25519.SignatureSize || !ed25519.Verify(pub, []byte(req.Nonce), sig) {
		return nil, exceptions.NewUnauthorizedError("invalid device signature")
	}

	devID := uuidv7.New()
	now := s.now().UTC()
	platform := req.Platform
	dev := &entities.Device{
		ID:         devID,
		PublicKey:  pub,
		Platform:   &platform,
		AppVersion: req.AppVersion,
		CreatedAt:  now,
		LastSeenAt: &now,
	}
	if s.uow != nil {
		if err := s.uow.Factory().Devices().Create(ctx, dev); err != nil {
			return nil, fmt.Errorf("devices: persist device: %w", err)
		}
	}

	pair, err := s.mintPair(ctx, devID.String(), uuidv7.New().String())
	if err != nil {
		return nil, err
	}
	return &RegisterResponse{
		DeviceID: devID.String(),
		Tokens:   pair,
	}, nil
}

// Refresh rotates a single-use refresh token. Reuse of a previously rotated
// token revokes the entire token family.
func (s *Service) Refresh(ctx context.Context, req RefreshRequest) (*TokenPair, error) {
	tok := strings.TrimSpace(req.RefreshToken)
	if tok == "" {
		return nil, exceptions.NewUnauthorizedError("refresh_token required")
	}

	if s.refreshStore != nil {
		nextTok, err := s.issuer.NewRefreshToken()
		if err != nil {
			return nil, fmt.Errorf("devices: issue refresh token: %w", err)
		}
		deviceID, userID, _, effectiveNext, err := s.refreshStore.Rotate(ctx, tok, nextTok, refreshTTL, s.now().UTC())
		if err != nil {
			return nil, exceptions.NewUnauthorizedError("invalid or reused refresh token")
		}
		var (
			access string
			expIn  int
		)
		if userID != "" {
			access, expIn, err = s.issuer.IssueUser(deviceID, userID)
		} else {
			access, expIn, err = s.issuer.IssueGuest(deviceID)
		}
		if err != nil {
			return nil, fmt.Errorf("devices: issue access token: %w", err)
		}
		return &TokenPair{
			AccessToken:  access,
			TokenType:    "Bearer",
			ExpiresIn:    expIn,
			RefreshToken: effectiveNext,
		}, nil
	}

	s.mu.Lock()
	entry, ok := s.refreshTokens[tok]
	if !ok {
		s.mu.Unlock()
		return nil, exceptions.NewUnauthorizedError("invalid refresh token")
	}
	if s.revokedFamilies[entry.familyID] || s.now().UTC().After(entry.expiresAt) {
		s.mu.Unlock()
		return nil, exceptions.NewUnauthorizedError("refresh token expired or revoked")
	}
	if entry.used {
		s.revokedFamilies[entry.familyID] = true
		s.mu.Unlock()
		return nil, exceptions.NewUnauthorizedError("refresh token reuse detected")
	}
	entry.used = true
	deviceID, familyID := entry.deviceID, entry.familyID
	s.mu.Unlock()

	pair, err := s.mintPair(ctx, deviceID, familyID)
	if err != nil {
		return nil, err
	}
	return &pair, nil
}

func (s *Service) mintPair(ctx context.Context, deviceID, familyID string) (TokenPair, error) {
	access, expIn, err := s.issuer.IssueGuest(deviceID)
	if err != nil {
		return TokenPair{}, fmt.Errorf("devices: issue access token: %w", err)
	}
	refresh, err := s.issuer.NewRefreshToken()
	if err != nil {
		return TokenPair{}, fmt.Errorf("devices: issue refresh token: %w", err)
	}
	if s.refreshStore != nil {
		if err := s.refreshStore.Issue(ctx, deviceID, "", familyID, refresh, refreshTTL, s.now().UTC()); err != nil {
			return TokenPair{}, fmt.Errorf("devices: persist refresh token: %w", err)
		}
	} else {
		s.mu.Lock()
		s.refreshTokens[refresh] = &refreshEntry{
			deviceID:  deviceID,
			familyID:  familyID,
			expiresAt: s.now().UTC().Add(refreshTTL),
		}
		s.mu.Unlock()
	}
	return TokenPair{
		AccessToken:  access,
		TokenType:    "Bearer",
		ExpiresIn:    expIn,
		RefreshToken: refresh,
	}, nil
}

func (s *Service) consumeChallenge(nonce string) bool {
	s.mu.Lock()
	defer s.mu.Unlock()
	exp, ok := s.challenges[nonce]
	if !ok {
		return false
	}
	delete(s.challenges, nonce)
	return !s.now().UTC().After(exp)
}

func validateRegister(req RegisterRequest) error {
	var bad []exceptions.InvalidParam
	if strings.TrimSpace(req.PublicKey) == "" || len(req.PublicKey) > 128 {
		bad = append(bad, exceptions.InvalidParam{Name: "public_key", Reason: "required, max 128 chars"})
	}
	if strings.TrimSpace(req.Nonce) == "" || len(req.Nonce) > 64 {
		bad = append(bad, exceptions.InvalidParam{Name: "nonce", Reason: "required, max 64 chars"})
	}
	if strings.TrimSpace(req.Signature) == "" || len(req.Signature) > 128 {
		bad = append(bad, exceptions.InvalidParam{Name: "signature", Reason: "required, max 128 chars"})
	}
	if req.Platform != "android" {
		bad = append(bad, exceptions.InvalidParam{Name: "platform", Reason: "must be android"})
	}
	if !reSemver.MatchString(req.AppVersion) {
		bad = append(bad, exceptions.InvalidParam{Name: "app_version", Reason: "must be semver"})
	}
	if len(bad) > 0 {
		return exceptions.NewValidationError("invalid device registration request", bad...)
	}
	return nil
}

func decodeBase64Flexible(s string) ([]byte, error) {
	s = strings.TrimSpace(s)
	for _, enc := range []*base64.Encoding{base64.RawURLEncoding, base64.URLEncoding, base64.RawStdEncoding, base64.StdEncoding} {
		if b, err := enc.DecodeString(s); err == nil {
			return b, nil
		}
	}
	return nil, fmt.Errorf("invalid base64")
}

func parseEd25519PublicKey(s string) (ed25519.PublicKey, error) {
	raw, err := decodeBase64Flexible(s)
	if err != nil {
		return nil, err
	}
	if len(raw) == ed25519.PublicKeySize {
		return ed25519.PublicKey(raw), nil
	}
	parsed, err := x509.ParsePKIXPublicKey(raw)
	if err != nil {
		return nil, err
	}
	pub, ok := parsed.(ed25519.PublicKey)
	if !ok {
		return nil, fmt.Errorf("not an Ed25519 public key")
	}
	return pub, nil
}

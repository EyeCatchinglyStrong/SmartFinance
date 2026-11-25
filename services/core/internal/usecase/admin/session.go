package admin

import (
	"context"
	"crypto/rand"
	"crypto/sha256"
	"encoding/base64"
	"encoding/hex"
	"errors"
	"fmt"
	"strings"
	"sync"
	"time"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/entities"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/enums"
	portpg "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports/postgres"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/uuidv7"
)

var (
	ErrUnauthorized  = errors.New("invalid admin credentials")
	ErrAccountLocked = errors.New("admin account temporarily locked")
	ErrRateLimited   = errors.New("too many login attempts")
	ErrForbidden     = errors.New("insufficient admin permissions")
)

const (
	MaxLoginAttemptsPerHourPerIP = 20
	LockoutThreshold             = 6
	LockoutDuration              = 15 * time.Minute
	AccessTokenTTL               = 15 * time.Minute
	RefreshTokenTTL              = 7 * 24 * time.Hour
)

// SeedCipher seals and opens TOTP seeds at rest.
type SeedCipher interface {
	Encrypt(seed []byte) ([]byte, error)
	Decrypt(ciphertext []byte) ([]byte, error)
}

// TokenIssuer issues admin access tokens.
type TokenIssuer interface {
	Issue(userID uuidv7.UUID, permissions []string, mustChange bool, ttl time.Duration) (token string, jti string, err error)
}

// RefreshRecord stores refresh token state for rotation and reuse detection.
type RefreshRecord struct {
	TokenHash string
	FamilyID  string
	UserID    uuidv7.UUID
	Used      bool
	Revoked   bool
	ExpiresAt time.Time
}

// RefreshStore tracks refresh tokens.
type RefreshStore interface {
	Save(ctx context.Context, rec RefreshRecord) error
	Get(ctx context.Context, tokenHash string) (*RefreshRecord, error)
	MarkUsed(ctx context.Context, tokenHash string) error
	RevokeFamily(ctx context.Context, familyID string) error
	RevokeUser(ctx context.Context, userID uuidv7.UUID) error
}

// InMemoryRefreshStore is a thread-safe RefreshStore for tests and single-instance deployments.
type InMemoryRefreshStore struct {
	mu      sync.Mutex
	records map[string]*RefreshRecord
}

func NewInMemoryRefreshStore() *InMemoryRefreshStore {
	return &InMemoryRefreshStore{records: make(map[string]*RefreshRecord)}
}

func (s *InMemoryRefreshStore) Save(_ context.Context, rec RefreshRecord) error {
	s.mu.Lock()
	defer s.mu.Unlock()
	cp := rec
	s.records[rec.TokenHash] = &cp
	return nil
}

func (s *InMemoryRefreshStore) Get(_ context.Context, tokenHash string) (*RefreshRecord, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	rec, ok := s.records[tokenHash]
	if !ok {
		return nil, portpg.ErrNotFound
	}
	cp := *rec
	return &cp, nil
}

func (s *InMemoryRefreshStore) MarkUsed(_ context.Context, tokenHash string) error {
	s.mu.Lock()
	defer s.mu.Unlock()
	if rec, ok := s.records[tokenHash]; ok {
		rec.Used = true
	}
	return nil
}

func (s *InMemoryRefreshStore) RevokeFamily(_ context.Context, familyID string) error {
	s.mu.Lock()
	defer s.mu.Unlock()
	for _, rec := range s.records {
		if rec.FamilyID == familyID {
			rec.Revoked = true
		}
	}
	return nil
}

func (s *InMemoryRefreshStore) RevokeUser(_ context.Context, userID uuidv7.UUID) error {
	s.mu.Lock()
	defer s.mu.Unlock()
	for _, rec := range s.records {
		if rec.UserID == userID {
			rec.Revoked = true
		}
	}
	return nil
}

// LoginResult is returned on successful authentication or refresh.
type LoginResult struct {
	AccessToken        string
	RefreshToken       string
	ExpiresInSeconds   int
	MustChangePassword bool
	Permissions        []string
}

// GrantResult is returned once by `api admin grant`.
type GrantResult struct {
	UserID          uuidv7.UUID
	Email           string
	OneTimePassword string
	TOTPSeed        []byte
}

// AuthService implements admin portal authentication, refresh rotation, password change, and grant/revoke.
type AuthService struct {
	repo    portpg.AdminRepository
	hasher  PasswordHasher
	totp    TOTPVerifier
	cipher  SeedCipher
	tokens  TokenIssuer
	refresh RefreshStore
	audit   portpg.AuditLogRepository
	now     func() time.Time

	ipMu       sync.Mutex
	ipAttempts map[string][]time.Time
}

func NewAuthService(
	repo portpg.AdminRepository,
	hasher PasswordHasher,
	totp TOTPVerifier,
	cipher SeedCipher,
	tokens TokenIssuer,
	refresh RefreshStore,
	audit portpg.AuditLogRepository,
	now func() time.Time,
) *AuthService {
	if now == nil {
		now = time.Now
	}
	if refresh == nil {
		refresh = NewInMemoryRefreshStore()
	}
	return &AuthService{
		repo:       repo,
		hasher:     hasher,
		totp:       totp,
		cipher:     cipher,
		tokens:     tokens,
		refresh:    refresh,
		audit:      audit,
		now:        now,
		ipAttempts: make(map[string][]time.Time),
	}
}

func (s *AuthService) checkAndRecordIP(ip string, now time.Time) bool {
	if ip == "" {
		return true
	}
	s.ipMu.Lock()
	defer s.ipMu.Unlock()
	cutoff := now.Add(-1 * time.Hour)
	kept := s.ipAttempts[ip][:0]
	for _, ts := range s.ipAttempts[ip] {
		if ts.After(cutoff) {
			kept = append(kept, ts)
		}
	}
	if len(kept) >= MaxLoginAttemptsPerHourPerIP {
		s.ipAttempts[ip] = kept
		return false
	}
	s.ipAttempts[ip] = append(kept, now)
	return true
}

func (s *AuthService) Login(ctx context.Context, email, password, totpCode, clientIP string) (*LoginResult, error) {
	now := s.now().UTC()
	if !s.checkAndRecordIP(clientIP, now) {
		return nil, ErrRateLimited
	}
	cred, err := s.repo.GetCredentialByEmail(ctx, strings.TrimSpace(email))
	if err != nil {
		return nil, ErrUnauthorized
	}
	if cred.LockedUntil != nil && cred.LockedUntil.After(now) {
		return nil, ErrAccountLocked
	}
	if !s.hasher.Verify(password, cred.PasswordHash) {
		_, lockedUntil, _ := s.repo.RecordLoginFailure(ctx, cred.UserID, LockoutThreshold, LockoutDuration, now)
		if lockedUntil != nil && lockedUntil.After(now) {
			return nil, ErrAccountLocked
		}
		return nil, ErrUnauthorized
	}
	seed, err := s.cipher.Decrypt(cred.TOTPSeedEnc)
	if err != nil {
		return nil, ErrUnauthorized
	}
	step, err := s.totp.Verify(seed, totpCode, cred.TOTPLastStep, now)
	if err != nil {
		_, lockedUntil, _ := s.repo.RecordLoginFailure(ctx, cred.UserID, LockoutThreshold, LockoutDuration, now)
		if lockedUntil != nil && lockedUntil.After(now) {
			return nil, ErrAccountLocked
		}
		return nil, ErrUnauthorized
	}
	if err := s.repo.RecordLoginSuccess(ctx, cred.UserID, step, now); err != nil {
		return nil, err
	}
	return s.issueSession(ctx, cred, uuidv7.New().String(), now)
}

func (s *AuthService) issueSession(ctx context.Context, cred *entities.AdminCredential, familyID string, now time.Time) (*LoginResult, error) {
	access, _, err := s.tokens.Issue(cred.UserID, cred.Permissions, cred.MustChangePassword, AccessTokenTTL)
	if err != nil {
		return nil, err
	}
	rawRefresh, hashRefresh, err := generateOpaqueToken()
	if err != nil {
		return nil, err
	}
	if err := s.refresh.Save(ctx, RefreshRecord{
		TokenHash: hashRefresh,
		FamilyID:  familyID,
		UserID:    cred.UserID,
		ExpiresAt: now.Add(RefreshTokenTTL),
	}); err != nil {
		return nil, err
	}
	return &LoginResult{
		AccessToken:        access,
		RefreshToken:       rawRefresh,
		ExpiresInSeconds:   int(AccessTokenTTL.Seconds()),
		MustChangePassword: cred.MustChangePassword,
		Permissions:        append([]string(nil), cred.Permissions...),
	}, nil
}

func (s *AuthService) Refresh(ctx context.Context, refreshToken string) (*LoginResult, error) {
	now := s.now().UTC()
	hash := hashOpaqueToken(refreshToken)
	rec, err := s.refresh.Get(ctx, hash)
	if err != nil {
		return nil, ErrUnauthorized
	}
	if rec.Revoked || rec.ExpiresAt.Before(now) {
		return nil, ErrUnauthorized
	}
	if rec.Used {
		// Reuse detected: revoke the entire token family.
		_ = s.refresh.RevokeFamily(ctx, rec.FamilyID)
		return nil, ErrUnauthorized
	}
	if err := s.refresh.MarkUsed(ctx, hash); err != nil {
		return nil, err
	}
	cred, err := s.repo.GetCredentialByUserID(ctx, rec.UserID)
	if err != nil {
		return nil, ErrUnauthorized
	}
	return s.issueSession(ctx, cred, rec.FamilyID, now)
}

func (s *AuthService) Logout(ctx context.Context, refreshToken string) error {
	if strings.TrimSpace(refreshToken) == "" {
		return nil
	}
	hash := hashOpaqueToken(refreshToken)
	rec, err := s.refresh.Get(ctx, hash)
	if err != nil {
		return nil
	}
	return s.refresh.RevokeFamily(ctx, rec.FamilyID)
}

func (s *AuthService) ChangePassword(ctx context.Context, userID uuidv7.UUID, currentPassword, newPassword string) error {
	if err := ValidatePasswordPolicy(newPassword); err != nil {
		return err
	}
	cred, err := s.repo.GetCredentialByUserID(ctx, userID)
	if err != nil {
		return ErrUnauthorized
	}
	if !s.hasher.Verify(currentPassword, cred.PasswordHash) {
		return ErrUnauthorized
	}
	newHash, err := s.hasher.Hash(newPassword)
	if err != nil {
		return err
	}
	if err := s.repo.UpdatePassword(ctx, userID, newHash, s.now().UTC()); err != nil {
		return err
	}
	_ = s.refresh.RevokeUser(ctx, userID)
	return nil
}

func (s *AuthService) Grant(ctx context.Context, userID uuidv7.UUID, email string, permissions []string) (*GrantResult, error) {
	otpBytes := make([]byte, 18)
	if _, err := rand.Read(otpBytes); err != nil {
		return nil, err
	}
	oneTimePassword := base64.RawURLEncoding.EncodeToString(otpBytes)
	hash, err := s.hasher.Hash(oneTimePassword)
	if err != nil {
		return nil, err
	}
	seed := make([]byte, 20)
	if _, err := rand.Read(seed); err != nil {
		return nil, err
	}
	encSeed, err := s.cipher.Encrypt(seed)
	if err != nil {
		return nil, err
	}
	if err := s.repo.UpsertCredential(ctx, userID, email, hash, encSeed, permissions, true); err != nil {
		return nil, err
	}
	if s.audit != nil {
		_ = s.audit.Append(ctx, &entities.AuditEntry{
			OccurredAt: s.now().UTC(),
			ActorType:  enums.ActorTypeAdmin,
			ActorID:    &userID,
			Action:     "admin.grant",
			Meta:       []byte(fmt.Sprintf(`{"target_user_id":%q}`, userID.String())),
		})
	}
	return &GrantResult{
		UserID:          userID,
		Email:           strings.ToLower(strings.TrimSpace(email)),
		OneTimePassword: oneTimePassword,
		TOTPSeed:        seed,
	}, nil
}

func (s *AuthService) Revoke(ctx context.Context, email string) error {
	if err := s.repo.DeleteCredentialByEmail(ctx, email); err != nil {
		return err
	}
	if s.audit != nil {
		_ = s.audit.Append(ctx, &entities.AuditEntry{
			OccurredAt: s.now().UTC(),
			ActorType:  enums.ActorTypeAdmin,
			Action:     "admin.revoke",
			Meta:       []byte(`{"revoked":true}`),
		})
	}
	return nil
}

func generateOpaqueToken() (raw string, hash string, err error) {
	buf := make([]byte, 32)
	if _, err := rand.Read(buf); err != nil {
		return "", "", err
	}
	raw = base64.RawURLEncoding.EncodeToString(buf)
	return raw, hashOpaqueToken(raw), nil
}

func hashOpaqueToken(raw string) string {
	sum := sha256.Sum256([]byte(raw))
	return hex.EncodeToString(sum[:])
}

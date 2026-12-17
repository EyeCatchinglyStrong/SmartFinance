package devices_test

import (
	"context"
	"crypto/ed25519"
	"crypto/rand"
	"crypto/x509"
	"encoding/base64"
	"errors"
	"testing"
	"time"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/tokens/jwt"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/usecase/devices"
)

type jwtAdapter struct{ *jwt.Issuer }

func (a jwtAdapter) NewRefreshToken() (string, error) { return jwt.NewOpaqueRefreshToken() }

func TestDevicesService_ChallengeRegisterRefresh(t *testing.T) {
	ctx := context.Background()
	iss, err := jwt.NewIssuer(jwt.Config{Env: "local"})
	if err != nil {
		t.Fatalf("issuer: %v", err)
	}
	svc := devices.NewService(nil, jwtAdapter{iss})

	ch, err := svc.Challenge(ctx)
	if err != nil || len(ch.Nonce) < 16 {
		t.Fatalf("challenge: %+v err=%v", ch, err)
	}

	pub, priv, _ := ed25519.GenerateKey(rand.Reader)
	spki, _ := x509.MarshalPKIXPublicKey(pub)
	sig := ed25519.Sign(priv, []byte(ch.Nonce))

	reg, err := svc.Register(ctx, devices.RegisterRequest{
		PublicKey:  base64.RawURLEncoding.EncodeToString(spki),
		Nonce:      ch.Nonce,
		Signature:  base64.RawURLEncoding.EncodeToString(sig),
		Platform:   "android",
		AppVersion: "0.1.0",
	})
	if err != nil {
		t.Fatalf("register: %v", err)
	}
	if reg.DeviceID == "" || reg.Tokens.TokenType != "Bearer" || reg.Tokens.AccessToken == "" {
		t.Fatalf("unexpected register response: %+v", reg)
	}

	// Verify minted JWT
	claims, err := iss.Verify(reg.Tokens.AccessToken)
	if err != nil || claims.DeviceID != reg.DeviceID || !claims.IsGuest() {
		t.Fatalf("verify minted token: %+v err=%v", claims, err)
	}

	// Reusing nonce must fail
	if _, err := svc.Register(ctx, devices.RegisterRequest{
		PublicKey:  base64.RawURLEncoding.EncodeToString(spki),
		Nonce:      ch.Nonce,
		Signature:  base64.RawURLEncoding.EncodeToString(sig),
		Platform:   "android",
		AppVersion: "0.1.0",
	}); err == nil {
		t.Fatal("expected error on nonce replay")
	}

	// Refresh rotates token; reusing old refresh revokes family
	pair2, err := svc.Refresh(ctx, devices.RefreshRequest{RefreshToken: reg.Tokens.RefreshToken})
	if err != nil || pair2.RefreshToken == reg.Tokens.RefreshToken {
		t.Fatalf("refresh: %+v err=%v", pair2, err)
	}
	if _, err := svc.Refresh(ctx, devices.RefreshRequest{RefreshToken: reg.Tokens.RefreshToken}); err == nil {
		t.Fatal("expected error on refresh token reuse")
	}
	if _, err := svc.Refresh(ctx, devices.RefreshRequest{RefreshToken: pair2.RefreshToken}); err == nil {
		t.Fatal("expected rotated token to be revoked after family compromise")
	}
}

type stubRefreshStore struct {
	issued    map[string]struct{ deviceID, userID, familyID string }
	issueErr  error
	rotateErr error
}

func (s *stubRefreshStore) Issue(_ context.Context, deviceID, userID, familyID, rawToken string, _ time.Duration, _ time.Time) error {
	if s.issueErr != nil {
		return s.issueErr
	}
	s.issued[rawToken] = struct{ deviceID, userID, familyID string }{deviceID, userID, familyID}
	return nil
}

func (s *stubRefreshStore) Rotate(_ context.Context, rawToken, nextToken string, _ time.Duration, _ time.Time) (string, string, string, string, error) {
	if s.rotateErr != nil {
		return "", "", "", "", s.rotateErr
	}
	rec, ok := s.issued[rawToken]
	if !ok {
		return "", "", "", "", errors.New("unknown token")
	}
	delete(s.issued, rawToken)
	s.issued[nextToken] = rec
	return rec.deviceID, rec.userID, rec.familyID, nextToken, nil
}

func TestDevicesService_WithRefreshStorePreservesGuestAndUserClaims(t *testing.T) {
	ctx := context.Background()
	iss, err := jwt.NewIssuer(jwt.Config{Env: "local"})
	if err != nil {
		t.Fatalf("issuer: %v", err)
	}
	store := &stubRefreshStore{issued: make(map[string]struct{ deviceID, userID, familyID string })}
	svc := devices.NewService(nil, jwtAdapter{iss}).WithRefreshStore(store)

	// Empty refresh token rejected
	if _, err := svc.Refresh(ctx, devices.RefreshRequest{RefreshToken: "   "}); err == nil {
		t.Fatal("expected error for empty refresh token")
	}

	// Register guest device through external store and rotate
	ch, err := svc.Challenge(ctx)
	if err != nil {
		t.Fatalf("challenge: %v", err)
	}
	pub, priv, _ := ed25519.GenerateKey(rand.Reader)
	sig := ed25519.Sign(priv, []byte(ch.Nonce))
	reg, err := svc.Register(ctx, devices.RegisterRequest{
		PublicKey:  base64.RawURLEncoding.EncodeToString(pub),
		Nonce:      ch.Nonce,
		Signature:  base64.RawURLEncoding.EncodeToString(sig),
		Platform:   "android",
		AppVersion: "1.0.0",
	})
	if err != nil {
		t.Fatalf("register: %v", err)
	}

	guestPair, err := svc.Refresh(ctx, devices.RefreshRequest{RefreshToken: reg.Tokens.RefreshToken})
	if err != nil {
		t.Fatalf("refresh guest: %v", err)
	}
	guestClaims, err := iss.Verify(guestPair.AccessToken)
	if err != nil || !guestClaims.IsGuest() || guestClaims.DeviceID != reg.DeviceID {
		t.Fatalf("expected guest claims, got %+v err=%v", guestClaims, err)
	}

	// Seed a user-scoped refresh token and confirm Refresh issues a user JWT (not guest)
	store.issued["user-tok-1"] = struct{ deviceID, userID, familyID string }{reg.DeviceID, "usr-42", "fam-u1"}
	userPair, err := svc.Refresh(ctx, devices.RefreshRequest{RefreshToken: "user-tok-1"})
	if err != nil {
		t.Fatalf("refresh user: %v", err)
	}
	userClaims, err := iss.Verify(userPair.AccessToken)
	if err != nil || userClaims.IsGuest() || userClaims.UserID != "usr-42" || userClaims.DeviceID != reg.DeviceID {
		t.Fatalf("expected user claims for usr-42, got %+v err=%v", userClaims, err)
	}

	// Store rotate error maps to unauthorized
	store.rotateErr = errors.New("reused")
	if _, err := svc.Refresh(ctx, devices.RefreshRequest{RefreshToken: userPair.RefreshToken}); err == nil {
		t.Fatal("expected error when store Rotate fails")
	}

	// Store issue error fails registration
	store.issueErr = errors.New("redis down")
	ch2, _ := svc.Challenge(ctx)
	sig2 := ed25519.Sign(priv, []byte(ch2.Nonce))
	if _, err := svc.Register(ctx, devices.RegisterRequest{
		PublicKey:  base64.RawURLEncoding.EncodeToString(pub),
		Nonce:      ch2.Nonce,
		Signature:  base64.RawURLEncoding.EncodeToString(sig2),
		Platform:   "android",
		AppVersion: "1.0.0",
	}); err == nil {
		t.Fatal("expected error when store Issue fails")
	}
}

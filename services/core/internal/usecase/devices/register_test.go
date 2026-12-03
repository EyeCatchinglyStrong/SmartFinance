package devices_test

import (
	"context"
	"crypto/ed25519"
	"crypto/rand"
	"crypto/x509"
	"encoding/base64"
	"testing"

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

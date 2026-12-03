package jwt_test

import (
	"crypto/ed25519"
	"crypto/rand"
	"crypto/x509"
	"encoding/pem"
	"errors"
	"os"
	"path/filepath"
	"strings"
	"testing"
	"time"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/tokens/jwt"
)

func TestIssuer_IssueAndVerifyGuestAndUser(t *testing.T) {
	iss, err := jwt.NewIssuer(jwt.Config{Env: "local"})
	if err != nil {
		t.Fatalf("new issuer: %v", err)
	}

	tok, expIn, err := iss.IssueGuest("dev-123")
	if err != nil || expIn != 900 {
		t.Fatalf("issue guest: expIn=%d err=%v", expIn, err)
	}
	claims, err := iss.Verify(tok)
	if err != nil {
		t.Fatalf("verify guest: %v", err)
	}
	if claims.DeviceID != "dev-123" || !claims.IsGuest() || claims.Role != "guest" {
		t.Fatalf("unexpected guest claims: %+v", claims)
	}

	// Tampered signature must fail
	parts := strings.Split(tok, ".")
	parts[2] = "AAAA" + parts[2][4:]
	if _, err := iss.Verify(strings.Join(parts, ".")); !errors.Is(err, jwt.ErrInvalidToken) {
		t.Fatalf("expected ErrInvalidToken for tampered token, got %v", err)
	}

	// User token
	utok, _, err := iss.IssueUser("dev-123", "usr-456")
	if err != nil {
		t.Fatalf("issue user: %v", err)
	}
	uclaims, err := iss.Verify(utok)
	if err != nil || uclaims.UserID != "usr-456" || uclaims.IsGuest() {
		t.Fatalf("unexpected user claims: %+v err=%v", uclaims, err)
	}
}

func TestIssuer_SmokeTokenOnlyOutsideProduction(t *testing.T) {
	staging, err := jwt.NewIssuer(jwt.Config{Env: "staging"})
	if err != nil {
		t.Fatalf("staging issuer: %v", err)
	}
	c, err := staging.Verify("demo-smoke")
	if err != nil || c.DeviceID == "" || !c.IsGuest() {
		t.Fatalf("expected staging demo-smoke to verify, got %+v err=%v", c, err)
	}

	// Production requires key file and rejects smoke token
	if _, err := jwt.NewIssuer(jwt.Config{Env: "production"}); err == nil {
		t.Fatal("expected error in production without KeyFile")
	}
	_, priv, _ := ed25519.GenerateKey(rand.Reader)
	der, _ := x509.MarshalPKCS8PrivateKey(priv)
	keyPath := filepath.Join(t.TempDir(), "jwt.pem")
	_ = os.WriteFile(keyPath, pem.EncodeToMemory(&pem.Block{Type: "PRIVATE KEY", Bytes: der}), 0o600)

	prod, err := jwt.NewIssuer(jwt.Config{Env: "production", KeyFile: keyPath, SmokeToken: "demo-smoke", TTL: time.Minute})
	if err != nil {
		t.Fatalf("prod issuer: %v", err)
	}
	if _, err := prod.Verify("demo-smoke"); err == nil {
		t.Fatal("production must never accept smoke token")
	}
}

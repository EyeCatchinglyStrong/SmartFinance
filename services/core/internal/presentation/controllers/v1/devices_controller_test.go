package v1_test

import (
	"bytes"
	"crypto/ed25519"
	"crypto/rand"
	"crypto/x509"
	"encoding/base64"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"testing"

	"github.com/gin-gonic/gin"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/tokens/jwt"
	v1 "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/controllers/v1"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/middleware"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/usecase/devices"
)

type testJWTAdapter struct{ *jwt.Issuer }

func (a testJWTAdapter) NewRefreshToken() (string, error) { return jwt.NewOpaqueRefreshToken() }

func TestDevicesController_EndToEnd(t *testing.T) {
	gin.SetMode(gin.TestMode)
	iss, err := jwt.NewIssuer(jwt.Config{Env: "local"})
	if err != nil {
		t.Fatalf("issuer: %v", err)
	}
	ctrl := v1.NewDevicesController(devices.NewService(nil, testJWTAdapter{iss}))

	r := gin.New()
	r.Use(middleware.Recovery())
	r.POST("/v1/devices/challenge", ctrl.Challenge)
	r.POST("/v1/devices/register", ctrl.Register)
	r.POST("/v1/auth/token/refresh", ctrl.Refresh)

	// 1. Challenge
	w := httptest.NewRecorder()
	r.ServeHTTP(w, httptest.NewRequest(http.MethodPost, "/v1/devices/challenge", nil))
	if w.Code != http.StatusOK {
		t.Fatalf("challenge status=%d body=%s", w.Code, w.Body.String())
	}
	var ch devices.ChallengeResponse
	if err := json.Unmarshal(w.Body.Bytes(), &ch); err != nil || ch.Nonce == "" {
		t.Fatalf("decode challenge: %v %+v", err, ch)
	}

	// 2. Register
	pub, priv, _ := ed25519.GenerateKey(rand.Reader)
	spki, _ := x509.MarshalPKIXPublicKey(pub)
	sig := ed25519.Sign(priv, []byte(ch.Nonce))
	regBody, _ := json.Marshal(devices.RegisterRequest{
		PublicKey:  base64.RawURLEncoding.EncodeToString(spki),
		Nonce:      ch.Nonce,
		Signature:  base64.RawURLEncoding.EncodeToString(sig),
		Platform:   "android",
		AppVersion: "0.1.0",
	})
	w = httptest.NewRecorder()
	req := httptest.NewRequest(http.MethodPost, "/v1/devices/register", bytes.NewReader(regBody))
	req.Header.Set("Content-Type", "application/json")
	r.ServeHTTP(w, req)
	if w.Code != http.StatusCreated {
		t.Fatalf("register status=%d body=%s", w.Code, w.Body.String())
	}
	var reg devices.RegisterResponse
	if err := json.Unmarshal(w.Body.Bytes(), &reg); err != nil || reg.Tokens.AccessToken == "" {
		t.Fatalf("decode register: %v %+v", err, reg)
	}

	// 3. Refresh
	refBody, _ := json.Marshal(devices.RefreshRequest{RefreshToken: reg.Tokens.RefreshToken})
	w = httptest.NewRecorder()
	req = httptest.NewRequest(http.MethodPost, "/v1/auth/token/refresh", bytes.NewReader(refBody))
	req.Header.Set("Content-Type", "application/json")
	r.ServeHTTP(w, req)
	if w.Code != http.StatusOK {
		t.Fatalf("refresh status=%d body=%s", w.Code, w.Body.String())
	}
}

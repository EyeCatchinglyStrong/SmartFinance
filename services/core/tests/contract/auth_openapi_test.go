package contract

import (
	"bytes"
	"crypto/ed25519"
	"crypto/rand"
	"crypto/x509"
	"encoding/base64"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"path/filepath"
	"runtime"
	"testing"

	"github.com/getkin/kin-openapi/openapi3"
	"github.com/getkin/kin-openapi/openapi3filter"
	"github.com/getkin/kin-openapi/routers/gorillamux"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/tokens/jwt"
	v1 "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/controllers/v1"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/middleware"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/routes"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/usecase/admin"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/usecase/devices"
)

type contractJWTAdapter struct{ *jwt.Issuer }

func (a contractJWTAdapter) NewRefreshToken() (string, error) {
	return jwt.NewOpaqueRefreshToken()
}

type contractAdminVerifier struct{}

func (contractAdminVerifier) VerifyAdminToken(string) (*middleware.AdminVerifiedClaims, error) {
	return &middleware.AdminVerifiedClaims{
		UserID: "0193a1b2-0000-7000-8000-000000000001",
		Aud:    "admin",
		Role:   "admin",
	}, nil
}

func TestAuthAndAdminStats_OpenAPIContract(t *testing.T) {
	_, thisFile, _, ok := runtime.Caller(0)
	if !ok {
		t.Fatal("runtime.Caller failed")
	}
	specPath := filepath.Join(filepath.Dir(thisFile), "..", "..", "api", "openapi.yaml")

	loader := openapi3.NewLoader()
	doc, err := loader.LoadFromFile(specPath)
	if err != nil {
		t.Fatalf("load openapi.yaml: %v", err)
	}
	if err := doc.Validate(loader.Context); err != nil {
		t.Fatalf("validate openapi.yaml: %v", err)
	}
	doc.Servers = nil
	specRouter, err := gorillamux.NewRouter(doc)
	if err != nil {
		t.Fatalf("gorillamux router: %v", err)
	}

	iss, err := jwt.NewIssuer(jwt.Config{Env: "local"})
	if err != nil {
		t.Fatalf("jwt issuer: %v", err)
	}
	router := routes.SetupRouter(routes.RouterConfig{
		Env:                "local",
		DevicesCtrl:        v1.NewDevicesController(devices.NewService(nil, contractJWTAdapter{iss})),
		AdminStatsCtrl:     v1.NewAdminStatsController(admin.NewStatsService(nil)),
		AdminTokenVerifier: contractAdminVerifier{},
	})

	validateExchange := func(req *http.Request, expectedStatus int) *httptest.ResponseRecorder {
		t.Helper()
		w := httptest.NewRecorder()
		router.ServeHTTP(w, req)
		if w.Code != expectedStatus {
			t.Fatalf("%s %s: expected status %d, got %d body=%s",
				req.Method, req.URL.Path, expectedStatus, w.Code, w.Body.String())
		}

		route, pathParams, err := specRouter.FindRoute(req)
		if err != nil {
			t.Fatalf("FindRoute %s %s: %v", req.Method, req.URL.Path, err)
		}
		reqInput := &openapi3filter.RequestValidationInput{
			Request:    req,
			PathParams: pathParams,
			Route:      route,
			Options: &openapi3filter.Options{
				AuthenticationFunc: openapi3filter.NoopAuthenticationFunc,
			},
		}
		respInput := &openapi3filter.ResponseValidationInput{
			RequestValidationInput: reqInput,
			Status:                 w.Code,
			Header:                 w.Header(),
			Body:                   http.NoBody,
		}
		if w.Body.Len() > 0 {
			respInput.SetBodyBytes(w.Body.Bytes())
		}
		if err := openapi3filter.ValidateResponse(loader.Context, respInput); err != nil {
			t.Fatalf("ValidateResponse %s %s (%d): %v\nbody=%s",
				req.Method, req.URL.Path, w.Code, err, w.Body.String())
		}
		return w
	}

	// 1. POST /v1/devices/challenge -> 200
	chRec := validateExchange(httptest.NewRequest(http.MethodPost, "/v1/devices/challenge", nil), http.StatusOK)
	var ch devices.ChallengeResponse
	if err := json.Unmarshal(chRec.Body.Bytes(), &ch); err != nil {
		t.Fatalf("unmarshal challenge: %v", err)
	}

	// 2. POST /v1/devices/register -> 201
	pub, priv, _ := ed25519.GenerateKey(rand.Reader)
	spki, _ := x509.MarshalPKIXPublicKey(pub)
	sig := ed25519.Sign(priv, []byte(ch.Nonce))
	regPayload, _ := json.Marshal(devices.RegisterRequest{
		PublicKey:  base64.RawURLEncoding.EncodeToString(spki),
		Nonce:      ch.Nonce,
		Signature:  base64.RawURLEncoding.EncodeToString(sig),
		Platform:   "android",
		AppVersion: "0.1.0",
	})
	regReq := httptest.NewRequest(http.MethodPost, "/v1/devices/register", bytes.NewReader(regPayload))
	regReq.Header.Set("Content-Type", "application/json")
	regRec := validateExchange(regReq, http.StatusCreated)
	var reg devices.RegisterResponse
	if err := json.Unmarshal(regRec.Body.Bytes(), &reg); err != nil {
		t.Fatalf("unmarshal register: %v", err)
	}

	// 3. POST /v1/auth/token/refresh -> 200
	refPayload, _ := json.Marshal(devices.RefreshRequest{RefreshToken: reg.Tokens.RefreshToken})
	refReq := httptest.NewRequest(http.MethodPost, "/v1/auth/token/refresh", bytes.NewReader(refPayload))
	refReq.Header.Set("Content-Type", "application/json")
	validateExchange(refReq, http.StatusOK)

	// 4. GET /admin/v1/stats with admin token -> 200 AdminStats
	statsReq := httptest.NewRequest(http.MethodGet, "/admin/v1/stats", nil)
	statsReq.Header.Set("Authorization", "Bearer admin-tok")
	validateExchange(statsReq, http.StatusOK)
}

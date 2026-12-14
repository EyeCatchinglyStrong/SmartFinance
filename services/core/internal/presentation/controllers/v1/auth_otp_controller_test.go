package v1_test

import (
	"bytes"
	"context"
	"encoding/json"
	"errors"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"

	"github.com/gin-gonic/gin"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/tokens/jwt"
	v1 "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/controllers/v1"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/middleware"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/usecase/auth"
)

type otpTestVerifier struct{ *jwt.Issuer }

func (v otpTestVerifier) VerifyUserToken(token string) (*middleware.UserVerifiedClaims, error) {
	c, err := v.Verify(token)
	if err != nil {
		return nil, err
	}
	return &middleware.UserVerifiedClaims{
		DeviceID: c.DeviceID,
		UserID:   c.UserID,
		Role:     c.Role,
		IsGuest:  c.IsGuest(),
	}, nil
}

func TestAuthOTPController_EndToEnd(t *testing.T) {
	gin.SetMode(gin.TestMode)
	iss, err := jwt.NewIssuer(jwt.Config{Env: "local"})
	if err != nil {
		t.Fatalf("issuer: %v", err)
	}
	guestToken, _, err := iss.IssueGuest("0193a1b2-0000-7000-8000-000000000001")
	if err != nil {
		t.Fatalf("issue guest: %v", err)
	}

	ctrl := v1.NewAuthOTPController(auth.NewOTPService(auth.FakeOTPProvider{}, testJWTAdapter{iss}, true))

	r := gin.New()
	r.Use(middleware.Recovery())
	grp := r.Group("/v1", middleware.UserAuthMiddleware(otpTestVerifier{iss}))
	grp.GET("/auth/captcha", ctrl.Captcha)
	grp.POST("/auth/logout", ctrl.Logout)
	grp.POST("/auth/otp/send", ctrl.Send)
	grp.POST("/auth/otp/verify", ctrl.Verify)
	grp.GET("/me", ctrl.Me)

	// 1. Unauthorized without token
	w := httptest.NewRecorder()
	r.ServeHTTP(w, httptest.NewRequest(http.MethodPost, "/v1/auth/otp/send", bytes.NewReader([]byte(`{}`))))
	if w.Code != http.StatusUnauthorized {
		t.Fatalf("expected 401 without token, got %d", w.Code)
	}

	// 1b. Captcha with guest token -> 200
	w = httptest.NewRecorder()
	req := httptest.NewRequest(http.MethodGet, "/v1/auth/captcha", nil)
	req.Header.Set("Authorization", "Bearer "+guestToken)
	r.ServeHTTP(w, req)
	if w.Code != http.StatusOK {
		t.Fatalf("expected 200 on captcha, got %d body=%s", w.Code, w.Body.String())
	}

	// 1c. /v1/me with guest token -> 403 forbidden
	w = httptest.NewRecorder()
	req = httptest.NewRequest(http.MethodGet, "/v1/me", nil)
	req.Header.Set("Authorization", "Bearer "+guestToken)
	r.ServeHTTP(w, req)
	if w.Code != http.StatusForbidden {
		t.Fatalf("expected 403 on /v1/me for guest, got %d body=%s", w.Code, w.Body.String())
	}

	// 2. Send OTP -> 202
	sendBody, _ := json.Marshal(auth.SendOTPRequest{
		Phone:   "+989123456789",
		Channel: "sms",
		Captcha: "fake-captcha",
	})
	w = httptest.NewRecorder()
	req = httptest.NewRequest(http.MethodPost, "/v1/auth/otp/send", bytes.NewReader(sendBody))
	req.Header.Set("Content-Type", "application/json")
	req.Header.Set("Authorization", "Bearer "+guestToken)
	r.ServeHTTP(w, req)
	if w.Code != http.StatusAccepted {
		t.Fatalf("expected 202 on send, got %d body=%s", w.Code, w.Body.String())
	}

	// 3. Wrong code -> 422 with remaining_attempts
	wrongBody, _ := json.Marshal(auth.VerifyOTPRequest{Phone: "+989123456789", Code: "00000"})
	w = httptest.NewRecorder()
	req = httptest.NewRequest(http.MethodPost, "/v1/auth/otp/verify", bytes.NewReader(wrongBody))
	req.Header.Set("Content-Type", "application/json")
	req.Header.Set("Authorization", "Bearer "+guestToken)
	r.ServeHTTP(w, req)
	if w.Code != http.StatusUnprocessableEntity {
		t.Fatalf("expected 422 on wrong otp, got %d body=%s", w.Code, w.Body.String())
	}
	var otpErr struct {
		RemainingAttempts int `json:"remaining_attempts"`
	}
	if err := json.Unmarshal(w.Body.Bytes(), &otpErr); err != nil || otpErr.RemainingAttempts != 4 {
		t.Fatalf("expected remaining_attempts=4, got %s", w.Body.String())
	}

	// 4. Correct fake code 48213 -> 200 with user JWT
	okBody, _ := json.Marshal(auth.VerifyOTPRequest{Phone: "+989123456789", Code: "48213"})
	w = httptest.NewRecorder()
	req = httptest.NewRequest(http.MethodPost, "/v1/auth/otp/verify", bytes.NewReader(okBody))
	req.Header.Set("Content-Type", "application/json")
	req.Header.Set("Authorization", "Bearer "+guestToken)
	r.ServeHTTP(w, req)
	if w.Code != http.StatusOK {
		t.Fatalf("expected 200 on verify, got %d body=%s", w.Code, w.Body.String())
	}
	var resp auth.VerifyOTPResponse
	if err := json.Unmarshal(w.Body.Bytes(), &resp); err != nil || resp.Tokens.AccessToken == "" || resp.User.Role != "user" {
		t.Fatalf("unexpected verify response: %v %+v", err, resp)
	}

	// 5. /v1/me with user token -> 200
	w = httptest.NewRecorder()
	req = httptest.NewRequest(http.MethodGet, "/v1/me", nil)
	req.Header.Set("Authorization", "Bearer "+resp.Tokens.AccessToken)
	r.ServeHTTP(w, req)
	if w.Code != http.StatusOK {
		t.Fatalf("expected 200 on /v1/me for user, got %d body=%s", w.Code, w.Body.String())
	}

	// 6. /v1/auth/logout -> 204
	w = httptest.NewRecorder()
	req = httptest.NewRequest(http.MethodPost, "/v1/auth/logout", nil)
	req.Header.Set("Authorization", "Bearer "+resp.Tokens.AccessToken)
	r.ServeHTTP(w, req)
	if w.Code != http.StatusNoContent {
		t.Fatalf("expected 204 on logout, got %d body=%s", w.Code, w.Body.String())
	}
}

type failingOTPProvider struct{}

func (failingOTPProvider) Send(_ context.Context, _, _, _ string) error {
	return errors.New("gateway 503")
}

func TestAuthOTPController_Send_DeliveryUnavailableReturns503(t *testing.T) {
	gin.SetMode(gin.TestMode)
	iss, err := jwt.NewIssuer(jwt.Config{Env: "local"})
	if err != nil {
		t.Fatalf("issuer: %v", err)
	}
	guestToken, _, err := iss.IssueGuest("0193a1b2-0000-7000-8000-000000000099")
	if err != nil {
		t.Fatalf("issue guest: %v", err)
	}

	ctrl := v1.NewAuthOTPController(auth.NewOTPService(failingOTPProvider{}, testJWTAdapter{iss}, false))

	r := gin.New()
	r.Use(middleware.Recovery())
	grp := r.Group("/v1", middleware.UserAuthMiddleware(otpTestVerifier{iss}))
	grp.POST("/auth/otp/send", ctrl.Send)

	body, _ := json.Marshal(auth.SendOTPRequest{
		Phone:   "+989123456789",
		Channel: "sms",
		Captcha: "captcha",
	})
	w := httptest.NewRecorder()
	req := httptest.NewRequest(http.MethodPost, "/v1/auth/otp/send", bytes.NewReader(body))
	req.Header.Set("Content-Type", "application/json")
	req.Header.Set("Authorization", "Bearer "+guestToken)
	r.ServeHTTP(w, req)

	if w.Code != http.StatusServiceUnavailable {
		t.Fatalf("expected 503 on provider failure, got %d body=%s", w.Code, w.Body.String())
	}
	if !strings.Contains(w.Body.String(), "otp-delivery-unavailable") {
		t.Fatalf("expected otp-delivery-unavailable problem type, got %s", w.Body.String())
	}
}

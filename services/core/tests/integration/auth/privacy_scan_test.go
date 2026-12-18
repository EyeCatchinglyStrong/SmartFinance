package auth_test

import (
	"bytes"
	"crypto/ed25519"
	"crypto/rand"
	"encoding/base64"
	"encoding/json"
	"log/slog"
	"net/http"
	"net/http/httptest"
	"testing"

	"github.com/stretchr/testify/require"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/otp/redisstore"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/tokens/jwt"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/tokens/refresh_redis"
	v1 "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/controllers/v1"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/routes"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/usecase/auth"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/usecase/devices"
)

func TestAuthPrivacyScan_NoRawPhoneOTPorTokensInLogsOrRedis(t *testing.T) {
	var logBuf bytes.Buffer
	oldLogger := slog.Default()
	slog.SetDefault(slog.New(slog.NewJSONHandler(&logBuf, nil)))
	t.Cleanup(func() { slog.SetDefault(oldLogger) })

	rdb := newMemRedis()
	iss, err := jwt.NewIssuer(jwt.Config{Env: "local"})
	require.NoError(t, err)

	refStore, err := refresh_redis.NewStore(rdb)
	require.NoError(t, err)
	devSvc := devices.NewService(nil, jwtAdapter{iss}).WithRefreshStore(refreshAdapter{refStore})

	otpStore, err := redisstore.NewStore(rdb, []byte("test-phone-pepper-at-least-32-bytes"), []byte("test-otp-hmac-key-at-least-32-bytes"))
	require.NoError(t, err)
	otpProv := &capturingOTPProvider{}
	otpSvc := auth.NewOTPService(otpProv, jwtAdapter{iss}, false).WithStore(otpStore).WithRefreshStore(refreshAdapter{refStore})

	engine := routes.SetupRouter(routes.RouterConfig{
		Env:               "test",
		DevicesCtrl:       v1.NewDevicesController(devSvc),
		AuthOTPCtrl:       v1.NewAuthOTPController(otpSvc),
		UserTokenVerifier: jwtAdapter{iss},
	})

	// Register device
	w := httptest.NewRecorder()
	engine.ServeHTTP(w, httptest.NewRequest(http.MethodPost, "/v1/devices/challenge", nil))
	var ch devices.ChallengeResponse
	require.NoError(t, json.Unmarshal(w.Body.Bytes(), &ch))

	pub, priv, err := ed25519.GenerateKey(rand.Reader)
	require.NoError(t, err)
	regBody, _ := json.Marshal(devices.RegisterRequest{
		PublicKey:  base64.RawURLEncoding.EncodeToString(pub),
		Nonce:      ch.Nonce,
		Signature:  base64.RawURLEncoding.EncodeToString(ed25519.Sign(priv, []byte(ch.Nonce))),
		Platform:   "android",
		AppVersion: "1.0.0",
	})
	w = httptest.NewRecorder()
	req := httptest.NewRequest(http.MethodPost, "/v1/devices/register", bytes.NewReader(regBody))
	req.Header.Set("Content-Type", "application/json")
	engine.ServeHTTP(w, req)
	require.Equal(t, http.StatusCreated, w.Code)
	var reg devices.RegisterResponse
	require.NoError(t, json.Unmarshal(w.Body.Bytes(), &reg))

	// Send & verify OTP for synthetic test phone
	const testPhone = "+989123456789"
	sendBody, _ := json.Marshal(auth.SendOTPRequest{Phone: testPhone, Channel: "sms", Captcha: "solved"})
	w = httptest.NewRecorder()
	req = httptest.NewRequest(http.MethodPost, "/v1/auth/otp/send", bytes.NewReader(sendBody))
	req.Header.Set("Authorization", "Bearer "+reg.Tokens.AccessToken)
	req.Header.Set("Content-Type", "application/json")
	engine.ServeHTTP(w, req)
	require.Equal(t, http.StatusAccepted, w.Code)

	otpCode := otpProv.lastCode
	verBody, _ := json.Marshal(auth.VerifyOTPRequest{Phone: testPhone, Code: otpCode})
	w = httptest.NewRecorder()
	req = httptest.NewRequest(http.MethodPost, "/v1/auth/otp/verify", bytes.NewReader(verBody))
	req.Header.Set("Authorization", "Bearer "+reg.Tokens.AccessToken)
	req.Header.Set("Content-Type", "application/json")
	engine.ServeHTTP(w, req)
	require.Equal(t, http.StatusOK, w.Code)
	var verResp struct {
		Tokens devices.TokenPair `json:"tokens"`
	}
	require.NoError(t, json.Unmarshal(w.Body.Bytes(), &verResp))

	// Rotate both guest and user refresh tokens to ensure grace-window storage never leaks raw tokens.
	guestRefBody, _ := json.Marshal(devices.RefreshRequest{RefreshToken: reg.Tokens.RefreshToken})
	w = httptest.NewRecorder()
	req = httptest.NewRequest(http.MethodPost, "/v1/auth/token/refresh", bytes.NewReader(guestRefBody))
	req.Header.Set("Content-Type", "application/json")
	engine.ServeHTTP(w, req)
	require.Equal(t, http.StatusOK, w.Code)
	var guestRefResp devices.TokenPair
	require.NoError(t, json.Unmarshal(w.Body.Bytes(), &guestRefResp))

	userRefBody, _ := json.Marshal(devices.RefreshRequest{RefreshToken: verResp.Tokens.RefreshToken})
	w = httptest.NewRecorder()
	req = httptest.NewRequest(http.MethodPost, "/v1/auth/token/refresh", bytes.NewReader(userRefBody))
	req.Header.Set("Content-Type", "application/json")
	engine.ServeHTTP(w, req)
	require.Equal(t, http.StatusOK, w.Code)
	var userRefResp devices.TokenPair
	require.NoError(t, json.Unmarshal(w.Body.Bytes(), &userRefResp))

	// Scan captured logs and all Redis keys/values for sensitive strings.
	forbidden := []string{
		"09123456789",
		"+989123456789",
		"989123456789",
		"۰۹۱۲۳۴۵۶۷۸۹",
		otpCode,
		reg.Tokens.RefreshToken,
		reg.Tokens.AccessToken,
		verResp.Tokens.RefreshToken,
		verResp.Tokens.AccessToken,
		guestRefResp.RefreshToken,
		guestRefResp.AccessToken,
		userRefResp.RefreshToken,
		userRefResp.AccessToken,
	}

	logs := logBuf.String()
	for _, secret := range forbidden {
		require.NotContains(t, logs, secret, "captured logs leaked %q", secret)
	}

	rdb.mu.Lock()
	defer rdb.mu.Unlock()
	for k, h := range rdb.hashes {
		for _, secret := range forbidden {
			require.NotContains(t, k, secret, "redis key leaked %q", secret)
			for fk, fv := range h {
				require.NotContains(t, fk, secret, "redis field key leaked %q", secret)
				require.NotContains(t, fv, secret, "redis field value leaked %q", secret)
			}
		}
	}
	for k, v := range rdb.kv {
		for _, secret := range forbidden {
			require.NotContains(t, k, secret, "redis kv key leaked %q", secret)
			require.NotContains(t, v, secret, "redis kv value leaked %q", secret)
		}
	}
}

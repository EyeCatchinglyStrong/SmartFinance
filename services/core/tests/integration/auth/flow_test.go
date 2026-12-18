package auth_test

import (
	"bytes"
	"context"
	"crypto/ed25519"
	"crypto/rand"
	"encoding/base64"
	"encoding/json"
	"errors"
	"fmt"
	"net/http"
	"net/http/httptest"
	"sync"
	"testing"
	"time"

	"github.com/redis/go-redis/v9"
	"github.com/stretchr/testify/require"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/otp/redisstore"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/tokens/jwt"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/tokens/refresh_redis"
	v1 "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/controllers/v1"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/middleware"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/routes"
	adminUseCase "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/usecase/admin"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/usecase/auth"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/usecase/devices"
)

type memRedis struct {
	mu     sync.Mutex
	hashes map[string]map[string]string
	kv     map[string]string
}

func newMemRedis() *memRedis {
	return &memRedis{
		hashes: make(map[string]map[string]string),
		kv:     make(map[string]string),
	}
}

func (m *memRedis) HGetAll(_ context.Context, key string) *redis.MapStringStringCmd {
	m.mu.Lock()
	defer m.mu.Unlock()
	src := m.hashes[key]
	cp := make(map[string]string, len(src))
	for k, v := range src {
		cp[k] = v
	}
	return redis.NewMapStringStringResult(cp, nil)
}

func (m *memRedis) HSet(_ context.Context, key string, values ...any) *redis.IntCmd {
	m.mu.Lock()
	defer m.mu.Unlock()
	h, ok := m.hashes[key]
	if !ok {
		h = make(map[string]string)
		m.hashes[key] = h
	}
	if len(values) == 1 {
		if mp, ok := values[0].(map[string]any); ok {
			for k, v := range mp {
				h[k] = fmt.Sprint(v)
			}
			return redis.NewIntResult(int64(len(mp)), nil)
		}
	}
	for i := 0; i+1 < len(values); i += 2 {
		h[fmt.Sprint(values[i])] = fmt.Sprint(values[i+1])
	}
	return redis.NewIntResult(int64(len(values)/2), nil)
}

func (m *memRedis) HSetNX(_ context.Context, key, field string, value any) *redis.BoolCmd {
	m.mu.Lock()
	defer m.mu.Unlock()
	h, ok := m.hashes[key]
	if !ok {
		h = make(map[string]string)
		m.hashes[key] = h
	}
	if _, exists := h[field]; exists {
		return redis.NewBoolResult(false, nil)
	}
	h[field] = fmt.Sprint(value)
	return redis.NewBoolResult(true, nil)
}

func (m *memRedis) HIncrBy(_ context.Context, key, field string, incr int64) *redis.IntCmd {
	m.mu.Lock()
	defer m.mu.Unlock()
	h, ok := m.hashes[key]
	if !ok {
		h = make(map[string]string)
		m.hashes[key] = h
	}
	var cur int64
	if s := h[field]; s != "" {
		_, _ = json.Marshal(s)
		for _, ch := range s {
			if ch >= '0' && ch <= '9' {
				cur = cur*10 + int64(ch-'0')
			}
		}
	}
	cur += incr
	h[field] = string(rune('0' + cur))
	return redis.NewIntResult(cur, nil)
}

func (m *memRedis) Expire(_ context.Context, _ string, _ time.Duration) *redis.BoolCmd {
	return redis.NewBoolResult(true, nil)
}

func (m *memRedis) Del(_ context.Context, keys ...string) *redis.IntCmd {
	m.mu.Lock()
	defer m.mu.Unlock()
	var n int64
	for _, k := range keys {
		if _, ok := m.hashes[k]; ok {
			delete(m.hashes, k)
			n++
		}
		if _, ok := m.kv[k]; ok {
			delete(m.kv, k)
			n++
		}
	}
	return redis.NewIntResult(n, nil)
}

func (m *memRedis) Set(_ context.Context, key string, value any, _ time.Duration) *redis.StatusCmd {
	m.mu.Lock()
	defer m.mu.Unlock()
	m.kv[key] = value.(string)
	return redis.NewStatusResult("OK", nil)
}

func (m *memRedis) SetNX(_ context.Context, key string, value any, _ time.Duration) *redis.BoolCmd {
	m.mu.Lock()
	defer m.mu.Unlock()
	if _, exists := m.kv[key]; exists {
		return redis.NewBoolResult(false, nil)
	}
	m.kv[key] = value.(string)
	return redis.NewBoolResult(true, nil)
}

func (m *memRedis) Get(_ context.Context, key string) *redis.StringCmd {
	m.mu.Lock()
	defer m.mu.Unlock()
	v, ok := m.kv[key]
	if !ok {
		return redis.NewStringResult("", redis.Nil)
	}
	return redis.NewStringResult(v, nil)
}

func (m *memRedis) Exists(_ context.Context, keys ...string) *redis.IntCmd {
	m.mu.Lock()
	defer m.mu.Unlock()
	var n int64
	for _, k := range keys {
		if _, ok := m.kv[k]; ok {
			n++
		}
	}
	return redis.NewIntResult(n, nil)
}

type capturingOTPProvider struct {
	mu       sync.Mutex
	lastCode string
	failErr  error
}

func (p *capturingOTPProvider) Send(_ context.Context, _, _, code string) error {
	p.mu.Lock()
	defer p.mu.Unlock()
	if p.failErr != nil {
		return p.failErr
	}
	p.lastCode = code
	return nil
}

type jwtAdapter struct{ *jwt.Issuer }

func (a jwtAdapter) NewRefreshToken() (string, error) { return jwt.NewOpaqueRefreshToken() }
func (a jwtAdapter) VerifyUserToken(tok string) (*middleware.UserVerifiedClaims, error) {
	c, err := a.Verify(tok)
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

type refreshAdapter struct{ *refresh_redis.Store }

func (a refreshAdapter) Rotate(ctx context.Context, rawToken, nextToken string, ttl time.Duration, now time.Time) (string, string, string, string, error) {
	res, err := a.Store.Rotate(ctx, rawToken, nextToken, ttl, now)
	if err != nil {
		return "", "", "", "", err
	}
	return res.DeviceID, res.UserID, res.FamilyID, res.NextToken, nil
}

type stubAdminStatsRepo struct{}

func (stubAdminStatsRepo) AggregateCounts(_ context.Context) (int64, int64, int64, error) {
	return 1, 0, 1, nil
}

type stubAdminVerifier struct{}

func (stubAdminVerifier) VerifyAdminToken(token string) (*middleware.AdminVerifiedClaims, error) {
	if token == "admin-ok" {
		return &middleware.AdminVerifiedClaims{
			UserID:      "adm-1",
			Aud:         "admin",
			Role:        "admin",
			Permissions: []string{"stats_viewer"},
		}, nil
	}
	return nil, errors.New("invalid admin token")
}

func TestAuthFlow_EndToEnd(t *testing.T) {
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
		Env:                "test",
		DevicesCtrl:        v1.NewDevicesController(devSvc),
		AuthOTPCtrl:        v1.NewAuthOTPController(otpSvc),
		AdminStatsCtrl:     v1.NewAdminStatsController(adminUseCase.NewStatsService(stubAdminStatsRepo{})),
		AdminTokenVerifier: stubAdminVerifier{},
		UserTokenVerifier:  jwtAdapter{iss},
	})

	// 1. Challenge -> 200
	w := httptest.NewRecorder()
	engine.ServeHTTP(w, httptest.NewRequest(http.MethodPost, "/v1/devices/challenge", nil))
	require.Equal(t, http.StatusOK, w.Code)
	var chResp devices.ChallengeResponse
	require.NoError(t, json.Unmarshal(w.Body.Bytes(), &chResp))

	// 2. Register device with Ed25519 signature -> 201
	pub, priv, err := ed25519.GenerateKey(rand.Reader)
	require.NoError(t, err)
	sig := ed25519.Sign(priv, []byte(chResp.Nonce))
	regBody, _ := json.Marshal(devices.RegisterRequest{
		PublicKey:  base64.RawURLEncoding.EncodeToString(pub),
		Nonce:      chResp.Nonce,
		Signature:  base64.RawURLEncoding.EncodeToString(sig),
		Platform:   "android",
		AppVersion: "1.0.0",
	})
	w = httptest.NewRecorder()
	req := httptest.NewRequest(http.MethodPost, "/v1/devices/register", bytes.NewReader(regBody))
	req.Header.Set("Content-Type", "application/json")
	engine.ServeHTTP(w, req)
	require.Equal(t, http.StatusCreated, w.Code)
	var regResp devices.RegisterResponse
	require.NoError(t, json.Unmarshal(w.Body.Bytes(), &regResp))
	guestTok := regResp.Tokens.AccessToken

	// Reused nonce -> 401
	w = httptest.NewRecorder()
	req = httptest.NewRequest(http.MethodPost, "/v1/devices/register", bytes.NewReader(regBody))
	req.Header.Set("Content-Type", "application/json")
	engine.ServeHTTP(w, req)
	require.Equal(t, http.StatusUnauthorized, w.Code)

	// 3. Refresh token -> 200
	refBody, _ := json.Marshal(devices.RefreshRequest{RefreshToken: regResp.Tokens.RefreshToken})
	w = httptest.NewRecorder()
	req = httptest.NewRequest(http.MethodPost, "/v1/auth/token/refresh", bytes.NewReader(refBody))
	req.Header.Set("Content-Type", "application/json")
	engine.ServeHTTP(w, req)
	require.Equal(t, http.StatusOK, w.Code)

	// 4. /v1/me as guest -> 403
	w = httptest.NewRecorder()
	req = httptest.NewRequest(http.MethodGet, "/v1/me", nil)
	req.Header.Set("Authorization", "Bearer "+guestTok)
	engine.ServeHTTP(w, req)
	require.Equal(t, http.StatusForbidden, w.Code)

	// 5. Captcha -> 200
	w = httptest.NewRecorder()
	req = httptest.NewRequest(http.MethodGet, "/v1/auth/captcha", nil)
	req.Header.Set("Authorization", "Bearer "+guestTok)
	engine.ServeHTTP(w, req)
	require.Equal(t, http.StatusOK, w.Code)

	// 6. Send OTP -> 202, immediate resend -> 429
	sendBody, _ := json.Marshal(auth.SendOTPRequest{Phone: "+989123456789", Channel: "sms", Captcha: "solved"})
	w = httptest.NewRecorder()
	req = httptest.NewRequest(http.MethodPost, "/v1/auth/otp/send", bytes.NewReader(sendBody))
	req.Header.Set("Authorization", "Bearer "+guestTok)
	req.Header.Set("Content-Type", "application/json")
	engine.ServeHTTP(w, req)
	require.Equal(t, http.StatusAccepted, w.Code)

	w = httptest.NewRecorder()
	req = httptest.NewRequest(http.MethodPost, "/v1/auth/otp/send", bytes.NewReader(sendBody))
	req.Header.Set("Authorization", "Bearer "+guestTok)
	req.Header.Set("Content-Type", "application/json")
	engine.ServeHTTP(w, req)
	require.Equal(t, http.StatusTooManyRequests, w.Code)

	// 7. Verify OTP -> 200 user JWT
	verBody, _ := json.Marshal(auth.VerifyOTPRequest{Phone: "+989123456789", Code: otpProv.lastCode})
	w = httptest.NewRecorder()
	req = httptest.NewRequest(http.MethodPost, "/v1/auth/otp/verify", bytes.NewReader(verBody))
	req.Header.Set("Authorization", "Bearer "+guestTok)
	req.Header.Set("Content-Type", "application/json")
	engine.ServeHTTP(w, req)
	require.Equal(t, http.StatusOK, w.Code)
	var verResp struct {
		Tokens struct {
			AccessToken  string `json:"access_token"`
			RefreshToken string `json:"refresh_token"`
		} `json:"tokens"`
	}
	require.NoError(t, json.Unmarshal(w.Body.Bytes(), &verResp))
	userTok := verResp.Tokens.AccessToken

	// 7b. Refreshing user's OTP-issued refresh token preserves user claims (not downgraded to guest).
	userRefBody, _ := json.Marshal(devices.RefreshRequest{RefreshToken: verResp.Tokens.RefreshToken})
	w = httptest.NewRecorder()
	req = httptest.NewRequest(http.MethodPost, "/v1/auth/token/refresh", bytes.NewReader(userRefBody))
	req.Header.Set("Content-Type", "application/json")
	engine.ServeHTTP(w, req)
	require.Equal(t, http.StatusOK, w.Code)
	var userRefResp devices.TokenPair
	require.NoError(t, json.Unmarshal(w.Body.Bytes(), &userRefResp))
	require.NotEmpty(t, userRefResp.AccessToken)
	userTok = userRefResp.AccessToken

	// 8. /v1/me as user -> 200 masked phone
	w = httptest.NewRecorder()
	req = httptest.NewRequest(http.MethodGet, "/v1/me", nil)
	req.Header.Set("Authorization", "Bearer "+userTok)
	engine.ServeHTTP(w, req)
	require.Equal(t, http.StatusOK, w.Code)
	require.Contains(t, w.Body.String(), "0912***6789")

	// 9. /admin/v1/stats with user JWT -> 401; with admin JWT -> 200
	w = httptest.NewRecorder()
	req = httptest.NewRequest(http.MethodGet, "/admin/v1/stats", nil)
	req.Header.Set("Authorization", "Bearer "+userTok)
	engine.ServeHTTP(w, req)
	require.Equal(t, http.StatusUnauthorized, w.Code)

	w = httptest.NewRecorder()
	req = httptest.NewRequest(http.MethodGet, "/admin/v1/stats", nil)
	req.Header.Set("Authorization", "Bearer admin-ok")
	engine.ServeHTTP(w, req)
	require.Equal(t, http.StatusOK, w.Code)

	// 10. Logout -> 204
	w = httptest.NewRecorder()
	req = httptest.NewRequest(http.MethodPost, "/v1/auth/logout", nil)
	req.Header.Set("Authorization", "Bearer "+userTok)
	engine.ServeHTTP(w, req)
	require.Equal(t, http.StatusNoContent, w.Code)
}

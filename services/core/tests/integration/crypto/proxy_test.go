package crypto_test

import (
	"bytes"
	"context"
	"errors"
	"io"
	"net/http"
	"net/http/httptest"
	"os"
	"path/filepath"
	"strings"
	"sync"
	"sync/atomic"
	"testing"
	"time"

	"github.com/getkin/kin-openapi/openapi3"
	"github.com/getkin/kin-openapi/openapi3filter"
	"github.com/getkin/kin-openapi/routers/gorillamux"
	"github.com/gin-gonic/gin"

	ports "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports/crypto"
	infraCrypto "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/crypto"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/crypto/address"
	v1 "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/controllers/v1"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/middleware"
	cryptoUseCase "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/usecase/crypto"
)

func findOpenAPI(t *testing.T) string {
	t.Helper()
	dir, err := os.Getwd()
	if err == nil {
		for i := 0; i < 6; i++ {
			candidate := filepath.Join(dir, "services", "core", "api", "openapi.yaml")
			if _, err := os.Stat(candidate); err == nil {
				return candidate
			}
			candidate2 := filepath.Join(dir, "api", "openapi.yaml")
			if _, err := os.Stat(candidate2); err == nil {
				return candidate2
			}
			parent := filepath.Dir(dir)
			if parent == dir {
				break
			}
			dir = parent
		}
	}
	t.Fatalf("could not find openapi.yaml")
	return ""
}

type countingBalanceProvider struct {
	callCount int64
	sleep     time.Duration
	fail      bool
}

func (p *countingBalanceProvider) GetBalances(ctx context.Context, chain, network, address string) ([]ports.AssetBalance, error) {
	atomic.AddInt64(&p.callCount, 1)
	if p.sleep > 0 {
		time.Sleep(p.sleep)
	}
	if p.fail {
		return nil, errors.New("provider failure")
	}
	return []ports.AssetBalance{
		{Symbol: "ETH", ContractAddress: nil, BalanceRaw: "2500000000000000000", Decimals: 18},
	}, nil
}

type countingPriceProvider struct {
	callCount int64
	fail      bool
}

func (p *countingPriceProvider) GetPrices(ctx context.Context, symbols []string) ([]ports.CryptoPrice, error) {
	atomic.AddInt64(&p.callCount, 1)
	if p.fail {
		return nil, errors.New("coingecko failure")
	}
	return []ports.CryptoPrice{
		{Symbol: "BTC", USDCents: "6800000", Change24hBP: 150},
		{Symbol: "ETH", USDCents: "350000", Change24hBP: 200},
	}, nil
}

type countingRateProvider struct {
	callCount int64
	fail      bool
}

func (p *countingRateProvider) GetUSDTIRRRate(ctx context.Context) (string, error) {
	atomic.AddInt64(&p.callCount, 1)
	if p.fail {
		return "", errors.New("nobitex failure")
	}
	return "670000", nil
}

// tokenAsDeviceVerifier accepts any bearer token and uses its text as the
// device id, so a test picks its rate-limit bucket with the token.
type tokenAsDeviceVerifier struct{}

func (tokenAsDeviceVerifier) VerifyUserToken(token string) (*middleware.UserVerifiedClaims, error) {
	return &middleware.UserVerifiedClaims{DeviceID: token, Role: "guest", IsGuest: true}, nil
}

func setupTestProxyRouter(
	bal ports.BalanceProvider,
	price ports.PriceProvider,
	rate ports.IRRRateProvider,
	cache ports.CryptoCache,
	limiter *infraCrypto.DeviceRateLimiter,
) *gin.Engine {
	gin.SetMode(gin.TestMode)
	if cache == nil {
		cache = infraCrypto.NewMemoryCryptoCache()
	}
	if limiter == nil {
		limiter = infraCrypto.NewDeviceRateLimiter()
	}

	valAdapter := address.NewValidatorAdapter()
	balUC := cryptoUseCase.NewBalancesUseCase(bal, bal, bal, valAdapter, cache, nil)
	priceUC := cryptoUseCase.NewPricesUseCase(price, rate, cache, nil)
	ctrl := v1.NewCryptoController(balUC, priceUC, limiter)

	r := gin.New()
	r.Use(middleware.RequestID())
	r.Use(middleware.Localization())
	r.Use(middleware.Recovery())

	g := r.Group("/v1/crypto", middleware.UserAuthMiddleware(tokenAsDeviceVerifier{}))
	g.POST("/balances", ctrl.GetBalances)
	g.GET("/prices", ctrl.GetPrices)

	return r
}

func TestCryptoProxy_SingleflightCoalescing(t *testing.T) {
	provider := &countingBalanceProvider{sleep: 30 * time.Millisecond}
	cache := infraCrypto.NewMemoryCryptoCache()
	router := setupTestProxyRouter(provider, nil, nil, cache, nil)

	const concurrency = 20
	var wg sync.WaitGroup
	wg.Add(concurrency)

	reqBody := `{"wallets":[{"chain":"evm","network":"ethereum","address":"0x52908400098527886E0F7030069857D2E4169EE7"}]}`

	responses := make([]int, concurrency)
	for i := 0; i < concurrency; i++ {
		go func(idx int) {
			defer wg.Done()
			req := httptest.NewRequest(http.MethodPost, "http://localhost:8080/v1/crypto/balances", bytes.NewBufferString(reqBody))
			req.Header.Set("Content-Type", "application/json")
			req.Header.Set("Authorization", "Bearer singleflight-device")
			w := httptest.NewRecorder()
			router.ServeHTTP(w, req)
			responses[idx] = w.Code
		}(i)
	}

	wg.Wait()

	for i, code := range responses {
		if code != http.StatusOK {
			t.Fatalf("request %d failed with code %d", i, code)
		}
	}

	calls := atomic.LoadInt64(&provider.callCount)
	// Singleflight should coalesce 20 concurrent requests into 1 provider call
	if calls > 2 {
		t.Errorf("expected at most 1-2 provider calls under concurrency, got %d", calls)
	}
}

func TestCryptoProxy_CacheHitPerformance(t *testing.T) {
	provider := &countingBalanceProvider{sleep: 50 * time.Millisecond}
	cache := infraCrypto.NewMemoryCryptoCache()
	router := setupTestProxyRouter(provider, nil, nil, cache, nil)

	reqBody := `{"wallets":[{"chain":"evm","network":"ethereum","address":"0x52908400098527886E0F7030069857D2E4169EE7"}]}`

	// First request populates cache
	req1 := httptest.NewRequest(http.MethodPost, "http://localhost:8080/v1/crypto/balances", bytes.NewBufferString(reqBody))
	req1.Header.Set("Content-Type", "application/json")
	req1.Header.Set("Authorization", "Bearer token-1")
	w1 := httptest.NewRecorder()
	router.ServeHTTP(w1, req1)
	if w1.Code != http.StatusOK {
		t.Fatalf("initial request failed: %d", w1.Code)
	}

	// Second request must be a cache hit and return in < 10ms
	start := time.Now()
	req2 := httptest.NewRequest(http.MethodPost, "http://localhost:8080/v1/crypto/balances", bytes.NewBufferString(reqBody))
	req2.Header.Set("Content-Type", "application/json")
	req2.Header.Set("Authorization", "Bearer token-2")
	w2 := httptest.NewRecorder()
	router.ServeHTTP(w2, req2)
	elapsed := time.Since(start)

	if w2.Code != http.StatusOK {
		t.Fatalf("cached request failed: %d", w2.Code)
	}
	if elapsed > 15*time.Millisecond {
		t.Errorf("cache hit took too long: %v (expected < 10-15ms)", elapsed)
	}
	if calls := atomic.LoadInt64(&provider.callCount); calls != 1 {
		t.Errorf("expected exactly 1 provider call, got %d", calls)
	}
}

func TestCryptoProxy_StaleFallback(t *testing.T) {
	provider := &countingBalanceProvider{fail: false}
	cache := infraCrypto.NewMemoryCryptoCache()
	router := setupTestProxyRouter(provider, nil, nil, cache, nil)

	reqBody := `{"wallets":[{"chain":"evm","network":"ethereum","address":"0x52908400098527886E0F7030069857D2E4169EE7"}]}`

	// Populate cache
	req1 := httptest.NewRequest(http.MethodPost, "http://localhost:8080/v1/crypto/balances", bytes.NewBufferString(reqBody))
	req1.Header.Set("Content-Type", "application/json")
	req1.Header.Set("Authorization", "Bearer token-1")
	w1 := httptest.NewRecorder()
	router.ServeHTTP(w1, req1)

	// Now make provider fail
	provider.fail = true

	// Simulate cache entry becoming stale by manually updating cache with short TTL or expired fresh TTL
	cacheKey := infraCrypto.HashWalletKey("ethereum", "0x52908400098527886E0F7030069857D2E4169EE7")
	now := time.Now().UTC()
	staleResult := &ports.WalletBalanceResult{
		Index:     0,
		Status:    "ok",
		IsStale:   false,
		FetchedAt: &now,
		Assets: []ports.AssetBalance{
			{Symbol: "ETH", ContractAddress: nil, BalanceRaw: "2500000000000000000", Decimals: 18},
		},
	}
	// Expired freshTTL (-1s), but valid staleTTL (1h)
	_ = cache.SetBalance(context.Background(), cacheKey, staleResult, -1*time.Second, 1*time.Hour)

	req2 := httptest.NewRequest(http.MethodPost, "http://localhost:8080/v1/crypto/balances", bytes.NewBufferString(reqBody))
	req2.Header.Set("Content-Type", "application/json")
	req2.Header.Set("Authorization", "Bearer token-2")
	w2 := httptest.NewRecorder()
	router.ServeHTTP(w2, req2)

	if w2.Code != http.StatusOK {
		t.Fatalf("expected 200 with stale fallback, got %d: %s", w2.Code, w2.Body.String())
	}
	if w2.Header().Get("X-Cache-Stale") != "true" {
		t.Errorf("expected X-Cache-Stale: true header, got %q", w2.Header().Get("X-Cache-Stale"))
	}
}

func TestCryptoProxy_ProviderUnavailable_503(t *testing.T) {
	provider := &countingBalanceProvider{fail: true}
	cache := infraCrypto.NewMemoryCryptoCache()
	router := setupTestProxyRouter(provider, nil, nil, cache, nil)

	reqBody := `{"wallets":[{"chain":"evm","network":"ethereum","address":"0x52908400098527886E0F7030069857D2E4169EE7"}]}`
	req := httptest.NewRequest(http.MethodPost, "http://localhost:8080/v1/crypto/balances", bytes.NewBufferString(reqBody))
	req.Header.Set("Content-Type", "application/json")
	req.Header.Set("Authorization", "Bearer token-1")
	w := httptest.NewRecorder()
	router.ServeHTTP(w, req)

	if w.Code != http.StatusServiceUnavailable {
		t.Fatalf("expected 503 Service Unavailable, got %d: %s", w.Code, w.Body.String())
	}
}

func TestCryptoProxy_OpenAPIContractValidation(t *testing.T) {
	openAPIPath := findOpenAPI(t)
	loader := openapi3.NewLoader()
	loader.IsExternalRefsAllowed = true
	doc, err := loader.LoadFromFile(openAPIPath)
	if err != nil {
		t.Fatalf("failed to load openapi.yaml: %v", err)
	}
	openAPIRouter, err := gorillamux.NewRouter(doc)
	if err != nil {
		t.Fatalf("failed to create openapi router: %v", err)
	}

	balProv := &countingBalanceProvider{}
	priceProv := &countingPriceProvider{}
	rateProv := &countingRateProvider{}
	router := setupTestProxyRouter(balProv, priceProv, rateProv, nil, nil)

	// Validate /v1/crypto/prices
	reqPrices := httptest.NewRequest(http.MethodGet, "http://localhost:8080/v1/crypto/prices?symbols=BTC,ETH", nil)
	reqPrices.Header.Set("Authorization", "Bearer valid-token")
	wPrices := httptest.NewRecorder()
	router.ServeHTTP(wPrices, reqPrices)

	if wPrices.Code != http.StatusOK {
		t.Fatalf("expected 200, got %d: %s", wPrices.Code, wPrices.Body.String())
	}

	routePrices, pathParamsPrices, err := openAPIRouter.FindRoute(reqPrices)
	if err != nil {
		t.Fatalf("prices route not found in openapi: %v", err)
	}
	respValPrices := &openapi3filter.ResponseValidationInput{
		RequestValidationInput: &openapi3filter.RequestValidationInput{
			Request:    reqPrices,
			PathParams: pathParamsPrices,
			Route:      routePrices,
		},
		Status: wPrices.Code,
		Header: wPrices.Header(),
		Body:   io.NopCloser(bytes.NewReader(wPrices.Body.Bytes())),
	}
	if err := openapi3filter.ValidateResponse(context.Background(), respValPrices); err != nil {
		t.Fatalf("prices openapi validation error: %v", err)
	}

	// Validate /v1/crypto/balances
	balBody := `{"wallets":[{"chain":"evm","network":"ethereum","address":"0x52908400098527886E0F7030069857D2E4169EE7"}]}`
	reqBal := httptest.NewRequest(http.MethodPost, "http://localhost:8080/v1/crypto/balances", strings.NewReader(balBody))
	reqBal.Header.Set("Content-Type", "application/json")
	reqBal.Header.Set("Authorization", "Bearer valid-token")
	wBal := httptest.NewRecorder()
	router.ServeHTTP(wBal, reqBal)

	if wBal.Code != http.StatusOK {
		t.Fatalf("expected 200 for balances, got %d: %s", wBal.Code, wBal.Body.String())
	}

	routeBal, pathParamsBal, err := openAPIRouter.FindRoute(reqBal)
	if err != nil {
		t.Fatalf("balances route not found in openapi: %v", err)
	}
	respValBal := &openapi3filter.ResponseValidationInput{
		RequestValidationInput: &openapi3filter.RequestValidationInput{
			Request:    reqBal,
			PathParams: pathParamsBal,
			Route:      routeBal,
		},
		Status: wBal.Code,
		Header: wBal.Header(),
		Body:   io.NopCloser(bytes.NewReader(wBal.Body.Bytes())),
	}
	if err := openapi3filter.ValidateResponse(context.Background(), respValBal); err != nil {
		t.Fatalf("balances openapi validation error: %v", err)
	}
}

func TestCryptoProxy_RateLimit429_And_InvalidPairing422(t *testing.T) {
	balProv := &countingBalanceProvider{}
	limiter := infraCrypto.NewDeviceRateLimiter()
	router := setupTestProxyRouter(balProv, nil, nil, nil, limiter)

	t.Run("422 on mismatched chain/network pairing", func(t *testing.T) {
		badBody := `{"wallets":[{"chain":"evm","network":"tron","address":"0x52908400098527886E0F7030069857D2E4169EE7"}]}`
		req := httptest.NewRequest(http.MethodPost, "http://localhost:8080/v1/crypto/balances", strings.NewReader(badBody))
		req.Header.Set("Content-Type", "application/json")
		req.Header.Set("Authorization", "Bearer token-pair")
		w := httptest.NewRecorder()
		router.ServeHTTP(w, req)
		if w.Code != http.StatusUnprocessableEntity {
			t.Fatalf("expected 422 for mismatched chain/network, got %d: %s", w.Code, w.Body.String())
		}
	})

	t.Run("429 when device exceeds 30/h balances limit", func(t *testing.T) {
		body := `{"wallets":[{"chain":"evm","network":"ethereum","address":"0x52908400098527886E0F7030069857D2E4169EE7"}]}`
		var lastCode int
		for i := 0; i < 31; i++ {
			req := httptest.NewRequest(http.MethodPost, "http://localhost:8080/v1/crypto/balances", strings.NewReader(body))
			req.Header.Set("Content-Type", "application/json")
			req.Header.Set("Authorization", "Bearer rate-limit-device")
			w := httptest.NewRecorder()
			router.ServeHTTP(w, req)
			lastCode = w.Code
		}
		if lastCode != http.StatusTooManyRequests {
			t.Fatalf("expected 429 on 31st request, got %d", lastCode)
		}
	})
}

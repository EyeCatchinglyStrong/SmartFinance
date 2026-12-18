package v1_test

import (
	"bytes"
	"context"
	"errors"
	"io"
	"net/http"
	"net/http/httptest"
	"strconv"
	"testing"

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

type mockBalanceProvider struct {
	balancesFn func(ctx context.Context, chain, network, address string) ([]ports.AssetBalance, error)
}

func (m *mockBalanceProvider) GetBalances(ctx context.Context, chain, network, address string) ([]ports.AssetBalance, error) {
	if m.balancesFn != nil {
		return m.balancesFn(ctx, chain, network, address)
	}
	return []ports.AssetBalance{}, nil
}

type mockPriceProvider struct {
	pricesFn func(ctx context.Context, symbols []string) ([]ports.CryptoPrice, error)
}

func (m *mockPriceProvider) GetPrices(ctx context.Context, symbols []string) ([]ports.CryptoPrice, error) {
	if m.pricesFn != nil {
		return m.pricesFn(ctx, symbols)
	}
	return []ports.CryptoPrice{}, nil
}

type mockRateProvider struct {
	rateFn func(ctx context.Context) (string, error)
}

func (m *mockRateProvider) GetUSDTIRRRate(ctx context.Context) (string, error) {
	if m.rateFn != nil {
		return m.rateFn(ctx)
	}
	return "672500", nil
}

// tokenAsDeviceVerifier accepts any token except "invalid" and uses the token
// text as the device id, so a test picks its rate-limit bucket with the bearer.
type tokenAsDeviceVerifier struct{}

func (tokenAsDeviceVerifier) VerifyUserToken(token string) (*middleware.UserVerifiedClaims, error) {
	if token == "invalid" {
		return nil, errors.New("bad token")
	}
	return &middleware.UserVerifiedClaims{DeviceID: token, Role: "guest", IsGuest: true}, nil
}

func setupCryptoRouter(
	balProvider ports.BalanceProvider,
	priceProvider ports.PriceProvider,
	rateProvider ports.IRRRateProvider,
	cache ports.CryptoCache,
	deviceLimiter *infraCrypto.DeviceRateLimiter,
) *gin.Engine {
	gin.SetMode(gin.TestMode)

	if cache == nil {
		cache = infraCrypto.NewMemoryCryptoCache()
	}
	if deviceLimiter == nil {
		deviceLimiter = infraCrypto.NewDeviceRateLimiter()
	}

	balUC := cryptoUseCase.NewBalancesUseCase(balProvider, balProvider, balProvider, address.NewValidatorAdapter(), cache, nil)
	priceUC := cryptoUseCase.NewPricesUseCase(priceProvider, rateProvider, cache, nil)
	ctrl := v1.NewCryptoController(balUC, priceUC, deviceLimiter)

	r := gin.New()
	r.Use(middleware.RequestID())
	r.Use(middleware.Localization())
	r.Use(middleware.Recovery())

	g := r.Group("/v1/crypto", middleware.UserAuthMiddleware(tokenAsDeviceVerifier{}))
	g.POST("/balances", ctrl.GetBalances)
	g.GET("/prices", ctrl.GetPrices)

	return r
}

func TestCryptoController_Balances(t *testing.T) {
	openAPIPath := findOpenAPIFile(t)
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

	balMock := &mockBalanceProvider{
		balancesFn: func(ctx context.Context, chain, network, address string) ([]ports.AssetBalance, error) {
			if chain == "evm" {
				return []ports.AssetBalance{
					{Symbol: "ETH", ContractAddress: nil, BalanceRaw: "142000000000000000", Decimals: 18},
				}, nil
			}
			return []ports.AssetBalance{
				{Symbol: "BTC", ContractAddress: nil, BalanceRaw: "1840000", Decimals: 8},
			}, nil
		},
	}

	r := setupCryptoRouter(balMock, nil, nil, nil, nil)

	t.Run("401 Unauthorized without Bearer token", func(t *testing.T) {
		body := `{"wallets":[{"chain":"evm","network":"ethereum","address":"0x52908400098527886E0F7030069857D2E4169EE7"}]}`
		req := httptest.NewRequest(http.MethodPost, "http://localhost:8080/v1/crypto/balances", bytes.NewBufferString(body))
		req.Header.Set("Content-Type", "application/json")

		w := httptest.NewRecorder()
		r.ServeHTTP(w, req)

		if w.Code != http.StatusUnauthorized {
			t.Fatalf("expected 401, got %d: %s", w.Code, w.Body.String())
		}
	})

	t.Run("200 OK conforms to OpenAPI response schema", func(t *testing.T) {
		body := `{"wallets":[{"chain":"evm","network":"ethereum","address":"0x52908400098527886E0F7030069857D2E4169EE7"},{"chain":"bitcoin","network":"bitcoin","address":"bc1qar0srrr7xfkvy5l643lydnw9re59gtzzwf5mdq"}]}`
		req := httptest.NewRequest(http.MethodPost, "http://localhost:8080/v1/crypto/balances", bytes.NewBufferString(body))
		req.Header.Set("Content-Type", "application/json")
		req.Header.Set("Authorization", "Bearer device-test-1")

		w := httptest.NewRecorder()
		r.ServeHTTP(w, req)

		if w.Code != http.StatusOK {
			t.Fatalf("expected 200, got %d: %s", w.Code, w.Body.String())
		}

		route, pathParams, err := openAPIRouter.FindRoute(req)
		if err != nil {
			t.Fatalf("route not found in openapi spec: %v", err)
		}

		respValInput := &openapi3filter.ResponseValidationInput{
			RequestValidationInput: &openapi3filter.RequestValidationInput{
				Request:    req,
				PathParams: pathParams,
				Route:      route,
			},
			Status: w.Code,
			Header: w.Header(),
			Body:   io.NopCloser(bytes.NewReader(w.Body.Bytes())),
		}
		if err := openapi3filter.ValidateResponse(context.Background(), respValInput); err != nil {
			t.Fatalf("openapi response validation error: %v", err)
		}
	})

	t.Run("429 Too Many Requests when device limit exceeded", func(t *testing.T) {
		limiter := infraCrypto.NewDeviceRateLimiter()
		router := setupCryptoRouter(balMock, nil, nil, nil, limiter)

		body := `{"wallets":[{"chain":"evm","network":"ethereum","address":"0x52908400098527886E0F7030069857D2E4169EE7"}]}`
		for i := 0; i < 30; i++ {
			req := httptest.NewRequest(http.MethodPost, "http://localhost:8080/v1/crypto/balances", bytes.NewBufferString(body))
			req.Header.Set("Content-Type", "application/json")
			req.Header.Set("Authorization", "Bearer device-rate-test")
			w := httptest.NewRecorder()
			router.ServeHTTP(w, req)
			if w.Code != http.StatusOK {
				t.Fatalf("expected 200 on request %d, got %d", i, w.Code)
			}
		}

		// 31st request
		req := httptest.NewRequest(http.MethodPost, "http://localhost:8080/v1/crypto/balances", bytes.NewBufferString(body))
		req.Header.Set("Content-Type", "application/json")
		req.Header.Set("Authorization", "Bearer device-rate-test")
		w := httptest.NewRecorder()
		router.ServeHTTP(w, req)

		if w.Code != http.StatusTooManyRequests {
			t.Fatalf("expected 429, got %d: %s", w.Code, w.Body.String())
		}
		if w.Header().Get("Retry-After") == "" {
			t.Errorf("expected Retry-After header on 429 response")
		}
	})

	t.Run("503 Service Unavailable when all providers fail", func(t *testing.T) {
		failBal := &mockBalanceProvider{
			balancesFn: func(ctx context.Context, chain, network, address string) ([]ports.AssetBalance, error) {
				return nil, errors.New("upstream failed")
			},
		}
		router503 := setupCryptoRouter(failBal, nil, nil, nil, nil)
		body := `{"wallets":[{"chain":"evm","network":"ethereum","address":"0x52908400098527886E0F7030069857D2E4169EE7"}]}`
		req := httptest.NewRequest(http.MethodPost, "http://localhost:8080/v1/crypto/balances", bytes.NewBufferString(body))
		req.Header.Set("Content-Type", "application/json")
		req.Header.Set("Authorization", "Bearer valid-token")
		w := httptest.NewRecorder()
		router503.ServeHTTP(w, req)
		if w.Code != http.StatusServiceUnavailable {
			t.Fatalf("expected 503, got %d", w.Code)
		}
	})
}

func TestCryptoController_Prices(t *testing.T) {
	openAPIPath := findOpenAPIFile(t)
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

	priceMock := &mockPriceProvider{
		pricesFn: func(ctx context.Context, symbols []string) ([]ports.CryptoPrice, error) {
			return []ports.CryptoPrice{
				{Symbol: "BTC", USDCents: "6845000", Change24hBP: 240},
				{Symbol: "USDT", USDCents: "100", Change24hBP: 0},
			}, nil
		},
	}
	rateMock := &mockRateProvider{
		rateFn: func(ctx context.Context) (string, error) {
			return "672500", nil
		},
	}

	r := setupCryptoRouter(nil, priceMock, rateMock, nil, nil)

	t.Run("401 Unauthorized without Bearer token", func(t *testing.T) {
		req := httptest.NewRequest(http.MethodGet, "http://localhost:8080/v1/crypto/prices?symbols=BTC,USDT", nil)
		w := httptest.NewRecorder()
		r.ServeHTTP(w, req)

		if w.Code != http.StatusUnauthorized {
			t.Fatalf("expected 401, got %d", w.Code)
		}
	})

	t.Run("422 ValidationProblem on invalid symbols query", func(t *testing.T) {
		req := httptest.NewRequest(http.MethodGet, "http://localhost:8080/v1/crypto/prices?symbols=invalid_lowercase", nil)
		req.Header.Set("Authorization", "Bearer valid-token")
		w := httptest.NewRecorder()
		r.ServeHTTP(w, req)

		if w.Code != http.StatusUnprocessableEntity {
			t.Fatalf("expected 422, got %d: %s", w.Code, w.Body.String())
		}
	})

	t.Run("200 OK conforms to OpenAPI response schema", func(t *testing.T) {
		req := httptest.NewRequest(http.MethodGet, "http://localhost:8080/v1/crypto/prices?symbols=BTC,USDT", nil)
		req.Header.Set("Authorization", "Bearer price-device-1")
		w := httptest.NewRecorder()
		r.ServeHTTP(w, req)

		if w.Code != http.StatusOK {
			t.Fatalf("expected 200, got %d: %s", w.Code, w.Body.String())
		}

		route, pathParams, err := openAPIRouter.FindRoute(req)
		if err != nil {
			t.Fatalf("route not found in openapi spec: %v", err)
		}

		respValInput := &openapi3filter.ResponseValidationInput{
			RequestValidationInput: &openapi3filter.RequestValidationInput{
				Request:    req,
				PathParams: pathParams,
				Route:      route,
			},
			Status: w.Code,
			Header: w.Header(),
			Body:   io.NopCloser(bytes.NewReader(w.Body.Bytes())),
		}
		if err := openapi3filter.ValidateResponse(context.Background(), respValInput); err != nil {
			t.Fatalf("openapi response validation error: %v", err)
		}
	})

	t.Run("503 Service Unavailable on all providers error", func(t *testing.T) {
		failingPrice := &mockPriceProvider{pricesFn: func(ctx context.Context, symbols []string) ([]ports.CryptoPrice, error) {
			return nil, errors.New("upstream failed")
		}}
		router503 := setupCryptoRouter(nil, failingPrice, rateMock, nil, nil)
		req := httptest.NewRequest(http.MethodGet, "http://localhost:8080/v1/crypto/prices?symbols=BTC", nil)
		req.Header.Set("Authorization", "Bearer valid-token")
		w := httptest.NewRecorder()
		router503.ServeHTTP(w, req)
		if w.Code != http.StatusServiceUnavailable {
			t.Fatalf("expected 503, got %d", w.Code)
		}
	})

	t.Run("429 Too Many Requests on prices limit", func(t *testing.T) {
		limiter := infraCrypto.NewDeviceRateLimiter()
		router429 := setupCryptoRouter(nil, priceMock, rateMock, nil, limiter)

		for i := 0; i < 60; i++ {
			req := httptest.NewRequest(http.MethodGet, "http://localhost:8080/v1/crypto/prices?symbols=BTC", nil)
			req.Header.Set("Authorization", "Bearer price-limit-device")
			w := httptest.NewRecorder()
			router429.ServeHTTP(w, req)
			if w.Code != http.StatusOK {
				t.Fatalf("expected 200, got %d", w.Code)
			}
		}

		// 61st request
		req := httptest.NewRequest(http.MethodGet, "http://localhost:8080/v1/crypto/prices?symbols=BTC", nil)
		req.Header.Set("Authorization", "Bearer price-limit-device")
		w := httptest.NewRecorder()
		router429.ServeHTTP(w, req)
		if w.Code != http.StatusTooManyRequests {
			t.Fatalf("expected 429, got %d", w.Code)
		}
	})
}

func TestCryptoController_RejectsInvalidAndIgnoresSpoofedDeviceHeader(t *testing.T) {
	balMock := &mockBalanceProvider{
		balancesFn: func(ctx context.Context, chain, network, address string) ([]ports.AssetBalance, error) {
			return []ports.AssetBalance{{Symbol: "ETH", BalanceRaw: "1", Decimals: 18}}, nil
		},
	}
	body := `{"wallets":[{"chain":"evm","network":"ethereum","address":"0x52908400098527886E0F7030069857D2E4169EE7"}]}`

	t.Run("401 when the token fails verification", func(t *testing.T) {
		r := setupCryptoRouter(balMock, nil, nil, nil, nil)
		req := httptest.NewRequest(http.MethodPost, "http://localhost:8080/v1/crypto/balances", bytes.NewBufferString(body))
		req.Header.Set("Content-Type", "application/json")
		req.Header.Set("Authorization", "Bearer invalid")
		w := httptest.NewRecorder()
		r.ServeHTTP(w, req)
		if w.Code != http.StatusUnauthorized {
			t.Fatalf("expected 401, got %d: %s", w.Code, w.Body.String())
		}
	})

	t.Run("X-Device-Id cannot open a fresh rate-limit bucket", func(t *testing.T) {
		r := setupCryptoRouter(balMock, nil, nil, nil, infraCrypto.NewDeviceRateLimiter())
		var last int
		for i := 0; i < 31; i++ {
			req := httptest.NewRequest(http.MethodPost, "http://localhost:8080/v1/crypto/balances", bytes.NewBufferString(body))
			req.Header.Set("Content-Type", "application/json")
			req.Header.Set("Authorization", "Bearer real-device")
			req.Header.Set("X-Device-Id", "spoofed-"+strconv.Itoa(i))
			w := httptest.NewRecorder()
			r.ServeHTTP(w, req)
			last = w.Code
		}
		if last != http.StatusTooManyRequests {
			t.Fatalf("31st request with rotating X-Device-Id: expected 429, got %d", last)
		}
	})
}

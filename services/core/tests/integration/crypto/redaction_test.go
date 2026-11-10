package crypto_test

import (
	"bytes"
	"context"
	"encoding/json"
	"log/slog"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"

	"github.com/gin-gonic/gin"

	ports "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports/crypto"
	infraCrypto "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/crypto"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/crypto/address"
	v1 "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/controllers/v1"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/middleware"
	cryptoUseCase "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/usecase/crypto"
)

func TestCryptoRedaction_Pipeline(t *testing.T) {
	gin.SetMode(gin.TestMode)

	const (
		testEvmAddress   = "0x52908400098527886E0F7030069857D2E4169EE7"
		testBtcAddress   = "bc1qar0srrr7xfkvy5l643lydnw9re59gtzzwf5mdq"
		testTronAddress  = "TMuA6YqfCeX8EhbfYEg5y7S4DqzKixLuyX"
	)

	// Configure slog with CryptoRedactAttr to capture logs
	var logBuf bytes.Buffer
	handler := slog.NewTextHandler(&logBuf, &slog.HandlerOptions{
		ReplaceAttr: infraCrypto.CryptoRedactAttr,
	})
	testLogger := slog.New(handler)
	slog.SetDefault(testLogger)

	// Mock provider
	mockProvider := &mockCryptoProvider{
		balances: []ports.AssetBalance{
			{Symbol: "ETH", ContractAddress: nil, BalanceRaw: "1000000000000000000", Decimals: 18},
		},
	}

	cache := infraCrypto.NewMemoryCryptoCache()
	valAdapter := address.NewValidatorAdapter()
	balUC := cryptoUseCase.NewBalancesUseCase(mockProvider, mockProvider, mockProvider, valAdapter, cache, nil)
	priceUC := cryptoUseCase.NewPricesUseCase(nil, nil, cache, nil)
	ctrl := v1.NewCryptoController(balUC, priceUC, nil)

	r := gin.New()
	r.Use(middleware.RequestID())
	r.Use(middleware.Localization())
	r.Use(middleware.Recovery())

	// Custom logging middleware that uses default slog
	r.Use(func(c *gin.Context) {
		c.Next()
		slog.Info("handled_crypto_request",
			"path", c.Request.URL.Path,
			"status", c.Writer.Status(),
		)
	})

	r.POST("/v1/crypto/balances", ctrl.GetBalances)

	// Send request with addresses
	reqBody := map[string]any{
		"wallets": []map[string]string{
			{"chain": "evm", "network": "ethereum", "address": testEvmAddress},
			{"chain": "bitcoin", "network": "bitcoin", "address": testBtcAddress},
			{"chain": "tron", "network": "tron", "address": testTronAddress},
		},
	}
	bodyBytes, _ := json.Marshal(reqBody)

	req := httptest.NewRequest(http.MethodPost, "/v1/crypto/balances", bytes.NewReader(bodyBytes))
	req.Header.Set("Content-Type", "application/json")
	req.Header.Set("Authorization", "Bearer valid-auth-token")
	w := httptest.NewRecorder()

	r.ServeHTTP(w, req)

	if w.Code != http.StatusOK {
		t.Fatalf("expected 200 OK, got %d: %s", w.Code, w.Body.String())
	}

	respStr := w.Body.String()
	logOutput := logBuf.String()

	// INV-8 / FR-013: Response MUST NOT echo addresses back
	if strings.Contains(respStr, testEvmAddress) {
		t.Errorf("response leaked EVM address: %s", respStr)
	}
	if strings.Contains(respStr, testBtcAddress) {
		t.Errorf("response leaked BTC address: %s", respStr)
	}
	if strings.Contains(respStr, testTronAddress) {
		t.Errorf("response leaked Tron address: %s", respStr)
	}

	// FR-013: Slog logs must not contain any test addresses
	if strings.Contains(logOutput, testEvmAddress) {
		t.Errorf("log output contains EVM address: %s", logOutput)
	}
	if strings.Contains(logOutput, testBtcAddress) {
		t.Errorf("log output contains BTC address: %s", logOutput)
	}
	if strings.Contains(logOutput, testTronAddress) {
		t.Errorf("log output contains Tron address: %s", logOutput)
	}

	// Verify RedactCryptoAddresses directly on sample error messages and traces
	fakeTrace := "error at handler processing address " + testEvmAddress + " on btc " + testBtcAddress
	redactedTrace := infraCrypto.RedactCryptoAddresses(fakeTrace)
	if strings.Contains(redactedTrace, testEvmAddress) || strings.Contains(redactedTrace, testBtcAddress) {
		t.Errorf("RedactCryptoAddresses failed to scrub address: %s", redactedTrace)
	}
	if !strings.Contains(redactedTrace, "[REDACTED_CRYPTO_ADDRESS]") {
		t.Errorf("expected placeholder [REDACTED_CRYPTO_ADDRESS] in trace: %s", redactedTrace)
	}
}

type mockCryptoProvider struct {
	balances []ports.AssetBalance
}

func (m *mockCryptoProvider) GetBalances(ctx context.Context, chain, network, address string) ([]ports.AssetBalance, error) {
	return m.balances, nil
}

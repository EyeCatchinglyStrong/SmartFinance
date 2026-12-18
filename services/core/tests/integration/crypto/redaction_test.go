package crypto_test

import (
	"bytes"
	"context"
	"encoding/json"
	"io"
	"log/slog"
	"net/http"
	"net/http/httptest"
	"os"
	"strings"
	"testing"

	sentrygo "github.com/getsentry/sentry-go"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/bootstrap"
	ports "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports/crypto"
	infraCrypto "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/crypto"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/crypto/address"
	infraSentry "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/sentry"
	v1 "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/controllers/v1"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/routes"
	cryptoUseCase "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/usecase/crypto"
)

func TestCryptoRedaction_Pipeline(t *testing.T) {
	const (
		testEvmAddress  = "0x52908400098527886E0F7030069857D2E4169EE7"
		testBtcAddress  = "bc1qar0srrr7xfkvy5l643lydnw9re59gtzzwf5mdq"
		testTronAddress = "TMuA6YqfCeX8EhbfYEg5y7S4DqzKixLuyX"
	)

	// 1. Capture stdout from real bootstrap.InitLogger
	origStdout := os.Stdout
	rPipe, wPipe, err := os.Pipe()
	if err != nil {
		t.Fatalf("os.Pipe: %v", err)
	}
	os.Stdout = wPipe
	prevLogger := slog.Default()
	t.Cleanup(func() {
		os.Stdout = origStdout
		slog.SetDefault(prevLogger)
	})

	logger := bootstrap.InitLogger("core-api", &bootstrap.Config{
		AppEnv:   "ci",
		LogLevel: "INFO",
	})

	// 2. Wire real routes.SetupRouter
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

	router := routes.SetupRouter(routes.RouterConfig{
		Env:               "ci",
		CryptoCtrl:        ctrl,
		UserTokenVerifier: tokenAsDeviceVerifier{},
	})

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

	router.ServeHTTP(w, req)

	// Also log a message containing addresses through the real InitLogger
	logger.Info("crypto_lookup_audit",
		"evm", testEvmAddress,
		"btc", testBtcAddress,
		"tron", testTronAddress,
	)

	_ = wPipe.Close()
	os.Stdout = origStdout
	logBytes, _ := io.ReadAll(rPipe)
	logOutput := string(logBytes)

	if w.Code != http.StatusOK {
		t.Fatalf("expected 200 OK, got %d: %s", w.Code, w.Body.String())
	}

	respStr := w.Body.String()
	for _, addr := range []string{testEvmAddress, testBtcAddress, testTronAddress} {
		if strings.Contains(respStr, addr) {
			t.Errorf("response leaked address %s: %s", addr, respStr)
		}
		if strings.Contains(logOutput, addr) {
			t.Errorf("InitLogger output leaked address %s: %s", addr, logOutput)
		}
	}

	// 3. Verify Sentry BeforeSend (ScrubEvent) scrubs addresses from captured events
	var captured []*sentrygo.Event
	client, err := sentrygo.NewClient(sentrygo.ClientOptions{
		BeforeSend: func(e *sentrygo.Event, h *sentrygo.EventHint) *sentrygo.Event {
			captured = append(captured, infraSentry.ScrubEvent(e, h))
			return nil
		},
	})
	if err != nil {
		t.Fatalf("sentry NewClient: %v", err)
	}
	hub := sentrygo.NewHub(client, sentrygo.NewScope())
	hub.CaptureEvent(&sentrygo.Event{
		Message: "failed lookup for " + testEvmAddress + " and " + testTronAddress,
		Tags:    map[string]string{"addr": testBtcAddress},
	})
	if len(captured) != 1 {
		t.Fatalf("expected 1 captured sentry event, got %d", len(captured))
	}
	for _, addr := range []string{testEvmAddress, testBtcAddress, testTronAddress} {
		if strings.Contains(captured[0].Message, addr) || strings.Contains(captured[0].Tags["addr"], addr) {
			t.Errorf("sentry event leaked address %s: %+v", addr, captured[0])
		}
	}
}

type mockCryptoProvider struct {
	balances []ports.AssetBalance
}

func (m *mockCryptoProvider) GetBalances(ctx context.Context, chain, network, address string) ([]ports.AssetBalance, error) {
	return m.balances, nil
}

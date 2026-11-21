package crypto

import (
	"context"
	"encoding/json"
	"fmt"
	"io"
	"math/big"
	"net/http"
	"strings"
	"time"
)

// NobitexProvider implements ports.IRRRateProvider using Nobitex public API.
type NobitexProvider struct {
	baseURL    string
	httpClient *http.Client
}

// NewNobitexProvider creates a new Nobitex market provider.
func NewNobitexProvider(baseURL string, client *http.Client) *NobitexProvider {
	if baseURL == "" {
		baseURL = "https://api.nobitex.ir"
	}
	if client == nil {
		client = &http.Client{Timeout: 3 * time.Second}
	}
	return &NobitexProvider{
		baseURL:    baseURL,
		httpClient: client,
	}
}

type nobitexOrderbookResponse struct {
	Status         string      `json:"status"`
	LastTradePrice json.Number `json:"lastTradePrice"` // In Toman (IRT)
}

func (p *NobitexProvider) GetUSDTIRRRate(ctx context.Context) (string, error) {
	reqURL := fmt.Sprintf("%s/v3/orderbook/USDTIRT", p.baseURL)
	req, err := http.NewRequestWithContext(ctx, http.MethodGet, reqURL, nil)
	if err != nil {
		return "", err
	}

	resp, err := p.httpClient.Do(req)
	if err != nil {
		return "", err
	}
	defer resp.Body.Close()

	if resp.StatusCode != http.StatusOK {
		return "", fmt.Errorf("nobitex returned status %d", resp.StatusCode)
	}

	bodyBytes, err := io.ReadAll(io.LimitReader(resp.Body, 2<<20))
	if err != nil {
		return "", err
	}

	var nbResp nobitexOrderbookResponse
	decoder := json.NewDecoder(strings.NewReader(string(bodyBytes)))
	decoder.UseNumber()
	if err := decoder.Decode(&nbResp); err != nil {
		return "", fmt.Errorf("unmarshal nobitex response: %w", err)
	}
	if !strings.EqualFold(nbResp.Status, "ok") {
		return "", fmt.Errorf("nobitex returned status=%q", nbResp.Status)
	}

	lastPriceTomanStr := nbResp.LastTradePrice.String()
	if lastPriceTomanStr == "" || lastPriceTomanStr == "0" {
		return "", fmt.Errorf("nobitex returned empty or zero lastTradePrice")
	}

	// Toman to Rials: multiply by 10 (string/integer arithmetic)
	tomanRat, ok := new(big.Rat).SetString(lastPriceTomanStr)
	if !ok {
		return "", fmt.Errorf("invalid nobitex price string: %s", lastPriceTomanStr)
	}

	// Multiply by 10
	tomanRat.Mul(tomanRat, big.NewRat(10, 1))
	rialsInt := new(big.Int).Quo(tomanRat.Num(), tomanRat.Denom())
	return rialsInt.String(), nil
}

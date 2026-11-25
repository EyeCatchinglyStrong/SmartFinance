package crypto

import (
	"context"
	"encoding/json"
	"fmt"
	"io"
	"math/big"
	"net/http"
	"net/url"
	"strings"
	"time"

	ports "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports/crypto"
)

// CoinGeckoProvider implements ports.PriceProvider using CoinGecko API.
type CoinGeckoProvider struct {
	baseURL    string
	apiKey     string
	httpClient *http.Client
}

// NewCoinGeckoProvider creates a new CoinGecko price provider.
func NewCoinGeckoProvider(baseURL, apiKey string, client *http.Client) *CoinGeckoProvider {
	if baseURL == "" {
		baseURL = "https://api.coingecko.com/api/v3"
	}
	if client == nil {
		client = &http.Client{Timeout: 3 * time.Second}
	}
	return &CoinGeckoProvider{
		baseURL:    baseURL,
		apiKey:     apiKey,
		httpClient: client,
	}
}

var symbolToCoinID = map[string]string{
	"BTC":  "bitcoin",
	"ETH":  "ethereum",
	"USDT": "tether",
	"USDC": "usd-coin",
	"TRX":  "tron",
	"POL":  "polygon-ecosystem-token",
	"BNB":  "binancecoin",
}

var coinIDToSymbol = map[string]string{
	"bitcoin":                 "BTC",
	"ethereum":                "ETH",
	"tether":                  "USDT",
	"usd-coin":                "USDC",
	"tron":                    "TRX",
	"polygon-ecosystem-token": "POL",
	"binancecoin":             "BNB",
}

type coinGeckoPriceEntry struct {
	USD       json.Number `json:"usd"`
	USD24hChg json.Number `json:"usd_24h_change"`
}

func (p *CoinGeckoProvider) GetPrices(ctx context.Context, symbols []string) ([]ports.CryptoPrice, error) {
	if len(symbols) == 0 {
		return nil, nil
	}

	var coinIDs []string
	idToReqSymbol := make(map[string]string)
	for _, s := range symbols {
		upper := strings.ToUpper(strings.TrimSpace(s))
		if cid, ok := symbolToCoinID[upper]; ok {
			coinIDs = append(coinIDs, cid)
			idToReqSymbol[cid] = upper
		}
	}

	if len(coinIDs) == 0 {
		return nil, fmt.Errorf("no known coin ids for symbols: %v", symbols)
	}

	q := url.Values{}
	q.Set("ids", strings.Join(coinIDs, ","))
	q.Set("vs_currencies", "usd")
	q.Set("include_24hr_change", "true")

	reqURL := fmt.Sprintf("%s/simple/price?%s", p.baseURL, q.Encode())
	req, err := http.NewRequestWithContext(ctx, http.MethodGet, reqURL, nil)
	if err != nil {
		return nil, err
	}
	if p.apiKey != "" {
		req.Header.Set("x-cg-demo-api-key", p.apiKey)
	}

	resp, err := p.httpClient.Do(req)
	if err != nil {
		return nil, err
	}
	defer resp.Body.Close()

	if resp.StatusCode != http.StatusOK {
		return nil, fmt.Errorf("coingecko returned status %d", resp.StatusCode)
	}

	bodyBytes, err := io.ReadAll(io.LimitReader(resp.Body, 2<<20))
	if err != nil {
		return nil, err
	}

	rawMap := make(map[string]coinGeckoPriceEntry)
	decoder := json.NewDecoder(strings.NewReader(string(bodyBytes)))
	decoder.UseNumber()
	if err := decoder.Decode(&rawMap); err != nil {
		return nil, fmt.Errorf("unmarshal coingecko response: %w", err)
	}

	var results []ports.CryptoPrice
	for cid, entry := range rawMap {
		sym, ok := idToReqSymbol[cid]
		if !ok {
			sym = coinIDToSymbol[cid]
		}
		usdCents := parsePriceStringToCents(entry.USD.String())
		changeBP := parseChangePercentToBasisPoints(entry.USD24hChg.String())

		results = append(results, ports.CryptoPrice{
			Symbol:      sym,
			USDCents:    usdCents,
			IRRMinor:    "0", // Filled by use case with Nobitex rate
			Change24hBP: changeBP,
		})
	}

	return results, nil
}

// parsePriceStringToCents parses decimal string (e.g. "68450.00" or "1.00") to integer cents ("6845000", "100") using big.Rat.
func parsePriceStringToCents(s string) string {
	s = strings.TrimSpace(s)
	if s == "" || s == "0" {
		return "0"
	}
	rat, ok := new(big.Rat).SetString(s)
	if !ok {
		return "0"
	}
	// Multiply by 100 to get cents
	rat.Mul(rat, big.NewRat(100, 1))
	// Integer division truncated toward zero
	num := rat.Num()
	denom := rat.Denom()
	cents := new(big.Int).Quo(num, denom)
	return cents.String()
}

// parseChangePercentToBasisPoints parses 24h change percentage (e.g. "2.40" or "-1.5") to basis points (240 or -150).
func parseChangePercentToBasisPoints(s string) int {
	s = strings.TrimSpace(s)
	if s == "" || s == "0" {
		return 0
	}
	rat, ok := new(big.Rat).SetString(s)
	if !ok {
		return 0
	}
	// 1% = 100 basis points, so multiply by 100
	rat.Mul(rat, big.NewRat(100, 1))
	num := rat.Num()
	denom := rat.Denom()
	bp := new(big.Int).Quo(num, denom)
	return int(bp.Int64())
}

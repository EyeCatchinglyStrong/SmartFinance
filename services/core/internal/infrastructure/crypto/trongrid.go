package crypto

import (
	"context"
	"encoding/json"
	"fmt"
	"io"
	"net/http"
	"net/url"
	"time"

	ports "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports/crypto"
)

// TronGridProvider implements ports.BalanceProvider for Tron using TronGrid API.
type TronGridProvider struct {
	baseURL    string
	apiKey     string
	httpClient *http.Client
	tokenCfg   *CryptoTokensConfig
}

// NewTronGridProvider creates a new TronGrid provider.
func NewTronGridProvider(baseURL, apiKey string, tokenCfg *CryptoTokensConfig, client *http.Client) *TronGridProvider {
	if baseURL == "" {
		baseURL = "https://api.trongrid.io"
	}
	if client == nil {
		client = &http.Client{Timeout: 3 * time.Second}
	}
	return &TronGridProvider{
		baseURL:    baseURL,
		apiKey:     apiKey,
		httpClient: client,
		tokenCfg:   tokenCfg,
	}
}

type tronAccountData struct {
	Balance int64               `json:"balance"` // In SUN (1 TRX = 1,000,000 SUN)
	TRC20   []map[string]string `json:"trc20"`
}

type tronGridResponse struct {
	Data    []tronAccountData `json:"data"`
	Success bool              `json:"success"`
}

func (p *TronGridProvider) GetBalances(ctx context.Context, chain, network, address string) ([]ports.AssetBalance, error) {
	if chain != "tron" || network != "tron" {
		return nil, fmt.Errorf("unsupported chain/network for trongrid: %s/%s", chain, network)
	}

	reqURL := fmt.Sprintf("%s/v1/accounts/%s", p.baseURL, url.PathEscape(address))
	req, err := http.NewRequestWithContext(ctx, http.MethodGet, reqURL, nil)
	if err != nil {
		return nil, err
	}
	if p.apiKey != "" {
		req.Header.Set("TRON-PRO-API-KEY", p.apiKey)
	}

	resp, err := p.httpClient.Do(req)
	if err != nil {
		return nil, err
	}
	defer resp.Body.Close()

	if resp.StatusCode != http.StatusOK {
		return nil, fmt.Errorf("trongrid returned status %d", resp.StatusCode)
	}

	bodyBytes, err := io.ReadAll(io.LimitReader(resp.Body, 2<<20))
	if err != nil {
		return nil, err
	}

	var tgResp tronGridResponse
	if err := json.Unmarshal(bodyBytes, &tgResp); err != nil {
		return nil, fmt.Errorf("unmarshal trongrid response: %w", err)
	}
	if !tgResp.Success {
		return nil, fmt.Errorf("trongrid returned success=false")
	}

	var results []ports.AssetBalance
	var account tronAccountData
	if len(tgResp.Data) > 0 {
		account = tgResp.Data[0]
	}

	// 1. Native TRX balance
	sun := account.Balance
	if sun < 0 {
		sun = 0
	}
	results = append(results, ports.AssetBalance{
		Symbol:          "TRX",
		ContractAddress: nil,
		BalanceRaw:      fmt.Sprintf("%d", sun),
		Decimals:        6,
	})

	// 2. Build TRC-20 map from response
	trc20Balances := make(map[string]string)
	for _, m := range account.TRC20 {
		for contract, bal := range m {
			trc20Balances[contract] = bal
		}
	}

	// 3. Add configured TRC-20 tokens
	if p.tokenCfg != nil && p.tokenCfg.Networks != nil {
		if netCfg, ok := p.tokenCfg.Networks["tron"]; ok {
			for _, tok := range netCfg.Tokens {
				balRaw := "0"
				if b, found := trc20Balances[tok.ContractAddress]; found {
					balRaw = b
				}
				contract := tok.ContractAddress
				results = append(results, ports.AssetBalance{
					Symbol:          tok.Symbol,
					ContractAddress: &contract,
					BalanceRaw:      balRaw,
					Decimals:        tok.Decimals,
				})
			}
		}
	}

	return results, nil
}

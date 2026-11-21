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

// EtherscanProvider implements ports.BalanceProvider for EVM networks.
type EtherscanProvider struct {
	baseURL    string
	apiKey     string
	httpClient *http.Client
	tokenCfg   *CryptoTokensConfig
}

// NewEtherscanProvider creates a new Etherscan provider.
func NewEtherscanProvider(baseURL, apiKey string, tokenCfg *CryptoTokensConfig, client *http.Client) *EtherscanProvider {
	if baseURL == "" {
		baseURL = "https://api.etherscan.io/v2/api"
	}
	if client == nil {
		client = &http.Client{Timeout: 3 * time.Second}
	}
	return &EtherscanProvider{
		baseURL:    baseURL,
		apiKey:     apiKey,
		httpClient: client,
		tokenCfg:   tokenCfg,
	}
}

var evmChainIDs = map[string]string{
	"ethereum": "1",
	"arbitrum": "42161",
	"polygon":  "137",
	"bsc":      "56",
}

var evmNativeSymbols = map[string]string{
	"ethereum": "ETH",
	"arbitrum": "ETH",
	"polygon":  "POL",
	"bsc":      "BNB",
}

type etherscanResponse struct {
	Status  string          `json:"status"`
	Message string          `json:"message"`
	Result  json.RawMessage `json:"result"`
}

func (p *EtherscanProvider) GetBalances(ctx context.Context, chain, network, address string) ([]ports.AssetBalance, error) {
	if chain != "evm" {
		return nil, fmt.Errorf("unsupported chain for etherscan: %s", chain)
	}
	chainID, ok := evmChainIDs[network]
	if !ok {
		return nil, fmt.Errorf("unsupported evm network: %s", network)
	}

	var results []ports.AssetBalance

	// 1. Fetch native balance
	nativeSym := evmNativeSymbols[network]
	nativeRaw, err := p.fetchBalance(ctx, chainID, address, "")
	if err != nil {
		return nil, fmt.Errorf("fetch native balance on %s: %w", network, err)
	}
	results = append(results, ports.AssetBalance{
		Symbol:          nativeSym,
		ContractAddress: nil,
		BalanceRaw:      nativeRaw,
		Decimals:        18,
	})

	// 2. Fetch configured tokens
	if p.tokenCfg != nil && p.tokenCfg.Networks != nil {
		if netCfg, ok := p.tokenCfg.Networks[network]; ok {
			for _, tok := range netCfg.Tokens {
				balRaw, err := p.fetchBalance(ctx, chainID, address, tok.ContractAddress)
				if err != nil {
					// continue with partial token balance or return error
					return nil, fmt.Errorf("fetch token %s balance: %w", tok.Symbol, err)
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

func (p *EtherscanProvider) fetchBalance(ctx context.Context, chainID, address, contractAddress string) (string, error) {
	q := url.Values{}
	q.Set("chainid", chainID)
	q.Set("address", address)
	q.Set("tag", "latest")
	if p.apiKey != "" {
		q.Set("apikey", p.apiKey)
	}

	if contractAddress == "" {
		q.Set("module", "account")
		q.Set("action", "balance")
	} else {
		q.Set("module", "account")
		q.Set("action", "tokenbalance")
		q.Set("contractaddress", contractAddress)
	}

	reqURL := fmt.Sprintf("%s?%s", p.baseURL, q.Encode())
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
		return "", fmt.Errorf("etherscan returned status %d", resp.StatusCode)
	}

	bodyBytes, err := io.ReadAll(io.LimitReader(resp.Body, 2<<20))
	if err != nil {
		return "", err
	}

	var ethResp etherscanResponse
	if err := json.Unmarshal(bodyBytes, &ethResp); err != nil {
		return "", fmt.Errorf("unmarshal etherscan response: %w", err)
	}
	if ethResp.Status != "1" {
		return "", fmt.Errorf("etherscan logical error: status=%q message=%q", ethResp.Status, ethResp.Message)
	}

	// Result can be a string or number
	var val string
	var rawStr string
	if err := json.Unmarshal(ethResp.Result, &rawStr); err == nil {
		val = strings.TrimSpace(rawStr)
	} else {
		var rawNum json.Number
		if err := json.Unmarshal(ethResp.Result, &rawNum); err == nil {
			val = rawNum.String()
		}
	}
	if val == "" {
		return "", fmt.Errorf("etherscan returned empty result")
	}
	if _, ok := new(big.Int).SetString(val, 10); !ok {
		return "", fmt.Errorf("etherscan returned non-numeric result: %q", val)
	}
	return val, nil
}

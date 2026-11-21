package crypto

import (
	"context"
	"encoding/json"
	"fmt"
	"io"
	"net/http"
	"net/url"
	"strconv"
	"time"

	ports "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports/crypto"
)

// EsploraProvider implements ports.BalanceProvider for Bitcoin using Esplora API.
type EsploraProvider struct {
	baseURL    string
	httpClient *http.Client
}

// NewEsploraProvider creates a new Bitcoin Esplora provider.
func NewEsploraProvider(baseURL string, client *http.Client) *EsploraProvider {
	if baseURL == "" {
		baseURL = "https://mempool.space/api"
	}
	if client == nil {
		client = &http.Client{Timeout: 3 * time.Second}
	}
	return &EsploraProvider{
		baseURL:    baseURL,
		httpClient: client,
	}
}

type esploraAddressStats struct {
	FundedTxoSum int64 `json:"funded_txo_sum"`
	SpentTxoSum  int64 `json:"spent_txo_sum"`
}

type esploraAddressResponse struct {
	ChainStats esploraAddressStats `json:"chain_stats"`
}

func (p *EsploraProvider) GetBalances(ctx context.Context, chain, network, address string) ([]ports.AssetBalance, error) {
	if chain != "bitcoin" || network != "bitcoin" {
		return nil, fmt.Errorf("unsupported chain/network for esplora: %s/%s", chain, network)
	}

	reqURL := fmt.Sprintf("%s/address/%s", p.baseURL, url.PathEscape(address))
	req, err := http.NewRequestWithContext(ctx, http.MethodGet, reqURL, nil)
	if err != nil {
		return nil, err
	}

	resp, err := p.httpClient.Do(req)
	if err != nil {
		return nil, err
	}
	defer resp.Body.Close()

	if resp.StatusCode != http.StatusOK {
		return nil, fmt.Errorf("esplora returned status %d", resp.StatusCode)
	}

	bodyBytes, err := io.ReadAll(io.LimitReader(resp.Body, 2<<20))
	if err != nil {
		return nil, err
	}

	var esploraResp esploraAddressResponse
	if err := json.Unmarshal(bodyBytes, &esploraResp); err != nil {
		return nil, fmt.Errorf("unmarshal esplora response: %w", err)
	}

	satoshis := esploraResp.ChainStats.FundedTxoSum - esploraResp.ChainStats.SpentTxoSum
	if satoshis < 0 {
		satoshis = 0
	}

	return []ports.AssetBalance{
		{
			Symbol:          "BTC",
			ContractAddress: nil,
			BalanceRaw:      strconv.FormatInt(satoshis, 10),
			Decimals:        8,
		},
	}, nil
}

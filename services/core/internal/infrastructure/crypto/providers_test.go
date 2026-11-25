package crypto

import (
	"context"
	"fmt"
	"net/http"
	"net/http/httptest"
	"testing"
	"time"

	"github.com/stretchr/testify/require"

	ports "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports/crypto"
)

func TestEtherscanProvider(t *testing.T) {
	ts := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		q := r.URL.Query()
		action := q.Get("action")
		if action == "balance" {
			w.Header().Set("Content-Type", "application/json")
			_, _ = w.Write([]byte(`{"status":"1","message":"OK","result":"142000000000000000"}`))
			return
		}
		if action == "tokenbalance" {
			w.Header().Set("Content-Type", "application/json")
			_, _ = w.Write([]byte(`{"status":"1","message":"OK","result":"371000000"}`))
			return
		}
		http.Error(w, "unknown action", http.StatusBadRequest)
	}))
	defer ts.Close()

	cfg := &CryptoTokensConfig{
		Networks: map[string]NetworkConfig{
			"ethereum": {
				Tokens: []TokenConfig{
					{Symbol: "USDT", ContractAddress: "0xdAC17F958D2ee523a2206206994597C13D831ec7", Decimals: 6},
				},
			},
		},
	}

	p := NewEtherscanProvider(ts.URL, "test-api-key", cfg, ts.Client())
	ctx, cancel := context.WithTimeout(context.Background(), 2*time.Second)
	defer cancel()

	assets, err := p.GetBalances(ctx, "evm", "ethereum", "0x52908400098527886E0F7030069857D2E4169EE7")
	require.NoError(t, err)
	require.Len(t, assets, 2)

	require.Equal(t, "ETH", assets[0].Symbol)
	require.Nil(t, assets[0].ContractAddress)
	require.Equal(t, "142000000000000000", assets[0].BalanceRaw)
	require.Equal(t, 18, assets[0].Decimals)

	require.Equal(t, "USDT", assets[1].Symbol)
	require.NotNil(t, assets[1].ContractAddress)
	require.Equal(t, "371000000", assets[1].BalanceRaw)
	require.Equal(t, 6, assets[1].Decimals)
}

func TestEsploraProvider(t *testing.T) {
	ts := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Content-Type", "application/json")
		_, _ = w.Write([]byte(`{"chain_stats":{"funded_txo_sum":2000000,"spent_txo_sum":160000}}`))
	}))
	defer ts.Close()

	p := NewEsploraProvider(ts.URL, ts.Client())
	ctx, cancel := context.WithTimeout(context.Background(), 2*time.Second)
	defer cancel()

	assets, err := p.GetBalances(ctx, "bitcoin", "bitcoin", "bc1qar0srrr7xfkvy5l643lydnw9re59gtzzwf5mdq")
	require.NoError(t, err)
	require.Len(t, assets, 1)

	require.Equal(t, "BTC", assets[0].Symbol)
	require.Nil(t, assets[0].ContractAddress)
	require.Equal(t, "1840000", assets[0].BalanceRaw) // 2000000 - 160000 = 1840000 satoshis
	require.Equal(t, 8, assets[0].Decimals)
}

func TestTronGridProvider(t *testing.T) {
	usdtContract := "TR7NHqjeKQxGTCi8q8ZY4pL8otSzgjLj6t"
	ts := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Content-Type", "application/json")
		resp := fmt.Sprintf(`{"data":[{"balance":500000000,"trc20":[{"%s":"250000000"}]}],"success":true}`, usdtContract)
		_, _ = w.Write([]byte(resp))
	}))
	defer ts.Close()

	cfg := &CryptoTokensConfig{
		Networks: map[string]NetworkConfig{
			"tron": {
				Tokens: []TokenConfig{
					{Symbol: "USDT", ContractAddress: usdtContract, Decimals: 6},
				},
			},
		},
	}

	p := NewTronGridProvider(ts.URL, "test-key", cfg, ts.Client())
	ctx, cancel := context.WithTimeout(context.Background(), 2*time.Second)
	defer cancel()

	assets, err := p.GetBalances(ctx, "tron", "tron", "TNPeeaaTK7K93GdchkKyQVs5qnxLpmETPF")
	require.NoError(t, err)
	require.Len(t, assets, 2)

	require.Equal(t, "TRX", assets[0].Symbol)
	require.Equal(t, "500000000", assets[0].BalanceRaw)
	require.Equal(t, 6, assets[0].Decimals)

	require.Equal(t, "USDT", assets[1].Symbol)
	require.Equal(t, "250000000", assets[1].BalanceRaw)
	require.Equal(t, 6, assets[1].Decimals)
}

func TestCoinGeckoProvider(t *testing.T) {
	ts := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Content-Type", "application/json")
		_, _ = w.Write([]byte(`{
			"bitcoin":{"usd":68450.00,"usd_24h_change":2.40},
			"tether":{"usd":1.00,"usd_24h_change":0.0}
		}`))
	}))
	defer ts.Close()

	p := NewCoinGeckoProvider(ts.URL, "", ts.Client())
	ctx, cancel := context.WithTimeout(context.Background(), 2*time.Second)
	defer cancel()

	prices, err := p.GetPrices(ctx, []string{"BTC", "USDT"})
	require.NoError(t, err)
	require.Len(t, prices, 2)

	var btcPrice, usdtPrice *ports.CryptoPrice
	for i := range prices {
		if prices[i].Symbol == "BTC" {
			btcPrice = &prices[i]
		}
		if prices[i].Symbol == "USDT" {
			usdtPrice = &prices[i]
		}
	}

	require.NotNil(t, btcPrice)
	require.Equal(t, "6845000", btcPrice.USDCents)
	require.Equal(t, 240, btcPrice.Change24hBP)

	require.NotNil(t, usdtPrice)
	require.Equal(t, "100", usdtPrice.USDCents)
	require.Equal(t, 0, usdtPrice.Change24hBP)
}

func TestNobitexProvider(t *testing.T) {
	ts := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Content-Type", "application/json")
		_, _ = w.Write([]byte(`{"status":"ok","lastTradePrice":"67250"}`))
	}))
	defer ts.Close()

	p := NewNobitexProvider(ts.URL, ts.Client())
	ctx, cancel := context.WithTimeout(context.Background(), 2*time.Second)
	defer cancel()

	rate, err := p.GetUSDTIRRRate(ctx)
	require.NoError(t, err)
	require.Equal(t, "672500", rate) // 67250 * 10 = 672500 Rials
}

func TestProviders_ErrorPathsAndBodyLimits(t *testing.T) {
	t.Run("Etherscan rejects status != 1 and non-numeric result", func(t *testing.T) {
		for _, body := range []string{
			`{"status":"0","message":"NOTOK","result":"Invalid API Key"}`,
			`{"status":"1","message":"OK","result":"Max rate limit reached"}`,
		} {
			ts := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
				_, _ = w.Write([]byte(body))
			}))
			p := NewEtherscanProvider(ts.URL, "k", &CryptoTokensConfig{}, ts.Client())
			_, err := p.GetBalances(context.Background(), "evm", "ethereum", "0x5aAeb6053F3E94C9b9A09f33669435E7Ef1BeAed")
			ts.Close()
			require.Error(t, err, "expected error for etherscan body: %s", body)
		}
	})

	t.Run("TronGrid rejects success=false", func(t *testing.T) {
		ts := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
			_, _ = w.Write([]byte(`{"success":false,"data":[]}`))
		}))
		defer ts.Close()
		p := NewTronGridProvider(ts.URL, "k", &CryptoTokensConfig{}, ts.Client())
		_, err := p.GetBalances(context.Background(), "tron", "tron", "TNPeeaaTK7K93GdchkKyQVs5qnxLpmETPF")
		require.Error(t, err)
	})

	t.Run("Nobitex rejects status != ok", func(t *testing.T) {
		ts := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
			_, _ = w.Write([]byte(`{"status":"failed","lastTradePrice":"67250"}`))
		}))
		defer ts.Close()
		p := NewNobitexProvider(ts.URL, ts.Client())
		_, err := p.GetUSDTIRRRate(context.Background())
		require.Error(t, err)
	})

	t.Run("Oversized >2MiB body is capped and rejected", func(t *testing.T) {
		oversized := make([]byte, (2<<20)+1024)
		for i := range oversized {
			oversized[i] = ' '
		}
		oversized[0] = '{'
		oversized[len(oversized)-1] = '}'

		ts := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
			_, _ = w.Write(oversized)
		}))
		defer ts.Close()

		_, err := NewEsploraProvider(ts.URL, ts.Client()).GetBalances(context.Background(), "bitcoin", "bitcoin", "bc1qw508d6qejxtdg4y5r3zarvary0c5xw7kv8f3t4")
		require.Error(t, err)

		_, err = NewCoinGeckoProvider(ts.URL, "", ts.Client()).GetPrices(context.Background(), []string{"BTC"})
		require.Error(t, err)
	})
}

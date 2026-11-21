package crypto

import (
	"context"
	"errors"
	"testing"

	"github.com/stretchr/testify/require"

	ports "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports/crypto"
)

type failingBalanceProvider struct{}

func (failingBalanceProvider) GetBalances(context.Context, string, string, string) ([]ports.AssetBalance, error) {
	return nil, errors.New("upstream 503")
}

type failingPriceProvider struct{}

func (failingPriceProvider) GetPrices(context.Context, []string) ([]ports.CryptoPrice, error) {
	return nil, errors.New("upstream 429")
}

type failingIRRProvider struct{}

func (failingIRRProvider) GetUSDTIRRRate(context.Context) (string, error) {
	return "", errors.New("upstream 502 geo-fence")
}

func TestFallbackProviders_ReturnDemoDataOnUpstreamError(t *testing.T) {
	ctx := context.Background()
	fake := NewFakeCryptoProvider()

	bal := NewFallbackBalanceProvider(failingBalanceProvider{}, fake)
	assets, err := bal.GetBalances(ctx, "evm", "ethereum", "0x5aAeb6053F3E94C9b9A09f33669435E7Ef1BeAed")
	require.NoError(t, err)
	require.NotEmpty(t, assets)

	price := NewFallbackPriceProvider(failingPriceProvider{}, fake)
	prices, err := price.GetPrices(ctx, []string{"BTC", "ETH"})
	require.NoError(t, err)
	require.Len(t, prices, 2)

	irr := NewFallbackIRRRateProvider(failingIRRProvider{}, fake)
	rate, err := irr.GetUSDTIRRRate(ctx)
	require.NoError(t, err)
	require.NotEmpty(t, rate)
}

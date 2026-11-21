package crypto

import (
	"context"
	"errors"
	"testing"

	"github.com/stretchr/testify/require"

	ports "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports/crypto"
)

func TestFakeCryptoProvider(t *testing.T) {
	fake := NewFakeCryptoProvider()
	ctx := context.Background()

	// 1. Initial balances
	res, err := fake.GetBalances(ctx, "evm", "ethereum", "0x52908400098527886E0F7030069857D2E4169EE7")
	require.NoError(t, err)
	require.NotEmpty(t, res)
	require.Equal(t, 1, fake.GetBalanceCallCount("ethereum", "0x52908400098527886E0F7030069857D2E4169EE7"))

	// 2. Set custom balance
	fake.SetBalance("test_net", "test_addr", []ports.AssetBalance{
		{Symbol: "CUSTOM", BalanceRaw: "500", Decimals: 6},
	})
	res2, err := fake.GetBalances(ctx, "test_net", "test_net", "test_addr")
	require.NoError(t, err)
	require.Len(t, res2, 1)
	require.Equal(t, "CUSTOM", res2[0].Symbol)

	// 3. Set balance error
	fake.SetBalanceError(errors.New("mocked error"))
	_, err = fake.GetBalances(ctx, "evm", "ethereum", "0x123")
	require.Error(t, err)
	fake.SetBalanceError(nil)

	// 4. Prices
	prices, err := fake.GetPrices(ctx, []string{"BTC", "ETH"})
	require.NoError(t, err)
	require.Len(t, prices, 2)

	fake.SetPriceError(errors.New("price error"))
	_, err = fake.GetPrices(ctx, []string{"BTC"})
	require.Error(t, err)
	fake.SetPriceError(nil)

	// 5. IRR rate
	rate, err := fake.GetUSDTIRRRate(ctx)
	require.NoError(t, err)
	require.Equal(t, "672500", rate)

	fake.SetIRRError(errors.New("irr error"))
	_, err = fake.GetUSDTIRRRate(ctx)
	require.Error(t, err)
}

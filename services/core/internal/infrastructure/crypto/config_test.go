package crypto

import (
	"testing"

	"github.com/stretchr/testify/require"
)

func TestLoadCryptoTokensConfig(t *testing.T) {
	path, err := FindTokensConfigFile()
	require.NoError(t, err)

	cfg, err := LoadCryptoTokensConfig(path)
	require.NoError(t, err)
	require.NotNil(t, cfg)

	// Check networks
	require.Contains(t, cfg.Networks, "ethereum")
	require.Contains(t, cfg.Networks, "arbitrum")
	require.Contains(t, cfg.Networks, "polygon")
	require.Contains(t, cfg.Networks, "bsc")
	require.Contains(t, cfg.Networks, "tron")

	ethTokens := cfg.Networks["ethereum"].Tokens
	require.NotEmpty(t, ethTokens)
	require.Equal(t, "USDT", ethTokens[0].Symbol)
	require.Equal(t, 6, ethTokens[0].Decimals)
}

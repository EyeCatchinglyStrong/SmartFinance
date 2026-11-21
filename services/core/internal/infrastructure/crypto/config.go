package crypto

import (
	"fmt"
	"os"
	"path/filepath"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/config"
)

// TokenConfig represents a configured ERC-20 / TRC-20 / BEP-20 token.
type TokenConfig = config.TokenConfig

// NetworkConfig represents network tokens configuration.
type NetworkConfig = config.NetworkTokensConfig

// CryptoTokensConfig holds all network token configurations.
type CryptoTokensConfig = config.CryptoTokensConfig

// LoadDefaultCryptoTokensConfig loads and validates the embedded crypto_tokens.yaml.
func LoadDefaultCryptoTokensConfig() (*CryptoTokensConfig, error) {
	return config.LoadDefaultCryptoTokensConfig()
}

// LoadCryptoTokensConfig loads and validates the crypto token configurations from a YAML file.
func LoadCryptoTokensConfig(path string) (*CryptoTokensConfig, error) {
	return config.LoadCryptoTokensConfig(path)
}

// FindTokensConfigFile resolves the config file path relative to repo or cwd.
func FindTokensConfigFile() (string, error) {
	candidates := []string{
		"config/crypto_tokens.yaml",
		"services/core/config/crypto_tokens.yaml",
		"../../config/crypto_tokens.yaml",
		"../../../config/crypto_tokens.yaml",
		"../../../../config/crypto_tokens.yaml",
	}

	for _, c := range candidates {
		abs, err := filepath.Abs(c)
		if err == nil {
			if _, err := os.Stat(abs); err == nil {
				return abs, nil
			}
		}
	}

	return "", fmt.Errorf("crypto_tokens.yaml not found in candidate paths")
}

package crypto

import (
	"fmt"
	"os"
	"path/filepath"

	"gopkg.in/yaml.v3"
)

// TokenConfig represents a configured ERC-20 / TRC-20 / BEP-20 token.
type TokenConfig struct {
	Symbol          string `yaml:"symbol"`
	ContractAddress string `yaml:"contract_address"`
	Decimals        int    `yaml:"decimals"`
}

// NetworkConfig represents network tokens configuration.
type NetworkConfig struct {
	Tokens []TokenConfig `yaml:"tokens"`
}

// CryptoTokensConfig holds all network token configurations.
type CryptoTokensConfig struct {
	Networks map[string]NetworkConfig `yaml:"networks"`
}

// LoadCryptoTokensConfig loads the crypto token configurations from a YAML file.
func LoadCryptoTokensConfig(path string) (*CryptoTokensConfig, error) {
	data, err := os.ReadFile(path)
	if err != nil {
		return nil, fmt.Errorf("read crypto tokens config: %w", err)
	}

	var cfg CryptoTokensConfig
	if err := yaml.Unmarshal(data, &cfg); err != nil {
		return nil, fmt.Errorf("unmarshal crypto tokens config: %w", err)
	}

	// Validate config
	for net, netCfg := range cfg.Networks {
		for _, tok := range netCfg.Tokens {
			if tok.Symbol == "" {
				return nil, fmt.Errorf("network %s: token missing symbol", net)
			}
			if tok.ContractAddress == "" {
				return nil, fmt.Errorf("network %s: token %s missing contract_address", net, tok.Symbol)
			}
			if tok.Decimals <= 0 {
				return nil, fmt.Errorf("network %s: token %s invalid decimals %d", net, tok.Symbol, tok.Decimals)
			}
		}
	}

	return &cfg, nil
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

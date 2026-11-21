package config_test

import (
	"path/filepath"
	"strings"
	"testing"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/config"
)

func TestCryptoTokensConfigValidation(t *testing.T) {
	configPath := filepath.Join("..", "config", "crypto_tokens.yaml")
	cfg, err := config.LoadCryptoTokensConfig(configPath)
	if err != nil {
		t.Fatalf("failed to load crypto_tokens.yaml: %v", err)
	}

	if err := cfg.Validate(); err != nil {
		t.Fatalf("valid crypto_tokens.yaml failed validation: %v", err)
	}

	requiredNetworks := []string{"ethereum", "arbitrum", "polygon", "bsc", "tron"}
	for _, net := range requiredNetworks {
		tokens, ok := cfg.Networks[net]
		if !ok || len(tokens.Tokens) == 0 {
			t.Errorf("missing network or tokens for %s", net)
		}
	}

	var foundTronUSDT bool
	for _, tok := range cfg.Networks["tron"].Tokens {
		if tok.Symbol == "USDT" {
			foundTronUSDT = true
			if tok.ContractAddress != "TR7NHqjeKQxGTCi8q8ZY4pL8otSzgjLj6t" {
				t.Errorf("tron USDT contract = %q, want TR7NHqjeKQxGTCi8q8ZY4pL8otSzgjLj6t", tok.ContractAddress)
			}
		}
	}
	if !foundTronUSDT {
		t.Error("tron USDT not found in crypto_tokens.yaml")
	}

	if _, err := config.LoadDefaultCryptoTokensConfig(); err != nil {
		t.Fatalf("LoadDefaultCryptoTokensConfig failed: %v", err)
	}
}

func TestCryptoTokensConfigInvalidCases(t *testing.T) {
	t.Run("invalid EVM contract address format", func(t *testing.T) {
		yamlData := `
networks:
  ethereum:
    tokens:
      - symbol: USDT
        contract_address: "invalid-address"
        decimals: 6
`
		_, err := config.ParseCryptoTokensConfig([]byte(yamlData))
		if err == nil || !strings.Contains(err.Error(), "invalid EVM contract address") {
			t.Errorf("expected EVM address validation error, got: %v", err)
		}
	})

	t.Run("invalid Tron contract address format", func(t *testing.T) {
		yamlData := `
networks:
  tron:
    tokens:
      - symbol: USDT
        contract_address: "0x1234567890123456789012345678901234567890"
        decimals: 6
`
		_, err := config.ParseCryptoTokensConfig([]byte(yamlData))
		if err == nil || !strings.Contains(err.Error(), "invalid Tron contract address") {
			t.Errorf("expected Tron address validation error, got: %v", err)
		}
	})

	t.Run("invalid decimals", func(t *testing.T) {
		yamlData := `
networks:
  ethereum:
    tokens:
      - symbol: USDT
        contract_address: "0xdAC17F958D2ee523a2206206994597C13D831ec7"
        decimals: 0
`
		_, err := config.ParseCryptoTokensConfig([]byte(yamlData))
		if err == nil || !strings.Contains(err.Error(), "decimals must be between 1 and 18") {
			t.Errorf("expected decimals validation error, got: %v", err)
		}
	})
}

package config

import (
	"fmt"
	"os"
	"regexp"

	"gopkg.in/yaml.v3"
)

var (
	evmAddressRegex  = regexp.MustCompile(`^0x[0-9a-fA-F]{40}$`)
	tronAddressRegex = regexp.MustCompile(`^T[1-9A-HJ-NP-za-km-z]{33}$`)
)

type TokenConfig struct {
	Symbol          string `yaml:"symbol"`
	ContractAddress string `yaml:"contract_address"`
	Decimals        int    `yaml:"decimals"`
}

type NetworkTokensConfig struct {
	Tokens []TokenConfig `yaml:"tokens"`
}

type CryptoTokensConfig struct {
	Networks map[string]NetworkTokensConfig `yaml:"networks"`
}

// LoadCryptoTokensConfig loads and validates the YAML token configuration file.
func LoadCryptoTokensConfig(path string) (*CryptoTokensConfig, error) {
	data, err := os.ReadFile(path)
	if err != nil {
		return nil, fmt.Errorf("failed to read crypto tokens config: %w", err)
	}
	return ParseCryptoTokensConfig(data)
}

// ParseCryptoTokensConfig parses and validates raw YAML bytes.
func ParseCryptoTokensConfig(data []byte) (*CryptoTokensConfig, error) {
	var cfg CryptoTokensConfig
	if err := yaml.Unmarshal(data, &cfg); err != nil {
		return nil, fmt.Errorf("failed to unmarshal crypto tokens yaml: %w", err)
	}
	if err := cfg.Validate(); err != nil {
		return nil, err
	}
	return &cfg, nil
}

// Validate verifies the token rules per FR-014.
func (c *CryptoTokensConfig) Validate() error {
	if len(c.Networks) == 0 {
		return fmt.Errorf("networks map cannot be empty")
	}

	for net, netCfg := range c.Networks {
		if len(netCfg.Tokens) == 0 {
			return fmt.Errorf("network %q must define at least one token", net)
		}
		for _, tok := range netCfg.Tokens {
			if tok.Symbol == "" {
				return fmt.Errorf("network %q token symbol cannot be empty", net)
			}
			if tok.Decimals < 1 || tok.Decimals > 18 {
				return fmt.Errorf("network %q token %q decimals must be between 1 and 18, got %d", net, tok.Symbol, tok.Decimals)
			}
			if net == "tron" {
				if !tronAddressRegex.MatchString(tok.ContractAddress) {
					return fmt.Errorf("network %q token %q has invalid Tron contract address: %q", net, tok.Symbol, tok.ContractAddress)
				}
			} else {
				// EVM networks (ethereum, arbitrum, polygon, bsc)
				if !evmAddressRegex.MatchString(tok.ContractAddress) {
					return fmt.Errorf("network %q token %q has invalid EVM contract address: %q", net, tok.Symbol, tok.ContractAddress)
				}
			}
		}
	}
	return nil
}

package config

import (
	"bytes"
	"crypto/sha256"
	_ "embed"
	"fmt"
	"math/big"
	"os"
	"regexp"
	"strings"

	"gopkg.in/yaml.v3"
)

//go:embed crypto_tokens.yaml
var defaultCryptoTokensYAML []byte

var (
	evmAddressRegex  = regexp.MustCompile(`^0x[0-9a-fA-F]{40}$`)
	tronAddressRegex = regexp.MustCompile(`^T[1-9A-HJ-NP-Za-km-z]{33}$`)
)

const base58Alphabet = "123456789ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz"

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

// LoadDefaultCryptoTokensConfig loads and validates the embedded crypto_tokens.yaml.
func LoadDefaultCryptoTokensConfig() (*CryptoTokensConfig, error) {
	return ParseCryptoTokensConfig(defaultCryptoTokensYAML)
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
				if !isValidTronAddress(tok.ContractAddress) {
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

func isValidTronAddress(addr string) bool {
	if !tronAddressRegex.MatchString(addr) {
		return false
	}
	decoded, err := decodeBase58Check(addr)
	if err != nil || len(decoded) != 21 || decoded[0] != 0x41 {
		return false
	}
	return true
}

func decodeBase58Check(s string) ([]byte, error) {
	num := big.NewInt(0)
	radix := big.NewInt(58)
	for i := 0; i < len(s); i++ {
		idx := strings.IndexByte(base58Alphabet, s[i])
		if idx < 0 {
			return nil, fmt.Errorf("invalid base58 character %q", s[i])
		}
		num.Mul(num, radix)
		num.Add(num, big.NewInt(int64(idx)))
	}
	raw := num.Bytes()
	leadingZeros := 0
	for i := 0; i < len(s) && s[i] == '1'; i++ {
		leadingZeros++
	}
	buf := make([]byte, leadingZeros+len(raw))
	copy(buf[leadingZeros:], raw)
	if len(buf) < 5 {
		return nil, fmt.Errorf("decoded base58 too short")
	}
	payload := buf[:len(buf)-4]
	checksum := buf[len(buf)-4:]
	h1 := sha256.Sum256(payload)
	h2 := sha256.Sum256(h1[:])
	if !bytes.Equal(checksum, h2[:4]) {
		return nil, fmt.Errorf("base58check checksum mismatch")
	}
	return payload, nil
}

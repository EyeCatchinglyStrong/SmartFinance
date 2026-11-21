package address

import (
	"bytes"
	"crypto/sha256"
	"errors"
	"math/big"
	"net/url"
	"strings"

	"golang.org/x/crypto/sha3"
)

// Result represents the result of validating a crypto address or secret.
type Result struct {
	Valid         bool              `json:"valid"`
	RefusedSecret bool              `json:"refused_secret"`
	Format        string            `json:"format,omitempty"`
	Normalized    string            `json:"normalized,omitempty"`
	URIParams     map[string]string `json:"uri_params,omitempty"`
	Error         string            `json:"error,omitempty"`
}

const base58Alphabet = "123456789ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz"
const bech32Charset = "qpzry9x8gf2tvdw0s3jn54khce6mua7l"

var bech32Gen = [5]uint32{0x3b6a57b2, 0x26508e6d, 0x1ea119fa, 0x3d4233dd, 0x2a1462b3}

func bech32Polymod(values []byte) uint32 {
	chk := uint32(1)
	for _, v := range values {
		b := chk >> 25
		chk = ((chk & 0x1ffffff) << 5) ^ uint32(v)
		for i := 0; i < 5; i++ {
			if (b>>i)&1 == 1 {
				chk ^= bech32Gen[i]
			}
		}
	}
	return chk
}

func bech32HRPExpand(hrp string) []byte {
	ret := make([]byte, 0, len(hrp)*2+1)
	for i := 0; i < len(hrp); i++ {
		ret = append(ret, hrp[i]>>5)
	}
	ret = append(ret, 0)
	for i := 0; i < len(hrp); i++ {
		ret = append(ret, hrp[i]&31)
	}
	return ret
}

func isAllHex(s string) bool {
	for i := 0; i < len(s); i++ {
		c := s[i]
		if !((c >= '0' && c <= '9') || (c >= 'a' && c <= 'f') || (c >= 'A' && c <= 'F')) {
			return false
		}
	}
	return true
}

func isAllBase58(s string) bool {
	for i := 0; i < len(s); i++ {
		if strings.IndexByte(base58Alphabet, s[i]) == -1 {
			return false
		}
	}
	return true
}

func isAllAlphanumeric(s string) bool {
	for i := 0; i < len(s); i++ {
		c := s[i]
		if !((c >= '0' && c <= '9') || (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')) {
			return false
		}
	}
	return true
}

func base58Decode(input string) ([]byte, error) {
	n := new(big.Int)
	radix := big.NewInt(58)
	for i := 0; i < len(input); i++ {
		c := input[i]
		idx := strings.IndexByte(base58Alphabet, c)
		if idx == -1 {
			return nil, errors.New("invalid base58 character")
		}
		n.Mul(n, radix)
		n.Add(n, big.NewInt(int64(idx)))
	}

	raw := n.Bytes()
	leadingZeros := 0
	for i := 0; i < len(input); i++ {
		if input[i] == '1' {
			leadingZeros++
		} else {
			break
		}
	}

	result := make([]byte, leadingZeros+len(raw))
	copy(result[leadingZeros:], raw)
	return result, nil
}

func checkSecretRefusal(input string) *Result {
	trimmed := strings.TrimSpace(input)

	// 1. BIP-39 mnemonic
	words := strings.Fields(trimmed)
	wordCount := len(words)
	if wordCount == 12 || wordCount == 15 || wordCount == 18 || wordCount == 21 || wordCount == 24 {
		allMatch := true
		for _, w := range words {
			lower := strings.ToLower(w)
			if _, ok := bip39EnglishWordMap[lower]; !ok {
				allMatch = false
				break
			}
		}
		if allMatch {
			return &Result{
				Valid:         false,
				RefusedSecret: true,
				Format:        "bip39-mnemonic",
				Error:         "refused_secret_mnemonic",
			}
		}
	}

	// 2. 64-hex private key (with or without 0x)
	hexCandidate := trimmed
	if strings.HasPrefix(hexCandidate, "0x") || strings.HasPrefix(hexCandidate, "0X") {
		hexCandidate = hexCandidate[2:]
	}
	if len(hexCandidate) == 64 && isAllHex(hexCandidate) {
		return &Result{
			Valid:         false,
			RefusedSecret: true,
			Format:        "private-key-hex",
			Error:         "refused_secret_private_key",
		}
	}

	// 3. WIF private key
	if (len(trimmed) == 51 && trimmed[0] == '5') || (len(trimmed) == 52 && (trimmed[0] == 'K' || trimmed[0] == 'L')) {
		if isAllAlphanumeric(trimmed) {
			return &Result{
				Valid:         false,
				RefusedSecret: true,
				Format:        "wif",
				Error:         "refused_secret_wif",
			}
		}
	}

	// 4. Extended private keys
	if strings.HasPrefix(trimmed, "xprv") || strings.HasPrefix(trimmed, "yprv") || strings.HasPrefix(trimmed, "zprv") {
		if isAllBase58(trimmed) {
			return &Result{
				Valid:         false,
				RefusedSecret: true,
				Format:        "extended-private-key",
				Error:         "refused_secret_xprv",
			}
		}
	}

	return nil
}

func parseBIP21URI(input string) (scheme string, address string, params map[string]string, isURI bool) {
	colonIdx := strings.Index(input, ":")
	if colonIdx == -1 {
		return "", "", nil, false
	}
	sch := strings.ToLower(input[:colonIdx])
	if sch != "bitcoin" && sch != "ethereum" && sch != "tron" {
		return "", "", nil, false
	}

	rest := input[colonIdx+1:]
	qIdx := strings.Index(rest, "?")
	addrPart := rest
	queryPart := ""
	if qIdx != -1 {
		addrPart = rest[:qIdx]
		queryPart = rest[qIdx+1:]
	}

	params = make(map[string]string)
	params["address"] = addrPart
	if queryPart != "" {
		qValues, err := url.ParseQuery(queryPart)
		if err == nil {
			for k, v := range qValues {
				if len(v) > 0 {
					params[k] = v[0]
				}
			}
		}
	}

	return sch, addrPart, params, true
}

func isEVMNetwork(network string) bool {
	switch strings.ToLower(network) {
	case "ethereum", "arbitrum", "polygon", "optimism", "base", "bsc":
		return true
	default:
		return false
	}
}

func validateEVM(input string) (Result, error) {
	if !strings.HasPrefix(input, "0x") && !strings.HasPrefix(input, "0X") {
		return Result{Valid: false, Format: "eip55", Error: "invalid_characters"}, errors.New("invalid_characters")
	}
	if len(input) != 42 {
		return Result{Valid: false, Format: "eip55", Error: "invalid_length"}, errors.New("invalid_length")
	}
	hexPart := input[2:]
	if !isAllHex(hexPart) {
		return Result{Valid: false, Format: "eip55", Error: "invalid_characters"}, errors.New("invalid_characters")
	}

	hasLower := false
	hasUpper := false
	for i := 0; i < len(hexPart); i++ {
		c := hexPart[i]
		if c >= 'a' && c <= 'f' {
			hasLower = true
		} else if c >= 'A' && c <= 'F' {
			hasUpper = true
		}
	}
	isMixed := hasLower && hasUpper

	lowerHex := strings.ToLower(hexPart)
	hasher := sha3.NewLegacyKeccak256()
	hasher.Write([]byte(lowerHex))
	hash := hasher.Sum(nil)

	var normBuilder strings.Builder
	normBuilder.WriteString("0x")
	match := true
	for i := 0; i < len(lowerHex); i++ {
		c := lowerHex[i]
		hashByte := hash[i/2]
		var nibble byte
		if i%2 == 0 {
			nibble = (hashByte >> 4) & 0x0f
		} else {
			nibble = hashByte & 0x0f
		}

		expectedChar := c
		if c >= 'a' && c <= 'f' && nibble >= 8 {
			expectedChar = c - 32 // uppercase
		}
		normBuilder.WriteByte(expectedChar)
		if isMixed && hexPart[i] != expectedChar {
			match = false
		}
	}

	if isMixed && !match {
		return Result{Valid: false, Format: "eip55", Error: "bad_checksum"}, errors.New("bad_checksum")
	}

	fmt := "eip55"
	if !isMixed {
		fmt = "hex"
	}

	return Result{
		Valid:      true,
		Format:     fmt,
		Normalized: normBuilder.String(),
	}, nil
}

func convertBits5to8(data []byte) ([]byte, bool) {
	var acc int
	var bits int
	out := make([]byte, 0, len(data)*5/8)
	for _, v := range data {
		acc = (acc << 5) | int(v)
		bits += 5
		for bits >= 8 {
			bits -= 8
			out = append(out, byte((acc>>bits)&0xff))
		}
	}
	if bits >= 5 || ((acc<<(8-bits))&0xff) != 0 {
		return nil, false
	}
	return out, true
}

func validateBitcoin(input string) (Result, error) {
	lower := strings.ToLower(input)
	upper := strings.ToUpper(input)

	if strings.HasPrefix(lower, "tb1") {
		return Result{Valid: false, Format: "bech32", Error: "wrong_network"}, errors.New("wrong_network")
	}

	if strings.HasPrefix(lower, "bc1") {
		if input != lower && input != upper {
			return Result{Valid: false, Format: "bech32", Error: "invalid_characters"}, errors.New("invalid_characters")
		}
		if len(lower) > 90 {
			return Result{Valid: false, Format: "bech32", Error: "invalid_length"}, errors.New("invalid_length")
		}

		sepIdx := strings.LastIndex(lower, "1")
		if sepIdx < 1 || sepIdx+7 > len(lower) {
			return Result{Valid: false, Format: "bech32", Error: "invalid_length"}, errors.New("invalid_length")
		}
		hrp := lower[:sepIdx]
		if hrp != "bc" {
			return Result{Valid: false, Format: "bech32", Error: "wrong_network"}, errors.New("wrong_network")
		}

		dataPart := lower[sepIdx+1:]
		data := make([]byte, len(dataPart))
		for i := 0; i < len(dataPart); i++ {
			c := dataPart[i]
			idx := strings.IndexByte(bech32Charset, c)
			if idx == -1 {
				return Result{Valid: false, Format: "bech32", Error: "invalid_characters"}, errors.New("invalid_characters")
			}
			data[i] = byte(idx)
		}

		polymod := bech32Polymod(append(bech32HRPExpand(hrp), data...))
		witnessVersion := data[0]
		if witnessVersion > 16 {
			return Result{Valid: false, Format: "bech32", Error: "bad_checksum"}, errors.New("bad_checksum")
		}

		prog, ok := convertBits5to8(data[1 : len(data)-6])
		if !ok || len(prog) < 2 || len(prog) > 40 {
			return Result{Valid: false, Format: "bech32", Error: "invalid_length"}, errors.New("invalid_length")
		}

		if witnessVersion == 0 {
			if len(prog) != 20 && len(prog) != 32 {
				return Result{Valid: false, Format: "bech32", Error: "invalid_length"}, errors.New("invalid_length")
			}
			if polymod != 1 {
				return Result{Valid: false, Format: "bech32", Error: "bad_checksum"}, errors.New("bad_checksum")
			}
			return Result{
				Valid:      true,
				Format:     "bech32",
				Normalized: lower,
			}, nil
		}

		if polymod != 0x2bc830a3 {
			return Result{Valid: false, Format: "bech32m", Error: "bad_checksum"}, errors.New("bad_checksum")
		}
		return Result{
			Valid:      true,
			Format:     "bech32m",
			Normalized: lower,
		}, nil
	}

	// Base58Check
	if len(input) < 25 || len(input) > 35 {
		return Result{Valid: false, Format: "base58check", Error: "invalid_length"}, errors.New("invalid_length")
	}
	if !isAllBase58(input) {
		return Result{Valid: false, Format: "base58check", Error: "invalid_characters"}, errors.New("invalid_characters")
	}

	decoded, err := base58Decode(input)
	if err != nil {
		return Result{Valid: false, Format: "base58check", Error: "invalid_characters"}, errors.New("invalid_characters")
	}
	if len(decoded) != 25 {
		return Result{Valid: false, Format: "base58check", Error: "invalid_length"}, errors.New("invalid_length")
	}

	payload := decoded[:21]
	checksum := decoded[21:]
	h1 := sha256.Sum256(payload)
	h2 := sha256.Sum256(h1[:])
	if !bytes.Equal(h2[:4], checksum) {
		return Result{Valid: false, Format: "base58check", Error: "bad_checksum"}, errors.New("bad_checksum")
	}

	version := decoded[0]
	var fmt string
	if version == 0x00 {
		fmt = "base58check-p2pkh"
	} else if version == 0x05 {
		fmt = "base58check-p2sh"
	} else {
		return Result{Valid: false, Format: "base58check", Error: "wrong_network"}, errors.New("wrong_network")
	}

	return Result{
		Valid:      true,
		Format:     fmt,
		Normalized: input,
	}, nil
}

func validateTron(input string) (Result, error) {
	if len(input) < 25 || len(input) > 35 {
		return Result{Valid: false, Format: "tron-base58check", Error: "invalid_length"}, errors.New("invalid_length")
	}
	if !isAllBase58(input) {
		return Result{Valid: false, Format: "tron-base58check", Error: "invalid_characters"}, errors.New("invalid_characters")
	}

	decoded, err := base58Decode(input)
	if err != nil {
		return Result{Valid: false, Format: "tron-base58check", Error: "invalid_characters"}, errors.New("invalid_characters")
	}
	if len(decoded) != 25 {
		return Result{Valid: false, Format: "tron-base58check", Error: "invalid_length"}, errors.New("invalid_length")
	}

	payload := decoded[:21]
	checksum := decoded[21:]
	h1 := sha256.Sum256(payload)
	h2 := sha256.Sum256(h1[:])
	if !bytes.Equal(h2[:4], checksum) {
		return Result{Valid: false, Format: "tron-base58check", Error: "bad_checksum"}, errors.New("bad_checksum")
	}

	version := decoded[0]
	if version != 0x41 {
		return Result{Valid: false, Format: "tron-base58check", Error: "wrong_network"}, errors.New("wrong_network")
	}

	return Result{
		Valid:      true,
		Format:     "tron-base58check",
		Normalized: input,
	}, nil
}

// Validate checks if the input is a valid cryptocurrency address for the given network,
// parses BIP-21 URIs, and strictly refuses secrets (mnemonics, private keys, WIF, extended keys).
func Validate(network string, input string) (Result, error) {
	trimmed := strings.TrimSpace(input)
	if trimmed == "" {
		return Result{Valid: false, Error: "invalid_length"}, errors.New("invalid_length")
	}

	// 1. Secret refusal check
	if secretRes := checkSecretRefusal(trimmed); secretRes != nil {
		return *secretRes, errors.New(secretRes.Error)
	}

	netLower := strings.ToLower(network)

	// 2. BIP-21 URI check
	if scheme, addrPart, params, isURI := parseBIP21URI(trimmed); isURI {
		if netLower == "bitcoin" && scheme != "bitcoin" {
			return Result{Valid: false, Format: "bip21-uri", Error: "wrong_network"}, errors.New("wrong_network")
		}
		if isEVMNetwork(netLower) && scheme != "ethereum" {
			return Result{Valid: false, Format: "bip21-uri", Error: "wrong_network"}, errors.New("wrong_network")
		}
		if netLower == "tron" && scheme != "tron" {
			return Result{Valid: false, Format: "bip21-uri", Error: "wrong_network"}, errors.New("wrong_network")
		}

		innerRes, err := Validate(network, addrPart)
		if err != nil || !innerRes.Valid {
			return Result{Valid: false, Format: "bip21-uri", Error: innerRes.Error}, err
		}

		return Result{
			Valid:      true,
			Format:     "bip21-uri",
			Normalized: innerRes.Normalized,
			URIParams:  params,
		}, nil
	}

	// 3. Network-specific address validation
	if isEVMNetwork(netLower) {
		return validateEVM(trimmed)
	}

	switch netLower {
	case "bitcoin":
		return validateBitcoin(trimmed)
	case "tron":
		return validateTron(trimmed)
	case "any":
		// Try EVM
		if res, err := validateEVM(trimmed); err == nil && res.Valid {
			return res, nil
		}
		// Try Bitcoin
		if res, err := validateBitcoin(trimmed); err == nil && res.Valid {
			return res, nil
		}
		// Try Tron
		if res, err := validateTron(trimmed); err == nil && res.Valid {
			return res, nil
		}
		return Result{Valid: false, Error: "invalid_characters"}, errors.New("invalid_characters")
	default:
		return Result{Valid: false, Error: "wrong_network"}, errors.New("wrong_network")
	}
}

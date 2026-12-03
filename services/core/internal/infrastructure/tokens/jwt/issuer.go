// Package jwt implements EdDSA (Ed25519) access token issuance and verification
// for guest devices and authenticated users (feature 005, FR-031, #856).
package jwt

import (
	"crypto/ed25519"
	"crypto/rand"
	"crypto/sha256"
	"crypto/subtle"
	"crypto/x509"
	"encoding/base64"
	"encoding/json"
	"encoding/pem"
	"errors"
	"fmt"
	"os"
	"strings"
	"time"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/uuidv7"
)

const (
	// AccessTokenTTL is the default access token lifetime (15 minutes per openapi TokenPair).
	AccessTokenTTL = 15 * time.Minute
	jwtIssuer      = "smartfinance-core"
	jwtAudience    = "api"
	smokeDeviceID  = "01900000-0000-7000-8000-000000000001"
)

var (
	ErrInvalidToken = errors.New("jwt: invalid token")
	ErrExpiredToken = errors.New("jwt: token expired")
)

// Claims represents verified EdDSA JWT claims for /v1/* callers.
type Claims struct {
	Subject  string `json:"sub"`
	DeviceID string `json:"did"`
	UserID   string `json:"uid,omitempty"`
	Role     string `json:"role"` // "guest" or "user"
	Audience string `json:"aud"`
	Issuer   string `json:"iss"`
	IssuedAt int64  `json:"iat"`
	Expires  int64  `json:"exp"`
	TokenID  string `json:"jti"`
}

// IsGuest reports whether the claims belong to an anonymous guest device.
func (c Claims) IsGuest() bool {
	return c.Role == "guest" || c.UserID == ""
}

type jwtHeader struct {
	Alg string `json:"alg"`
	Typ string `json:"typ"`
}

// Issuer signs and verifies EdDSA JWTs and optionally accepts a non-production
// static smoke token in local/ci/staging environments.
type Issuer struct {
	priv       ed25519.PrivateKey
	pub        ed25519.PublicKey
	ttl        time.Duration
	now        func() time.Time
	smokeToken string // non-empty only outside production
}

// Config configures the EdDSA Issuer.
type Config struct {
	Env        string
	KeyFile    string
	SmokeToken string
	TTL        time.Duration
}

// NewIssuer builds an EdDSA JWT Issuer. In production, KeyFile is mandatory and
// SmokeToken is always ignored. Outside production, a deterministic dev key is
// used when KeyFile is unset so local/staging compose stacks boot cleanly.
func NewIssuer(cfg Config) (*Issuer, error) {
	env := strings.ToLower(strings.TrimSpace(cfg.Env))
	var priv ed25519.PrivateKey
	if path := strings.TrimSpace(cfg.KeyFile); path != "" {
		raw, err := os.ReadFile(path)
		if err != nil {
			return nil, fmt.Errorf("jwt: read signing key file: %w", err)
		}
		priv, err = parseEd25519PrivateKey(raw)
		if err != nil {
			return nil, err
		}
	} else {
		if env == "production" {
			return nil, errors.New("jwt: JWT_SIGNING_KEY_FILE is required in production")
		}
		seed := sha256.Sum256([]byte("smartfinance-dev-jwt-ed25519-key-v1"))
		priv = ed25519.NewKeyFromSeed(seed[:])
	}

	ttl := cfg.TTL
	if ttl <= 0 {
		ttl = AccessTokenTTL
	}

	smoke := ""
	if env != "production" {
		smoke = strings.TrimSpace(cfg.SmokeToken)
		if smoke == "" {
			smoke = "demo-smoke"
		}
	}

	return &Issuer{
		priv:       priv,
		pub:        priv.Public().(ed25519.PublicKey),
		ttl:        ttl,
		now:        time.Now,
		smokeToken: smoke,
	}, nil
}

// IssueGuest mints an EdDSA JWT for a registered anonymous guest device.
func (i *Issuer) IssueGuest(deviceID string) (string, int, error) {
	return i.issue(deviceID, "", "guest")
}

// IssueUser mints an EdDSA JWT for an authenticated user on a device.
func (i *Issuer) IssueUser(deviceID, userID string) (string, int, error) {
	return i.issue(deviceID, userID, "user")
}

func (i *Issuer) issue(deviceID, userID, role string) (string, int, error) {
	now := i.now().UTC()
	exp := now.Add(i.ttl)
	sub := userID
	if sub == "" {
		sub = deviceID
	}
	claims := Claims{
		Subject:  sub,
		DeviceID: deviceID,
		UserID:   userID,
		Role:     role,
		Audience: jwtAudience,
		Issuer:   jwtIssuer,
		IssuedAt: now.Unix(),
		Expires:  exp.Unix(),
		TokenID:  uuidv7.New().String(),
	}
	hdrJSON, err := json.Marshal(jwtHeader{Alg: "EdDSA", Typ: "JWT"})
	if err != nil {
		return "", 0, err
	}
	payloadJSON, err := json.Marshal(claims)
	if err != nil {
		return "", 0, err
	}
	signingInput := base64.RawURLEncoding.EncodeToString(hdrJSON) + "." + base64.RawURLEncoding.EncodeToString(payloadJSON)
	sig := ed25519.Sign(i.priv, []byte(signingInput))
	token := signingInput + "." + base64.RawURLEncoding.EncodeToString(sig)
	return token, int(i.ttl.Seconds()), nil
}

// Verify parses and verifies a compact EdDSA JWT (or the non-production smoke token).
func (i *Issuer) Verify(token string) (*Claims, error) {
	token = strings.TrimSpace(token)
	if token == "" {
		return nil, ErrInvalidToken
	}
	if i.smokeToken != "" && subtle.ConstantTimeCompare([]byte(token), []byte(i.smokeToken)) == 1 {
		return &Claims{
			Subject:  smokeDeviceID,
			DeviceID: smokeDeviceID,
			Role:     "guest",
			Audience: jwtAudience,
			Issuer:   jwtIssuer,
		}, nil
	}

	parts := strings.Split(token, ".")
	if len(parts) != 3 {
		return nil, ErrInvalidToken
	}
	hdrBytes, err := base64.RawURLEncoding.DecodeString(parts[0])
	if err != nil {
		return nil, ErrInvalidToken
	}
	var hdr jwtHeader
	if err := json.Unmarshal(hdrBytes, &hdr); err != nil || hdr.Alg != "EdDSA" {
		return nil, ErrInvalidToken
	}
	sig, err := base64.RawURLEncoding.DecodeString(parts[2])
	if err != nil || len(sig) != ed25519.SignatureSize {
		return nil, ErrInvalidToken
	}
	signingInput := parts[0] + "." + parts[1]
	if !ed25519.Verify(i.pub, []byte(signingInput), sig) {
		return nil, ErrInvalidToken
	}

	payloadBytes, err := base64.RawURLEncoding.DecodeString(parts[1])
	if err != nil {
		return nil, ErrInvalidToken
	}
	var c Claims
	if err := json.Unmarshal(payloadBytes, &c); err != nil {
		return nil, ErrInvalidToken
	}
	if c.Audience != jwtAudience || c.Issuer != jwtIssuer || strings.TrimSpace(c.DeviceID) == "" {
		return nil, ErrInvalidToken
	}
	if c.Expires > 0 && i.now().UTC().Unix() >= c.Expires {
		return nil, ErrExpiredToken
	}
	return &c, nil
}

// NewOpaqueRefreshToken returns a cryptographically random opaque refresh token.
func NewOpaqueRefreshToken() (string, error) {
	var buf [32]byte
	if _, err := rand.Read(buf[:]); err != nil {
		return "", err
	}
	return "rt_" + base64.RawURLEncoding.EncodeToString(buf[:]), nil
}

func parseEd25519PrivateKey(content []byte) (ed25519.PrivateKey, error) {
	if block, _ := pem.Decode(content); block != nil {
		k, err := x509.ParsePKCS8PrivateKey(block.Bytes)
		if err != nil {
			return nil, fmt.Errorf("jwt: parse PKCS8 private key: %w", err)
		}
		edKey, ok := k.(ed25519.PrivateKey)
		if !ok {
			return nil, errors.New("jwt: private key is not Ed25519")
		}
		return edKey, nil
	}
	text := strings.TrimSpace(string(content))
	for _, enc := range []*base64.Encoding{base64.StdEncoding, base64.RawStdEncoding, base64.URLEncoding, base64.RawURLEncoding} {
		if raw, err := enc.DecodeString(text); err == nil {
			switch len(raw) {
			case ed25519.SeedSize:
				return ed25519.NewKeyFromSeed(raw), nil
			case ed25519.PrivateKeySize:
				return ed25519.PrivateKey(raw), nil
			}
		}
	}
	return nil, errors.New("jwt: unsupported Ed25519 private key encoding")
}

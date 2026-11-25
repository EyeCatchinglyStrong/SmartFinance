package admin

import (
	"crypto/aes"
	"crypto/cipher"
	"crypto/hmac"
	"crypto/rand"
	"crypto/sha1" //nolint:gosec // RFC 6238 TOTP uses HMAC-SHA1 by standard
	"crypto/sha256"
	"crypto/subtle"
	"encoding/base32"
	"encoding/base64"
	"encoding/binary"
	"encoding/json"
	"errors"
	"fmt"
	"net/url"
	"strconv"
	"strings"
	"time"

	"golang.org/x/crypto/argon2"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/uuidv7"
)

const (
	argonMemory uint32 = 64 * 1024
	argonTime   uint32 = 3
	argonThread uint8  = 1
	argonKeyLen uint32 = 32
	argonSalt   int    = 16
)

var (
	ErrInvalidTOTP      = errors.New("invalid or replayed totp code")
	ErrInvalidToken     = errors.New("invalid admin token")
	ErrTokenExpired     = errors.New("admin token expired")
	ErrInvalidSeedBytes = errors.New("invalid encrypted totp seed")
)

// Argon2idHasher implements admin.PasswordHasher using Argon2id (64 MiB, 3 iterations, 1 thread).
type Argon2idHasher struct{}

func NewArgon2idHasher() *Argon2idHasher { return &Argon2idHasher{} }

func (h *Argon2idHasher) Hash(password string) (string, error) {
	salt := make([]byte, argonSalt)
	if _, err := rand.Read(salt); err != nil {
		return "", fmt.Errorf("generate salt: %w", err)
	}
	sum := argon2.IDKey([]byte(password), salt, argonTime, argonMemory, argonThread, argonKeyLen)
	b64Salt := base64.RawStdEncoding.EncodeToString(salt)
	b64Hash := base64.RawStdEncoding.EncodeToString(sum)
	return fmt.Sprintf("$argon2id$v=%d$m=%d,t=%d,p=%d$%s$%s", argon2.Version, argonMemory, argonTime, argonThread, b64Salt, b64Hash), nil
}

func (h *Argon2idHasher) Verify(password, encoded string) bool {
	parts := strings.Split(encoded, "$")
	if len(parts) != 6 || parts[1] != "argon2id" {
		return false
	}
	var mem, iters uint32
	var threads uint8
	if _, err := fmt.Sscanf(parts[3], "m=%d,t=%d,p=%d", &mem, &iters, &threads); err != nil || threads == 0 || mem == 0 || iters == 0 {
		return false
	}
	salt, err := base64.RawStdEncoding.DecodeString(parts[4])
	if err != nil {
		return false
	}
	expected, err := base64.RawStdEncoding.DecodeString(parts[5])
	if err != nil || len(expected) == 0 {
		return false
	}
	actual := argon2.IDKey([]byte(password), salt, iters, mem, threads, uint32(len(expected)))
	return subtle.ConstantTimeCompare(actual, expected) == 1
}

// RFC6238TOTPVerifier verifies 6-digit 30-second TOTP codes with +-1 step skew and replay protection.
type RFC6238TOTPVerifier struct {
	PeriodSeconds int64
}

func NewRFC6238TOTPVerifier() *RFC6238TOTPVerifier {
	return &RFC6238TOTPVerifier{PeriodSeconds: 30}
}

func (v *RFC6238TOTPVerifier) period() int64 {
	if v == nil || v.PeriodSeconds <= 0 {
		return 30
	}
	return v.PeriodSeconds
}

// GenerateCode computes the 6-digit TOTP code for secret at the given step.
func (v *RFC6238TOTPVerifier) GenerateCode(secret []byte, step int64) string {
	var msg [8]byte
	binary.BigEndian.PutUint64(msg[:], uint64(step))
	mac := hmac.New(sha1.New, secret) //nolint:gosec // RFC 6238
	_, _ = mac.Write(msg[:])
	sum := mac.Sum(nil)
	offset := sum[len(sum)-1] & 0x0f
	code := (int(sum[offset]&0x7f) << 24) |
		(int(sum[offset+1]) << 16) |
		(int(sum[offset+2]) << 8) |
		int(sum[offset+3])
	return fmt.Sprintf("%06d", code%1_000_000)
}

// Verify checks +-1 time steps and rejects any step <= lastUsedStep (replay protection).
func (v *RFC6238TOTPVerifier) Verify(secret []byte, code string, lastUsedStep int64, now time.Time) (int64, error) {
	trimmed := strings.TrimSpace(code)
	if len(trimmed) != 6 || len(secret) == 0 {
		return 0, ErrInvalidTOTP
	}
	if _, err := strconv.Atoi(trimmed); err != nil {
		return 0, ErrInvalidTOTP
	}
	currentStep := now.UTC().Unix() / v.period()
	for _, delta := range []int64{-1, 0, 1} {
		step := currentStep + delta
		if step <= 0 || step <= lastUsedStep {
			continue
		}
		expected := v.GenerateCode(secret, step)
		if subtle.ConstantTimeCompare([]byte(trimmed), []byte(expected)) == 1 {
			return step, nil
		}
	}
	return 0, ErrInvalidTOTP
}

// GenerateProvisioningURI creates an otpauth://totp/... URI for enrolling an admin operator.
func GenerateProvisioningURI(issuer, email string, secret []byte) string {
	b32 := base32.StdEncoding.WithPadding(base32.NoPadding).EncodeToString(secret)
	label := url.PathEscape(issuer + ":" + email)
	return fmt.Sprintf("otpauth://totp/%s?secret=%s&issuer=%s&algorithm=SHA1&digits=6&period=30",
		label, b32, url.QueryEscape(issuer))
}

// EncryptTOTPSeed seals a TOTP secret using AES-256-GCM.
func EncryptTOTPSeed(key32 []byte, seed []byte) ([]byte, error) {
	if len(key32) != 32 {
		sum := sha256.Sum256(key32)
		key32 = sum[:]
	}
	block, err := aes.NewCipher(key32)
	if err != nil {
		return nil, err
	}
	gcm, err := cipher.NewGCM(block)
	if err != nil {
		return nil, err
	}
	nonce := make([]byte, gcm.NonceSize())
	if _, err := rand.Read(nonce); err != nil {
		return nil, err
	}
	return gcm.Seal(nonce, nonce, seed, []byte("admin_totp_seed")), nil
}

// DecryptTOTPSeed unseals a TOTP secret encrypted by EncryptTOTPSeed.
func DecryptTOTPSeed(key32 []byte, ciphertext []byte) ([]byte, error) {
	if len(key32) != 32 {
		sum := sha256.Sum256(key32)
		key32 = sum[:]
	}
	block, err := aes.NewCipher(key32)
	if err != nil {
		return nil, err
	}
	gcm, err := cipher.NewGCM(block)
	if err != nil {
		return nil, err
	}
	if len(ciphertext) < gcm.NonceSize() {
		return nil, ErrInvalidSeedBytes
	}
	nonce := ciphertext[:gcm.NonceSize()]
	plain, err := gcm.Open(nil, nonce, ciphertext[gcm.NonceSize():], []byte("admin_totp_seed"))
	if err != nil {
		return nil, ErrInvalidSeedBytes
	}
	return plain, nil
}

// AdminTokenClaims represents the verified claims of an admin JWT access token.
type AdminTokenClaims struct {
	Sub                string   `json:"sub"`
	Aud                string   `json:"aud"`
	Role               string   `json:"role"`
	Permissions        []string `json:"permissions"`
	MustChangePassword bool     `json:"must_change_password"`
	JTI                string   `json:"jti"`
	Iat                int64    `json:"iat"`
	Exp                int64    `json:"exp"`
}

// HS256TokenCodec signs and verifies compact HS256 JWTs for admin sessions.
type HS256TokenCodec struct {
	secret []byte
	now    func() time.Time
}

func NewHS256TokenCodec(secret []byte, now func() time.Time) *HS256TokenCodec {
	if now == nil {
		now = time.Now
	}
	return &HS256TokenCodec{secret: append([]byte(nil), secret...), now: now}
}

func (c *HS256TokenCodec) Issue(userID uuidv7.UUID, permissions []string, mustChange bool, ttl time.Duration) (string, AdminTokenClaims, error) {
	if len(c.secret) == 0 {
		return "", AdminTokenClaims{}, errors.New("token secret not configured")
	}
	now := c.now().UTC()
	claims := AdminTokenClaims{
		Sub:                userID.String(),
		Aud:                "admin",
		Role:               "admin",
		Permissions:        append([]string(nil), permissions...),
		MustChangePassword: mustChange,
		JTI:                uuidv7.New().String(),
		Iat:                now.Unix(),
		Exp:                now.Add(ttl).Unix(),
	}
	header := base64.RawURLEncoding.EncodeToString([]byte(`{"alg":"HS256","typ":"JWT"}`))
	payloadBytes, err := json.Marshal(claims)
	if err != nil {
		return "", AdminTokenClaims{}, err
	}
	payload := base64.RawURLEncoding.EncodeToString(payloadBytes)
	signingInput := header + "." + payload
	sig := c.sign(signingInput)
	return signingInput + "." + sig, claims, nil
}

func (c *HS256TokenCodec) Verify(token string) (*AdminTokenClaims, error) {
	parts := strings.Split(strings.TrimSpace(token), ".")
	if len(parts) != 3 {
		return nil, ErrInvalidToken
	}
	expectedSig := c.sign(parts[0] + "." + parts[1])
	if subtle.ConstantTimeCompare([]byte(parts[2]), []byte(expectedSig)) != 1 {
		return nil, ErrInvalidToken
	}
	payloadBytes, err := base64.RawURLEncoding.DecodeString(parts[1])
	if err != nil {
		return nil, ErrInvalidToken
	}
	var claims AdminTokenClaims
	if err := json.Unmarshal(payloadBytes, &claims); err != nil {
		return nil, ErrInvalidToken
	}
	if claims.Exp <= c.now().UTC().Unix() {
		return nil, ErrTokenExpired
	}
	return &claims, nil
}

func (c *HS256TokenCodec) sign(input string) string {
	mac := hmac.New(sha256.New, c.secret)
	_, _ = mac.Write([]byte(input))
	return base64.RawURLEncoding.EncodeToString(mac.Sum(nil))
}

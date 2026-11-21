package admin

import (
	"testing"
	"time"

	"github.com/stretchr/testify/require"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/uuidv7"
)

func TestArgon2idHasher(t *testing.T) {
	h := NewArgon2idHasher()
	hash, err := h.Hash("CorrectHorseBatteryStaple99!")
	require.NoError(t, err)
	require.Contains(t, hash, "$argon2id$v=19$m=65536,t=3,p=1$")
	require.True(t, h.Verify("CorrectHorseBatteryStaple99!", hash))
	require.False(t, h.Verify("wrong-password-1234", hash))
	require.False(t, h.Verify("CorrectHorseBatteryStaple99!", "invalid"))
}

func TestRFC6238TOTPVerifier_SkewAndReplay(t *testing.T) {
	v := NewRFC6238TOTPVerifier()
	secret := []byte("12345678901234567890")
	now := time.Unix(1_700_000_010, 0).UTC()
	curStep := now.Unix() / 30

	prevCode := v.GenerateCode(secret, curStep-1)
	step, err := v.Verify(secret, prevCode, 0, now)
	require.NoError(t, err)
	require.Equal(t, curStep-1, step)

	// Replaying the same step or older step must fail.
	_, err = v.Verify(secret, prevCode, step, now)
	require.ErrorIs(t, err, ErrInvalidTOTP)

	// Next step succeeds.
	curCode := v.GenerateCode(secret, curStep)
	step2, err := v.Verify(secret, curCode, step, now)
	require.NoError(t, err)
	require.Equal(t, curStep, step2)

	// +2 step is out of +-1 window.
	farCode := v.GenerateCode(secret, curStep+2)
	_, err = v.Verify(secret, farCode, 0, now)
	require.ErrorIs(t, err, ErrInvalidTOTP)
}

func TestEncryptDecryptTOTPSeed(t *testing.T) {
	key := []byte("0123456789abcdef0123456789abcdef")
	seed := []byte("super-secret-totp-seed")
	ct, err := EncryptTOTPSeed(key, seed)
	require.NoError(t, err)
	pt, err := DecryptTOTPSeed(key, ct)
	require.NoError(t, err)
	require.Equal(t, seed, pt)
}

func TestHS256TokenCodec(t *testing.T) {
	now := time.Unix(1_700_000_000, 0).UTC()
	codec := NewHS256TokenCodec([]byte("admin-signing-key-test"), func() time.Time { return now })
	uid := uuidv7.New()
	tok, claims, err := codec.Issue(uid, []string{"catalog_publisher"}, false, 15*time.Minute)
	require.NoError(t, err)
	require.Equal(t, "admin", claims.Aud)
	require.Equal(t, "admin", claims.Role)

	got, err := codec.Verify(tok)
	require.NoError(t, err)
	require.Equal(t, uid.String(), got.Sub)
	require.Equal(t, []string{"catalog_publisher"}, got.Permissions)

	now = now.Add(20 * time.Minute)
	_, err = codec.Verify(tok)
	require.ErrorIs(t, err, ErrTokenExpired)
	_, err = codec.Verify("not-a-jwt")
	require.ErrorIs(t, err, ErrInvalidToken)

	uri := GenerateProvisioningURI("SmartFinance", "op@sf.local", []byte("12345678901234567890"))
	require.Contains(t, uri, "otpauth://totp/")
	_, err = DecryptTOTPSeed([]byte("short"), []byte("bad"))
	require.ErrorIs(t, err, ErrInvalidSeedBytes)
}

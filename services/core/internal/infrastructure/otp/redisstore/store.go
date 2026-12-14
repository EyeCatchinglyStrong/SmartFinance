// Package redisstore implements a Redis-backed auth.OTPStore per 005 research R2.
//
// Keys use HMAC-SHA256(phone_pepper, phone_e164) under the prefix "otp:", and codes
// are stored strictly as HMAC-SHA256(otp_hmac_key, phone_hmac||code||channel) so
// neither raw phone numbers nor plaintext OTP codes ever reside in Redis (INV-2, SC-006).
package redisstore

import (
	"context"
	"crypto/hmac"
	"crypto/sha256"
	"encoding/hex"
	"errors"
	"fmt"
	"strconv"
	"strings"
	"time"

	"github.com/redis/go-redis/v9"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports"
	infraCrypto "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/crypto"
)

const keyPrefix = "otp:"

// HashClient is the minimal Redis command subset required by Store.
// *redis.Client implements this interface directly.
type HashClient interface {
	HGetAll(ctx context.Context, key string) *redis.MapStringStringCmd
	HSet(ctx context.Context, key string, values ...any) *redis.IntCmd
	HIncrBy(ctx context.Context, key, field string, incr int64) *redis.IntCmd
	Expire(ctx context.Context, key string, expiration time.Duration) *redis.BoolCmd
	Del(ctx context.Context, keys ...string) *redis.IntCmd
}

// Store persists hashed OTP challenges in Redis with TTL and attempt tracking.
type Store struct {
	rdb    HashClient
	hasher *infraCrypto.PhoneHasher
	otpKey []byte
}

// NewClient parses a Redis URL (e.g. redis://redis:6379/0) and returns a *redis.Client.
func NewClient(redisURL string) (*redis.Client, error) {
	opts, err := redis.ParseURL(strings.TrimSpace(redisURL))
	if err != nil {
		return nil, fmt.Errorf("redisstore: parse REDIS_URL: %w", err)
	}
	return redis.NewClient(opts), nil
}

// NewStore constructs a Redis-backed OTPStore. Both phonePepper and otpHMACKey
// must be at least 16 bytes.
func NewStore(rdb HashClient, phonePepper, otpHMACKey []byte) (*Store, error) {
	if rdb == nil {
		return nil, errors.New("redisstore: redis client is required")
	}
	hasher, err := infraCrypto.NewPhoneHasher(phonePepper)
	if err != nil {
		return nil, fmt.Errorf("redisstore: phone hasher: %w", err)
	}
	if len(otpHMACKey) < 16 {
		return nil, errors.New("redisstore: otp hmac key must be at least 16 bytes")
	}
	return &Store{
		rdb:    rdb,
		hasher: hasher,
		otpKey: append([]byte(nil), otpHMACKey...),
	}, nil
}

// Save stores a hashed OTP in Redis if no active resend cooldown exists for phone.
func (s *Store) Save(ctx context.Context, phone, channel, code string, ttl, resendAfter time.Duration, now time.Time) error {
	phoneHMAC, err := s.hasher.Hash(phone)
	if err != nil {
		return fmt.Errorf("redisstore: hash phone: %w", err)
	}
	key := keyPrefix + phoneHMAC

	existing, err := s.rdb.HGetAll(ctx, key).Result()
	if err != nil {
		return fmt.Errorf("redisstore: check existing otp: %w", err)
	}
	if len(existing) > 0 {
		expUnix, _ := strconv.ParseInt(existing["expires_at"], 10, 64)
		resendUnix, _ := strconv.ParseInt(existing["resend_after"], 10, 64)
		if now.Unix() < resendUnix && now.Unix() < expUnix {
			return ports.ErrOTPResendTooSoon
		}
	}

	digest := s.codeDigest(phoneHMAC, code, channel)
	fields := map[string]any{
		"h":            digest,
		"channel":      channel,
		"attempts":     0,
		"created":      now.Unix(),
		"resend_after": now.Add(resendAfter).Unix(),
		"expires_at":   now.Add(ttl).Unix(),
	}
	if err := s.rdb.HSet(ctx, key, fields).Err(); err != nil {
		return fmt.Errorf("redisstore: save otp: %w", err)
	}
	if err := s.rdb.Expire(ctx, key, ttl).Err(); err != nil {
		return fmt.Errorf("redisstore: expire otp: %w", err)
	}
	return nil
}

// Verify checks code against the stored HMAC digest using constant-time comparison.
// Deletes the key on success, expiry, or once maxAttempts failed attempts are reached.
func (s *Store) Verify(ctx context.Context, phone, code string, maxAttempts int, now time.Time) error {
	phoneHMAC, err := s.hasher.Hash(phone)
	if err != nil {
		return fmt.Errorf("redisstore: hash phone: %w", err)
	}
	key := keyPrefix + phoneHMAC

	entry, err := s.rdb.HGetAll(ctx, key).Result()
	if err != nil {
		return fmt.Errorf("redisstore: load otp: %w", err)
	}
	if len(entry) == 0 {
		return ports.ErrOTPExpiredOrBurned
	}

	expUnix, err := strconv.ParseInt(entry["expires_at"], 10, 64)
	if err != nil || now.Unix() > expUnix {
		_ = s.rdb.Del(ctx, key).Err()
		return ports.ErrOTPExpiredOrBurned
	}

	wantDigest := s.codeDigest(phoneHMAC, code, entry["channel"])
	if !hmac.Equal([]byte(entry["h"]), []byte(wantDigest)) {
		attempts, incrErr := s.rdb.HIncrBy(ctx, key, "attempts", 1).Result()
		if incrErr != nil {
			return fmt.Errorf("redisstore: increment attempts: %w", incrErr)
		}
		remaining := maxAttempts - int(attempts)
		if remaining <= 0 {
			_ = s.rdb.Del(ctx, key).Err()
			return ports.ErrOTPExpiredOrBurned
		}
		return &ports.InvalidOTPError{RemainingAttempts: remaining}
	}

	_ = s.rdb.Del(ctx, key).Err()
	return nil
}

// Delete removes the pending OTP key for phone (used to refund cooldown on delivery failure).
func (s *Store) Delete(ctx context.Context, phone string) error {
	phoneHMAC, err := s.hasher.Hash(phone)
	if err != nil {
		return fmt.Errorf("redisstore: hash phone: %w", err)
	}
	if err := s.rdb.Del(ctx, keyPrefix+phoneHMAC).Err(); err != nil {
		return fmt.Errorf("redisstore: delete otp: %w", err)
	}
	return nil
}

func (s *Store) codeDigest(phoneHMAC, code, channel string) string {
	mac := hmac.New(sha256.New, s.otpKey)
	mac.Write([]byte(phoneHMAC))
	mac.Write([]byte("|"))
	mac.Write([]byte(code))
	mac.Write([]byte("|"))
	mac.Write([]byte(channel))
	return hex.EncodeToString(mac.Sum(nil))
}

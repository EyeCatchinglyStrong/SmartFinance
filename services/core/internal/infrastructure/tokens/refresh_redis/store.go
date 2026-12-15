// Package refresh_redis implements a Redis-backed refresh-token family store
// with single-use rotation, a 10-second concurrent grace window, and family-wide
// revocation upon token reuse (005/T006, FR-032, FR-055).
package refresh_redis

import (
	"context"
	"crypto/sha256"
	"encoding/hex"
	"errors"
	"fmt"
	"strconv"
	"strings"
	"time"

	"github.com/redis/go-redis/v9"
)

const (
	tokenKeyPrefix  = "refresh:tok:"
	familyKeyPrefix = "refresh:family_revoked:"
	graceWindow     = 10 * time.Second
)

var (
	ErrInvalidToken = errors.New("refresh_redis: invalid or expired refresh token")
	ErrTokenRevoked = errors.New("refresh_redis: token family revoked")
	ErrTokenReuse   = errors.New("refresh_redis: refresh token reuse detected")
)

// RedisClient is the minimal Redis command subset required by Store.
// *redis.Client implements this interface directly.
type RedisClient interface {
	HGetAll(ctx context.Context, key string) *redis.MapStringStringCmd
	HSet(ctx context.Context, key string, values ...any) *redis.IntCmd
	Expire(ctx context.Context, key string, expiration time.Duration) *redis.BoolCmd
	Set(ctx context.Context, key string, value any, expiration time.Duration) *redis.StatusCmd
	Exists(ctx context.Context, keys ...string) *redis.IntCmd
}

// RotateResult describes the outcome of a single-use refresh token rotation.
type RotateResult struct {
	DeviceID  string
	UserID    string
	FamilyID  string
	NextToken string
	GraceHit  bool
}

// Store persists hashed refresh-token records in Redis.
type Store struct {
	rdb RedisClient
}

// NewStore constructs a Redis-backed refresh-token Store.
func NewStore(rdb RedisClient) (*Store, error) {
	if rdb == nil {
		return nil, errors.New("refresh_redis: redis client is required")
	}
	return &Store{rdb: rdb}, nil
}

func tokenHash(raw string) string {
	sum := sha256.Sum256([]byte(raw))
	return hex.EncodeToString(sum[:])
}

func tokenKey(raw string) string {
	return tokenKeyPrefix + tokenHash(raw)
}

func familyRevokedKey(familyID string) string {
	return familyKeyPrefix + familyID
}

// Issue stores a newly minted refresh token belonging to familyID.
func (s *Store) Issue(ctx context.Context, deviceID, userID, familyID, rawToken string, ttl time.Duration, now time.Time) error {
	if strings.TrimSpace(rawToken) == "" || strings.TrimSpace(familyID) == "" {
		return errors.New("refresh_redis: rawToken and familyID are required")
	}
	key := tokenKey(rawToken)
	expUnix := now.UTC().Add(ttl).Unix()
	if err := s.rdb.HSet(ctx, key,
		"device_id", deviceID,
		"user_id", userID,
		"family_id", familyID,
		"expires_at", strconv.FormatInt(expUnix, 10),
	).Err(); err != nil {
		return fmt.Errorf("refresh_redis: issue hset: %w", err)
	}
	if err := s.rdb.Expire(ctx, key, ttl).Err(); err != nil {
		return fmt.Errorf("refresh_redis: issue expire: %w", err)
	}
	return nil
}

// Rotate exchanges rawToken for nextToken. Retrying the same rawToken within
// 10 seconds returns the same replacement token; reusing it after 10 seconds
// revokes the entire token family.
func (s *Store) Rotate(ctx context.Context, rawToken, nextToken string, ttl time.Duration, now time.Time) (*RotateResult, error) {
	key := tokenKey(rawToken)
	fields, err := s.rdb.HGetAll(ctx, key).Result()
	if err != nil {
		return nil, fmt.Errorf("refresh_redis: hgetall: %w", err)
	}
	if len(fields) == 0 {
		return nil, ErrInvalidToken
	}

	familyID := fields["family_id"]
	deviceID := fields["device_id"]
	userID := fields["user_id"]

	revoked, err := s.rdb.Exists(ctx, familyRevokedKey(familyID)).Result()
	if err != nil {
		return nil, fmt.Errorf("refresh_redis: check family revoked: %w", err)
	}
	if revoked > 0 {
		return nil, ErrTokenRevoked
	}

	expUnix, _ := strconv.ParseInt(fields["expires_at"], 10, 64)
	if now.UTC().Unix() > expUnix {
		return nil, ErrInvalidToken
	}

	if rotStr := fields["rotated_at"]; rotStr != "" {
		rotNano, _ := strconv.ParseInt(rotStr, 10, 64)
		rotatedAt := time.Unix(0, rotNano).UTC()
		if now.UTC().Sub(rotatedAt) <= graceWindow && fields["grace_next_token"] != "" {
			return &RotateResult{
				DeviceID:  deviceID,
				UserID:    userID,
				FamilyID:  familyID,
				NextToken: fields["grace_next_token"],
				GraceHit:  true,
			}, nil
		}
		if revErr := s.RevokeFamily(ctx, familyID, ttl); revErr != nil {
			return nil, revErr
		}
		return nil, ErrTokenReuse
	}

	if err := s.rdb.HSet(ctx, key,
		"rotated_at", strconv.FormatInt(now.UTC().UnixNano(), 10),
		"grace_next_token", nextToken,
	).Err(); err != nil {
		return nil, fmt.Errorf("refresh_redis: mark rotated: %w", err)
	}

	if err := s.Issue(ctx, deviceID, userID, familyID, nextToken, ttl, now); err != nil {
		return nil, err
	}

	return &RotateResult{
		DeviceID:  deviceID,
		UserID:    userID,
		FamilyID:  familyID,
		NextToken: nextToken,
	}, nil
}

// RevokeFamily marks an entire refresh-token family as revoked for ttl.
func (s *Store) RevokeFamily(ctx context.Context, familyID string, ttl time.Duration) error {
	if strings.TrimSpace(familyID) == "" {
		return nil
	}
	if err := s.rdb.Set(ctx, familyRevokedKey(familyID), "1", ttl).Err(); err != nil {
		return fmt.Errorf("refresh_redis: revoke family: %w", err)
	}
	return nil
}

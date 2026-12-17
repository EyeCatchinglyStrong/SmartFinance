package ratelimit

import (
	"context"
	"fmt"
	"time"

	"github.com/redis/go-redis/v9"
)

const skeletonQuotaTTL = 26 * time.Hour

// SkeletonQuotaClient is the minimal Redis command subset required by RedisSkeletonQuotaStore.
// *redis.Client implements this interface directly.
type SkeletonQuotaClient interface {
	IncrBy(ctx context.Context, key string, value int64) *redis.IntCmd
	DecrBy(ctx context.Context, key string, value int64) *redis.IntCmd
	Expire(ctx context.Context, key string, expiration time.Duration) *redis.BoolCmd
	Exists(ctx context.Context, keys ...string) *redis.IntCmd
	Set(ctx context.Context, key string, value any, expiration time.Duration) *redis.StatusCmd
}

var reserveSkeletonQuotaScript = redis.NewScript(`
local key = KEYS[1]
local count = tonumber(ARGV[1])
local limit = tonumber(ARGV[2])
local ttlSec = tonumber(ARGV[3])

local total = redis.call("INCRBY", key, count)
if redis.call("TTL", key) < 0 then
	redis.call("EXPIRE", key, ttlSec)
end
if total > limit then
	redis.call("DECRBY", key, count)
	return 0
end
return 1
`)

var releaseSkeletonQuotaScript = redis.NewScript(`
local key = KEYS[1]
local count = tonumber(ARGV[1])

if redis.call("EXISTS", key) == 0 then
	return 0
end
local nextVal = redis.call("DECRBY", key, count)
if nextVal < 0 then
	redis.call("SET", key, 0, "KEEPTTL")
end
return 1
`)

// RedisSkeletonQuotaStore enforces the per-device daily skeleton submission quota in Redis.
type RedisSkeletonQuotaStore struct {
	rdb SkeletonQuotaClient
}

// NewRedisSkeletonQuotaStore constructs a Redis-backed SkeletonQuotaStore.
func NewRedisSkeletonQuotaStore(rdb SkeletonQuotaClient) *RedisSkeletonQuotaStore {
	return &RedisSkeletonQuotaStore{rdb: rdb}
}

func skeletonQuotaKey(deviceID, day string) string {
	return "catalog:skeleton_quota:" + deviceID + ":" + day
}

// Reserve atomically increments the device's daily counter, ensures a 26h TTL,
// and rolls back if it exceeds limit.
func (s *RedisSkeletonQuotaStore) Reserve(ctx context.Context, deviceID, day string, count, limit int) (bool, error) {
	key := skeletonQuotaKey(deviceID, day)
	if scripter, ok := s.rdb.(redis.Scripter); ok {
		res, err := reserveSkeletonQuotaScript.Run(ctx, scripter, []string{key},
			count, limit, int64(skeletonQuotaTTL.Seconds()),
		).Int64()
		if err != nil {
			return false, fmt.Errorf("skeleton quota reserve script: %w", err)
		}
		return res == 1, nil
	}

	total, err := s.rdb.IncrBy(ctx, key, int64(count)).Result()
	if err != nil {
		return false, fmt.Errorf("skeleton quota incr: %w", err)
	}
	if err := s.rdb.Expire(ctx, key, skeletonQuotaTTL).Err(); err != nil {
		_ = s.rdb.DecrBy(ctx, key, int64(count)).Err()
		return false, fmt.Errorf("skeleton quota expire: %w", err)
	}
	if total > int64(limit) {
		_ = s.rdb.DecrBy(ctx, key, int64(count)).Err()
		return false, nil
	}
	return true, nil
}

// Release refunds count from the device's daily counter when downstream forwarding fails.
// Does nothing if the quota key has already expired (never creates a negative key without TTL).
func (s *RedisSkeletonQuotaStore) Release(ctx context.Context, deviceID, day string, count int) error {
	if count <= 0 {
		return nil
	}
	key := skeletonQuotaKey(deviceID, day)
	if scripter, ok := s.rdb.(redis.Scripter); ok {
		if err := releaseSkeletonQuotaScript.Run(ctx, scripter, []string{key}, count).Err(); err != nil {
			return fmt.Errorf("skeleton quota release script: %w", err)
		}
		return nil
	}

	exists, err := s.rdb.Exists(ctx, key).Result()
	if err != nil {
		return fmt.Errorf("skeleton quota exists: %w", err)
	}
	if exists == 0 {
		return nil
	}
	nextVal, err := s.rdb.DecrBy(ctx, key, int64(count)).Result()
	if err != nil {
		return fmt.Errorf("skeleton quota decr: %w", err)
	}
	if nextVal < 0 {
		if err := s.rdb.Set(ctx, key, "0", skeletonQuotaTTL).Err(); err != nil {
			return fmt.Errorf("skeleton quota clamp: %w", err)
		}
	}
	return nil
}

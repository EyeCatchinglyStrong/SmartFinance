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
}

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

// Reserve atomically increments the device's daily counter and rolls back if it exceeds limit.
func (s *RedisSkeletonQuotaStore) Reserve(ctx context.Context, deviceID, day string, count, limit int) (bool, error) {
	key := skeletonQuotaKey(deviceID, day)
	total, err := s.rdb.IncrBy(ctx, key, int64(count)).Result()
	if err != nil {
		return false, fmt.Errorf("skeleton quota incr: %w", err)
	}
	if total == int64(count) {
		_ = s.rdb.Expire(ctx, key, skeletonQuotaTTL).Err()
	}
	if total > int64(limit) {
		_ = s.rdb.DecrBy(ctx, key, int64(count)).Err()
		return false, nil
	}
	return true, nil
}

// Release refunds count from the device's daily counter when downstream forwarding fails.
func (s *RedisSkeletonQuotaStore) Release(ctx context.Context, deviceID, day string, count int) error {
	if count <= 0 {
		return nil
	}
	key := skeletonQuotaKey(deviceID, day)
	if err := s.rdb.DecrBy(ctx, key, int64(count)).Err(); err != nil {
		return fmt.Errorf("skeleton quota decr: %w", err)
	}
	return nil
}

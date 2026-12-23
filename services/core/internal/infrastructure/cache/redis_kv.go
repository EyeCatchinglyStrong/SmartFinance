package cache

import (
	"context"
	"errors"
	"fmt"
	"time"

	goredis "github.com/redis/go-redis/v9"
)

// RedisKVStore is a KVStore backed by Redis, for state that core-api and
// core-worker must share.
type RedisKVStore struct {
	rdb goredis.Cmdable
}

// NewRedisKVStore creates a RedisKVStore.
func NewRedisKVStore(rdb goredis.Cmdable) *RedisKVStore { return &RedisKVStore{rdb: rdb} }

var _ KVStore = (*RedisKVStore)(nil)

// Get reports false when the key is missing or expired.
func (s *RedisKVStore) Get(ctx context.Context, key string) ([]byte, bool, error) {
	b, err := s.rdb.Get(ctx, key).Bytes()
	if errors.Is(err, goredis.Nil) {
		return nil, false, nil
	}
	if err != nil {
		return nil, false, fmt.Errorf("redis get: %w", err)
	}
	return b, true, nil
}

// Set stores value; a ttl of 0 keeps it until it is overwritten.
func (s *RedisKVStore) Set(ctx context.Context, key string, value []byte, ttl time.Duration) error {
	if err := s.rdb.Set(ctx, key, value, ttl).Err(); err != nil {
		return fmt.Errorf("redis set: %w", err)
	}
	return nil
}

// Del removes keys. Missing keys are not an error.
func (s *RedisKVStore) Del(ctx context.Context, keys ...string) error {
	if len(keys) == 0 {
		return nil
	}
	if err := s.rdb.Del(ctx, keys...).Err(); err != nil {
		return fmt.Errorf("redis del: %w", err)
	}
	return nil
}

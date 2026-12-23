package classify

import (
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"time"

	goredis "github.com/redis/go-redis/v9"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/uuidv7"
)

// idemValue is what idem:{subject}:{key} holds: a lock while Lock is set, a
// finished response otherwise.
type idemValue struct {
	Lock string `json:"lock,omitempty"`
	Hash string `json:"hash,omitempty"`
	Body []byte `json:"body,omitempty"`
}

// releaseScript deletes the key only while it still holds this caller's lock,
// so a slow request cannot drop a newer one.
const releaseScript = `
if redis.call("GET", KEYS[1]) == ARGV[1] then
  return redis.call("DEL", KEYS[1])
end
return 0`

// RedisIdempotencyStore is the ports.IdempotencyStore shared by every core-api
// replica (TD-004).
type RedisIdempotencyStore struct {
	rdb goredis.Cmdable
}

// NewRedisIdempotencyStore creates a RedisIdempotencyStore.
func NewRedisIdempotencyStore(rdb goredis.Cmdable) *RedisIdempotencyStore {
	return &RedisIdempotencyStore{rdb: rdb}
}

var _ ports.IdempotencyStore = (*RedisIdempotencyStore)(nil)

func idemRedisKey(subject, key string) string { return "idem:" + subject + ":" + key }

func lockValue(token string) (string, error) {
	b, err := json.Marshal(idemValue{Lock: token})
	return string(b), err
}

// Acquire claims the key with SET NX, or reports what already holds it.
func (s *RedisIdempotencyStore) Acquire(ctx context.Context, subject, key string, lockTTL time.Duration) (*ports.IdempotencyRecord, string, error) {
	token := uuidv7.New().String()
	lock, err := lockValue(token)
	if err != nil {
		return nil, "", fmt.Errorf("encode lock: %w", err)
	}
	k := idemRedisKey(subject, key)
	ok, err := s.rdb.SetNX(ctx, k, lock, lockTTL).Result()
	if err != nil {
		return nil, "", fmt.Errorf("redis lock: %w", err)
	}
	if ok {
		return nil, token, nil
	}
	b, err := s.rdb.Get(ctx, k).Bytes()
	if errors.Is(err, goredis.Nil) {
		return nil, "", nil // the holder just let go; the client retries
	}
	if err != nil {
		return nil, "", fmt.Errorf("redis get: %w", err)
	}
	var v idemValue
	if err := json.Unmarshal(b, &v); err != nil {
		return nil, "", fmt.Errorf("decode idempotency record: %w", err)
	}
	if v.Lock != "" {
		return nil, "", nil
	}
	return &ports.IdempotencyRecord{RequestHash: v.Hash, Body: v.Body}, "", nil
}

// Complete replaces the lock with the response.
func (s *RedisIdempotencyStore) Complete(ctx context.Context, subject, key string, rec ports.IdempotencyRecord, ttl time.Duration) error {
	b, err := json.Marshal(idemValue{Hash: rec.RequestHash, Body: rec.Body})
	if err != nil {
		return fmt.Errorf("encode idempotency record: %w", err)
	}
	if err := s.rdb.Set(ctx, idemRedisKey(subject, key), b, ttl).Err(); err != nil {
		return fmt.Errorf("redis set: %w", err)
	}
	return nil
}

// Release drops the lock if token still owns it.
func (s *RedisIdempotencyStore) Release(ctx context.Context, subject, key, token string) error {
	lock, err := lockValue(token)
	if err != nil {
		return fmt.Errorf("encode lock: %w", err)
	}
	if err := s.rdb.Eval(ctx, releaseScript, []string{idemRedisKey(subject, key)}, lock).Err(); err != nil {
		return fmt.Errorf("redis release: %w", err)
	}
	return nil
}

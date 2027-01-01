package classify

import (
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"time"

	goredis "github.com/redis/go-redis/v9"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports"
)

// RedisKV is the subset of go-redis the classify stores need.
type RedisKV interface {
	Get(ctx context.Context, key string) *goredis.StringCmd
	Set(ctx context.Context, key string, value any, expiration time.Duration) *goredis.StatusCmd
	Del(ctx context.Context, keys ...string) *goredis.IntCmd
}

// RedisJobStore keeps async classify jobs in Redis under classify:job:{id}, so
// core-api (which creates and serves them) and core-worker (which completes
// them) see the same record.
type RedisJobStore struct {
	rdb RedisKV
}

// NewRedisJobStore creates a RedisJobStore.
func NewRedisJobStore(rdb RedisKV) *RedisJobStore { return &RedisJobStore{rdb: rdb} }

var _ ports.ClassifyJobStore = (*RedisJobStore)(nil)

func jobKey(id string) string { return "classify:job:" + id }

// Put creates or replaces the record and restarts its ttl.
func (s *RedisJobStore) Put(ctx context.Context, rec ports.ClassifyJobRecord, ttl time.Duration) error {
	b, err := json.Marshal(rec)
	if err != nil {
		return fmt.Errorf("encode job record: %w", err)
	}
	if err := s.rdb.Set(ctx, jobKey(rec.ID), b, ttl).Err(); err != nil {
		return fmt.Errorf("redis set job: %w", err)
	}
	return nil
}

// Get returns the record, or nil when it does not exist or has expired.
func (s *RedisJobStore) Get(ctx context.Context, id string) (*ports.ClassifyJobRecord, error) {
	b, err := s.rdb.Get(ctx, jobKey(id)).Bytes()
	if errors.Is(err, goredis.Nil) {
		return nil, nil
	}
	if err != nil {
		return nil, fmt.Errorf("redis get job: %w", err)
	}
	var rec ports.ClassifyJobRecord
	if err := json.Unmarshal(b, &rec); err != nil {
		return nil, fmt.Errorf("decode job record: %w", err)
	}
	return &rec, nil
}

// Delete removes the record. Deleting a missing record is not an error.
func (s *RedisJobStore) Delete(ctx context.Context, id string) error {
	if err := s.rdb.Del(ctx, jobKey(id)).Err(); err != nil {
		return fmt.Errorf("redis delete job: %w", err)
	}
	return nil
}

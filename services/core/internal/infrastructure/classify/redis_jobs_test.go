package classify_test

import (
	"context"
	"reflect"
	"testing"
	"time"

	goredis "github.com/redis/go-redis/v9"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/classify"
)

type fakeRedisKV struct {
	data map[string][]byte
	ttl  map[string]time.Duration
}

func newFakeRedisKV() *fakeRedisKV {
	return &fakeRedisKV{data: map[string][]byte{}, ttl: map[string]time.Duration{}}
}

func (f *fakeRedisKV) Get(ctx context.Context, key string) *goredis.StringCmd {
	cmd := goredis.NewStringCmd(ctx)
	if v, ok := f.data[key]; ok {
		cmd.SetVal(string(v))
	} else {
		cmd.SetErr(goredis.Nil)
	}
	return cmd
}

func (f *fakeRedisKV) Set(ctx context.Context, key string, value any, ttl time.Duration) *goredis.StatusCmd {
	f.data[key] = value.([]byte)
	f.ttl[key] = ttl
	return goredis.NewStatusCmd(ctx)
}

func (f *fakeRedisKV) Del(ctx context.Context, keys ...string) *goredis.IntCmd {
	for _, k := range keys {
		delete(f.data, k)
	}
	return goredis.NewIntCmd(ctx)
}

func TestRedisJobStore_RoundTripAndDelete(t *testing.T) {
	ctx := context.Background()
	kv := newFakeRedisKV()
	store := classify.NewRedisJobStore(kv)

	if got, err := store.Get(ctx, "missing"); err != nil || got != nil {
		t.Fatalf("Get(missing) = %v, %v; want nil, nil", got, err)
	}

	category := "food.cafe"
	rec := ports.ClassifyJobRecord{
		ID: "j1", DeviceID: "d1", Status: "done",
		Predictions: []ports.ClassifyPrediction{{ItemID: "a", CategoryID: &category, ConfidencePermille: 870, Level: "cache"}},
	}
	if err := store.Put(ctx, rec, 72*time.Hour); err != nil {
		t.Fatalf("Put: %v", err)
	}
	if kv.ttl["classify:job:j1"] != 72*time.Hour {
		t.Errorf("ttl = %v, want 72h", kv.ttl["classify:job:j1"])
	}
	got, err := store.Get(ctx, "j1")
	if err != nil || got == nil || !reflect.DeepEqual(*got, rec) {
		t.Fatalf("Get = %+v, %v; want %+v", got, err, rec)
	}
	if err := store.Delete(ctx, "j1"); err != nil {
		t.Fatalf("Delete: %v", err)
	}
	if got, _ := store.Get(ctx, "j1"); got != nil {
		t.Errorf("record survived Delete: %+v", got)
	}
}

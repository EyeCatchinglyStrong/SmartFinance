//go:build integration

package crypto_test

import (
	"context"
	"os"
	"testing"
	"time"

	goredis "github.com/redis/go-redis/v9"
	"github.com/testcontainers/testcontainers-go"
	"github.com/testcontainers/testcontainers-go/wait"

	infraCrypto "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/crypto"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/uuidv7"
)

func redisForTest(t *testing.T) *goredis.Client {
	t.Helper()
	ctx := context.Background()
	url := os.Getenv("REDIS_URL")
	if url == "" {
		testcontainers.SkipIfProviderIsNotHealthy(t)
		ctr, err := testcontainers.GenericContainer(ctx, testcontainers.GenericContainerRequest{
			ContainerRequest: testcontainers.ContainerRequest{
				Image:        "redis:7-alpine",
				ExposedPorts: []string{"6379/tcp"},
				WaitingFor:   wait.ForListeningPort("6379/tcp"),
			},
			Started: true,
		})
		testcontainers.CleanupContainer(t, ctr)
		if err != nil {
			t.Fatalf("start redis: %v", err)
		}
		if url, err = ctr.PortEndpoint(ctx, "6379/tcp", "redis"); err != nil {
			t.Fatalf("redis endpoint: %v", err)
		}
	}
	opts, err := goredis.ParseURL(url)
	if err != nil {
		t.Fatalf("redis url: %v", err)
	}
	rdb := goredis.NewClient(opts)
	t.Cleanup(func() { _ = rdb.Close() })
	return rdb
}

// Two limiters stand for two core-api replicas sharing one budget (TD-002).
func TestRedisDeviceRateLimiter_SharedAcrossReplicas(t *testing.T) {
	rdb := redisForTest(t)
	a, b := infraCrypto.NewRedisDeviceRateLimiter(rdb), infraCrypto.NewRedisDeviceRateLimiter(rdb)
	device := uuidv7.New().String()

	for i := range 30 {
		limiter := a
		if i%2 == 1 {
			limiter = b
		}
		if ok, _ := limiter.AllowBalances(device); !ok {
			t.Fatalf("request %d refused", i+1)
		}
	}
	ok, retry := b.AllowBalances(device)
	if ok || retry <= 0 || retry > 2*time.Minute {
		t.Errorf("31st request = %v, retry %v", ok, retry)
	}
	if ok, _ := a.AllowPrices(device); !ok {
		t.Error("prices have their own bucket")
	}
}

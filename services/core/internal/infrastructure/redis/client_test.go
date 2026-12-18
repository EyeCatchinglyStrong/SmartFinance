package redis_test

import (
	"testing"

	infraRedis "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/redis"
)

func TestNewClient(t *testing.T) {
	t.Run("parses a valid redis URL", func(t *testing.T) {
		client, err := infraRedis.NewClient("redis://redis:6379/0")
		if err != nil {
			t.Fatalf("NewClient: %v", err)
		}
		if client == nil {
			t.Fatal("expected non-nil client")
		}
		if err := client.Close(); err != nil {
			t.Fatalf("Close: %v", err)
		}
	})

	t.Run("rejects an empty URL", func(t *testing.T) {
		if _, err := infraRedis.NewClient("  "); err == nil {
			t.Fatal("expected error for empty redis URL")
		}
	})

	t.Run("rejects an invalid URL", func(t *testing.T) {
		if _, err := infraRedis.NewClient("://bad-redis-url"); err == nil {
			t.Fatal("expected error for invalid redis URL")
		}
	})
}

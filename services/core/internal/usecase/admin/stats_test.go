package admin

import (
	"context"
	"testing"
	"time"
)

func TestStatsService_NilDBReturnsZeroAggregates(t *testing.T) {
	svc := NewStatsService(nil)
	fixed := time.Date(2026, 12, 4, 15, 0, 0, 0, time.UTC)
	svc.now = func() time.Time { return fixed }

	stats, err := svc.GetStats(context.Background())
	if err != nil {
		t.Fatalf("GetStats: %v", err)
	}
	if !stats.GeneratedAt.Equal(fixed) {
		t.Fatalf("expected GeneratedAt=%v, got %v", fixed, stats.GeneratedAt)
	}
	if stats.UsersTotal != 0 || stats.DevicesGuest != 0 || stats.DevicesLinked != 0 {
		t.Fatalf("expected zero counts with nil DB, got %+v", stats)
	}
}

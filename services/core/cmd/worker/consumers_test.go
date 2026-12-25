package main

import (
	"log/slog"
	"slices"
	"testing"

	"gorm.io/gorm"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/rabbitmq"
	infraRedis "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/redis"
)

func TestWorkerConsumers(t *testing.T) {
	log := slog.New(slog.DiscardHandler)
	names := func(q []queueHandler) []string {
		out := []string{}
		for _, h := range q {
			out = append(out, h.queue)
		}
		return out
	}

	if got := workerConsumers(nil, nil, log); len(got) != 0 {
		t.Errorf("without a database: %v", names(got))
	}
	if got := names(workerConsumers(&gorm.DB{}, nil, log)); !slices.Equal(got, []string{"core.template.proposed"}) {
		t.Errorf("without redis: %v", got)
	}

	client, err := infraRedis.NewClient("redis://127.0.0.1:6379/0")
	if err != nil {
		t.Skipf("no redis client: %v", err)
	}
	got := names(workerConsumers(&gorm.DB{}, client, log))

	// Every core.* queue in the topology must have a consumer.
	for _, q := range rabbitmq.Queues() {
		if len(q.Name) > 5 && q.Name[:5] == "core." && !slices.Contains(got, q.Name) {
			t.Errorf("queue %q has no consumer", q.Name)
		}
	}
}

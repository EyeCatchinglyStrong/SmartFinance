//go:build integration

package integration

import (
	"context"
	"errors"
	"os"
	"strings"
	"testing"
	"time"

	amqp "github.com/rabbitmq/amqp091-go"
	"github.com/testcontainers/testcontainers-go"
	tcrabbit "github.com/testcontainers/testcontainers-go/modules/rabbitmq"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/rabbitmq"
)

// TestDLQDepthAgainstBroker checks the dead-letter queue depth reporting (007
// FR-026) against a real broker in a container (or RABBITMQ_URL): a queue that
// does not exist yet is empty, waiting messages are counted, and the inspector
// reconnects after the broker connection is closed.
func TestDLQDepthAgainstBroker(t *testing.T) {
	ctx := context.Background()
	url := strings.TrimSpace(os.Getenv("RABBITMQ_URL"))
	if url == "" {
		testcontainers.SkipIfProviderIsNotHealthy(t)
		ctr, err := tcrabbit.Run(ctx, rabbitMQImageFromVersionsEnv())
		testcontainers.CleanupContainer(t, ctr)
		if err != nil {
			t.Fatalf("start rabbitmq: %v", err)
		}
		url, err = ctr.AmqpURL(ctx)
		if err != nil {
			t.Fatalf("amqp url: %v", err)
		}
	}

	insp := rabbitmq.NewAMQPInspector(rabbitmq.URLDialer(url))
	t.Cleanup(func() { _ = insp.Close() })
	dlq := rabbitmq.DLQName("core.classify.results")

	// Nobody has declared the topology yet.
	if _, err := insp.MessageCount(ctx, dlq); !errors.Is(err, rabbitmq.ErrNoSuchQueue) {
		t.Fatalf("before the topology exists: err = %v, want ErrNoSuchQueue", err)
	}

	// Declare it, then put three messages in the dead-letter queue. The default
	// exchange routes by queue name.
	conn, err := amqp.Dial(url)
	if err != nil {
		t.Fatalf("dial: %v", err)
	}
	defer func() { _ = conn.Close() }()
	ch, err := conn.Channel()
	if err != nil {
		t.Fatalf("channel: %v", err)
	}
	if err := rabbitmq.DeclareTopology(ch, rabbitmq.DefaultTopology()); err != nil {
		t.Fatalf("declare topology: %v", err)
	}
	for i := 0; i < 3; i++ {
		if err := ch.PublishWithContext(ctx, "", dlq, false, false, amqp.Publishing{Body: []byte(`{"synthetic":true}`)}); err != nil {
			t.Fatalf("publish: %v", err)
		}
	}

	waitFor(t, 5*time.Second, func() bool {
		n, err := insp.MessageCount(ctx, dlq)
		return err == nil && n == 3
	}, "dead-letter queue depth 3")

	// The reporter sends every queue, with zero for the empty ones.
	got := map[string]int{}
	rabbitmq.NewDLQDepthReporter(insp, rabbitmq.DLQQueues(), func(q string, n int) { got[q] = n }, time.Minute, nil).Poll(ctx)
	if got[dlq] != 3 || len(got) != len(rabbitmq.DLQQueues()) || got[rabbitmq.DLQName("ai.feedback")] != 0 {
		t.Errorf("reported = %v", got)
	}

	// Closing the inspector's connection must not break later polls.
	_ = insp.Close()
	if n, err := insp.MessageCount(ctx, dlq); err != nil || n != 3 {
		t.Errorf("after reconnect: n = %d, err = %v, want 3", n, err)
	}
}

func waitFor(t *testing.T, d time.Duration, cond func() bool, what string) {
	t.Helper()
	deadline := time.Now().Add(d)
	for time.Now().Before(deadline) {
		if cond() {
			return
		}
		time.Sleep(50 * time.Millisecond)
	}
	t.Fatalf("timed out waiting for %s", what)
}

//go:build integration

package integration

import (
	"bufio"
	"context"
	"errors"
	"os"
	"path/filepath"
	"strings"
	"sync"
	"sync/atomic"
	"testing"
	"time"

	amqp "github.com/rabbitmq/amqp091-go"
	"github.com/testcontainers/testcontainers-go"
	tcrabbit "github.com/testcontainers/testcontainers-go/modules/rabbitmq"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/outbox"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/rabbitmq"
)

func rabbitMQImageFromVersionsEnv() string {
	const fallback = "rabbitmq:3.13-management-alpine"
	f, err := os.Open(filepath.Join("..", "..", "..", "..", "deploy", "compose", "versions.env"))
	if err != nil {
		return fallback
	}
	defer func() { _ = f.Close() }()
	sc := bufio.NewScanner(f)
	for sc.Scan() {
		line := strings.TrimSpace(sc.Text())
		if val, ok := strings.CutPrefix(line, "RABBITMQ_IMAGE="); ok && val != "" {
			return strings.TrimSpace(val)
		}
	}
	return fallback
}

// TestRabbitMQPublisherAndConsumer runs the publisher, consumer, retry queues
// and dead-letter queue against a real broker in a container (or RABBITMQ_URL).
// It is skipped when RABBITMQ_URL is unset and Docker is not available.
func TestRabbitMQPublisherAndConsumer(t *testing.T) {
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

	// Short retry delays so the retry and dead-letter paths finish in seconds.
	// The queue names include the delay, so this must be set before anything
	// declares the topology.
	saved := rabbitmq.RetryDelays
	rabbitmq.RetryDelays = []time.Duration{200 * time.Millisecond, 300 * time.Millisecond, 400 * time.Millisecond}
	t.Cleanup(func() { rabbitmq.RetryDelays = saved })

	newMsg := func(id, key string) outbox.Message {
		return outbox.Message{
			Exchange:    rabbitmq.Exchange,
			RoutingKey:  key,
			MessageID:   id,
			ContentType: "application/cloudevents+json",
			Headers:     map[string]string{"traceparent": "00-0af7651916cd43dd8448eb211c80319c-b7ad6b7169203331-01"},
			Body:        []byte(`{"id":"` + id + `"}`),
		}
	}

	runConsumer := func(t *testing.T, queue string, h rabbitmq.Handler) {
		t.Helper()
		cctx, cancel := context.WithCancel(ctx)
		c := rabbitmq.NewConsumer(url, queue, h, nil)
		done := make(chan struct{})
		go func() { defer close(done); _ = c.Run(cctx) }()
		t.Cleanup(func() {
			cancel()
			select {
			case <-done:
			case <-time.After(10 * time.Second):
				t.Error("consumer did not stop")
			}
		})
	}

	pub := rabbitmq.NewPublisher(url)
	t.Cleanup(func() { _ = pub.Close() })

	t.Run("message reaches the bound queue with its headers", func(t *testing.T) {
		got := make(chan rabbitmq.Delivery, 1)
		runConsumer(t, "ai.classify.jobs", func(_ context.Context, d rabbitmq.Delivery) error {
			got <- d
			return nil
		})
		// The consumer declares the topology on start; publishing first would
		// also work, because the publisher declares it too.
		if err := pub.Publish(ctx, newMsg("m-deliver", "classify.job.requested")); err != nil {
			t.Fatalf("Publish: %v", err)
		}
		select {
		case d := <-got:
			if d.MessageID != "m-deliver" || string(d.Body) != `{"id":"m-deliver"}` {
				t.Errorf("delivery = %+v", d)
			}
			if d.Headers["traceparent"] != "00-0af7651916cd43dd8448eb211c80319c-b7ad6b7169203331-01" {
				t.Errorf("traceparent header = %v", d.Headers["traceparent"])
			}
			if d.Attempt != 0 {
				t.Errorf("first delivery attempt = %d, want 0", d.Attempt)
			}
		case <-time.After(10 * time.Second):
			t.Fatal("message was not delivered")
		}
	})

	t.Run("failed message is retried with a growing attempt count", func(t *testing.T) {
		var mu sync.Mutex
		var attempts []int
		done := make(chan struct{})
		runConsumer(t, "core.dictionary.updated", func(_ context.Context, d rabbitmq.Delivery) error {
			mu.Lock()
			defer mu.Unlock()
			attempts = append(attempts, d.Attempt)
			if len(attempts) < 3 {
				return errors.New("transient")
			}
			close(done)
			return nil
		})
		if err := pub.Publish(ctx, newMsg("m-retry", "dictionary.updated")); err != nil {
			t.Fatalf("Publish: %v", err)
		}
		select {
		case <-done:
		case <-time.After(15 * time.Second):
			t.Fatal("message was not redelivered after failures")
		}
		mu.Lock()
		defer mu.Unlock()
		if len(attempts) != 3 || attempts[0] != 0 || attempts[1] != 1 || attempts[2] != 2 {
			t.Errorf("attempts = %v, want [0 1 2]", attempts)
		}
	})

	t.Run("message that keeps failing lands in the dead-letter queue", func(t *testing.T) {
		var calls atomic.Int32
		runConsumer(t, "ai.feedback", func(context.Context, rabbitmq.Delivery) error {
			calls.Add(1)
			return errors.New("permanent")
		})
		if err := pub.Publish(ctx, newMsg("m-dead", "feedback.submitted")); err != nil {
			t.Fatalf("Publish: %v", err)
		}

		conn, err := amqp.Dial(url)
		if err != nil {
			t.Fatalf("dial: %v", err)
		}
		defer conn.Close()
		ch, err := conn.Channel()
		if err != nil {
			t.Fatalf("channel: %v", err)
		}

		deadline := time.Now().Add(20 * time.Second)
		for time.Now().Before(deadline) {
			msg, ok, err := ch.Get(rabbitmq.DLQName("ai.feedback"), true)
			if err != nil {
				t.Fatalf("get from DLQ: %v", err)
			}
			if ok {
				if msg.MessageId != "m-dead" {
					t.Errorf("DLQ message id = %q", msg.MessageId)
				}
				if got := calls.Load(); got != rabbitmq.MaxAttempts {
					t.Errorf("handler ran %d times, want %d", got, rabbitmq.MaxAttempts)
				}
				return
			}
			time.Sleep(200 * time.Millisecond)
		}
		t.Fatalf("message never reached the DLQ (handler ran %d times)", calls.Load())
	})

	t.Run("unroutable message is an ordinary error", func(t *testing.T) {
		err := pub.Publish(ctx, newMsg("m-lost", "nobody.listens.here"))
		if !errors.Is(err, rabbitmq.ErrUnroutable) {
			t.Fatalf("err = %v, want ErrUnroutable", err)
		}
		if errors.Is(err, outbox.ErrUnavailable) {
			t.Error("an unroutable message must not look like a broker outage")
		}
	})

	t.Run("unknown exchange is an ordinary error and the publisher recovers", func(t *testing.T) {
		msg := newMsg("m-noex", "classify.job.requested")
		msg.Exchange = "no.such.exchange"
		err := pub.Publish(ctx, msg)
		if err == nil || errors.Is(err, outbox.ErrUnavailable) {
			t.Fatalf("err = %v, want a non-outage error", err)
		}
		if err := pub.Publish(ctx, newMsg("m-after", "classify.job.requested")); err != nil {
			t.Fatalf("publisher did not recover after a rejected exchange: %v", err)
		}
	})

	t.Run("broker down reports ErrUnavailable and recovers", func(t *testing.T) {
		down := rabbitmq.NewPublisher("amqp://guest:guest@127.0.0.1:1/")
		err := down.Publish(ctx, newMsg("m-down", "classify.job.requested"))
		if !errors.Is(err, outbox.ErrUnavailable) {
			t.Fatalf("err = %v, want ErrUnavailable", err)
		}

		// After the connection is dropped under it, a publisher reconnects.
		if err := pub.Close(); err != nil {
			t.Logf("close: %v", err)
		}
		if err := pub.Publish(ctx, newMsg("m-back", "classify.job.requested")); err != nil {
			t.Fatalf("publish after Close should reconnect: %v", err)
		}
	})
}

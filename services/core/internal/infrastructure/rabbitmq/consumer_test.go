package rabbitmq

import (
	"context"
	"testing"
	"time"

	amqp "github.com/rabbitmq/amqp091-go"
)

func TestAttemptOf(t *testing.T) {
	cases := []struct {
		name string
		h    amqp.Table
		want int
	}{
		{"nil headers", nil, 0},
		{"missing", amqp.Table{"other": "x"}, 0},
		{"int32", amqp.Table{AttemptHeader: int32(3)}, 3},
		{"int64", amqp.Table{AttemptHeader: int64(2)}, 2},
		{"int", amqp.Table{AttemptHeader: 4}, 4},
		{"uint8", amqp.Table{AttemptHeader: uint8(1)}, 1},
		{"negative", amqp.Table{AttemptHeader: int32(-5)}, 0},
		{"wrong type", amqp.Table{AttemptHeader: "3"}, 0},
	}
	for _, c := range cases {
		t.Run(c.name, func(t *testing.T) {
			if got := attemptOf(c.h); got != c.want {
				t.Errorf("attemptOf = %d, want %d", got, c.want)
			}
		})
	}
}

func TestRetryHeaders_CopiesAndSetsAttempt(t *testing.T) {
	in := amqp.Table{"traceparent": "00-abc-def-01", AttemptHeader: int32(1)}
	out := retryHeaders(in, 2)

	if out[AttemptHeader] != int32(2) {
		t.Errorf("attempt = %v, want 2", out[AttemptHeader])
	}
	if out["traceparent"] != "00-abc-def-01" {
		t.Errorf("traceparent not preserved: %v", out["traceparent"])
	}
	if in[AttemptHeader] != int32(1) {
		t.Error("input headers must not be modified")
	}
	if got := attemptOf(retryHeaders(nil, 1)); got != 1 {
		t.Errorf("round trip from nil headers = %d, want 1", got)
	}
}

func TestShortDurationMilliseconds(t *testing.T) {
	if got := RetryQueueName("q", 200*time.Millisecond); got != "q.retry.200ms" {
		t.Errorf("got %q", got)
	}
}

func TestConsumerCallHandler_RecoversPanicAsError(t *testing.T) {
	c := NewConsumer("amqp://unused", "q", func(_ context.Context, _ Delivery) error {
		panic("boom")
	}, nil)

	err := c.callHandler(context.Background(), Delivery{MessageID: "m-1"})
	if err == nil {
		t.Fatal("expected error from recovered panic, got nil")
	}
}

package rabbitmq

import (
	"context"
	"errors"
	"testing"

	amqp "github.com/rabbitmq/amqp091-go"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/outbox"
)

func TestPublisher_DialFailureIsUnavailable(t *testing.T) {
	dials := 0
	p := NewPublisherWithDialer(func() (*amqp.Connection, error) {
		dials++
		return nil, errors.New("connection refused")
	})

	for i := 0; i < 2; i++ {
		err := p.Publish(context.Background(), outbox.Message{Exchange: Exchange, RoutingKey: "k", MessageID: "m"})
		if !errors.Is(err, outbox.ErrUnavailable) {
			t.Fatalf("call %d: err = %v, want ErrUnavailable", i, err)
		}
	}
	if dials != 2 {
		t.Errorf("dials = %d, want 2 (a failed connection must be retried on the next call)", dials)
	}
}

func TestPublisher_CloseWithoutConnection(t *testing.T) {
	p := NewPublisher("amqp://guest:guest@127.0.0.1:1/")
	if err := p.Close(); err != nil {
		t.Errorf("Close on a never-connected publisher = %v, want nil", err)
	}
}

func TestDrainReturns(t *testing.T) {
	ch := make(chan amqp.Return, 3)
	ch <- amqp.Return{MessageId: "a"}
	ch <- amqp.Return{MessageId: "b"}
	drainReturns(ch)
	if len(ch) != 0 {
		t.Errorf("channel still holds %d returns", len(ch))
	}
	drainReturns(nil) // must not block
}

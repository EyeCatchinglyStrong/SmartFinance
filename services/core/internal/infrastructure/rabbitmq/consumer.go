package rabbitmq

import (
	"context"
	"errors"
	"fmt"
	"log/slog"
	"runtime/debug"
	"time"

	amqp "github.com/rabbitmq/amqp091-go"
)

const (
	// AttemptHeader counts failed deliveries of a message. The consumer sets it
	// when it republishes a failed message to a retry queue.
	AttemptHeader = "x-attempt"

	// DefaultPrefetch is the number of unacknowledged messages per consumer.
	DefaultPrefetch = 16

	reconnectBackoff = 2 * time.Second
)

// Delivery is a message handed to a Handler.
type Delivery struct {
	MessageID   string
	RoutingKey  string
	ContentType string
	Headers     map[string]any
	Body        []byte
	// Attempt is the number of earlier failed deliveries; 0 on the first try.
	Attempt int
}

// Handler processes one message. Returning nil acknowledges it. Returning an
// error sends it to the next retry queue, or to the dead-letter queue after
// MaxAttempts failures. Delivery is at-least-once, so handlers must be
// idempotent (processed_events).
type Handler func(ctx context.Context, d Delivery) error

// Consumer reads one queue and applies the retry and dead-letter policy.
type Consumer struct {
	dial     Dialer
	topology Topology
	queue    string
	prefetch int
	handler  Handler
	log      *slog.Logger
}

// NewConsumer returns a Consumer for queue that dials url. A nil logger
// discards logs.
func NewConsumer(url, queue string, handler Handler, log *slog.Logger) *Consumer {
	return NewConsumerWithDialer(URLDialer(url), queue, handler, log)
}

// NewConsumerWithDialer returns a Consumer that connects through dial.
func NewConsumerWithDialer(dial Dialer, queue string, handler Handler, log *slog.Logger) *Consumer {
	if log == nil {
		log = slog.New(slog.DiscardHandler)
	}
	return &Consumer{dial: dial, topology: DefaultTopology(), queue: queue, prefetch: DefaultPrefetch, handler: handler, log: log}
}

// Run consumes until ctx ends. It reconnects after a lost connection. Messages
// are handled one at a time; the message in flight when ctx ends is finished
// and acknowledged before Run returns.
func (c *Consumer) Run(ctx context.Context) error {
	for {
		err := c.session(ctx)
		if ctx.Err() != nil {
			return nil
		}
		c.log.Warn("rabbitmq consumer disconnected", "queue", c.queue, "error", err)
		select {
		case <-ctx.Done():
			return nil
		case <-time.After(reconnectBackoff):
		}
	}
}

func (c *Consumer) session(ctx context.Context) error {
	conn, err := c.dial()
	if err != nil {
		return err
	}
	defer func() { _ = conn.Close() }()

	ch, err := conn.Channel()
	if err != nil {
		return err
	}
	if err := DeclareTopology(ch, c.topology); err != nil {
		return err
	}
	if err := ch.Qos(c.prefetch, 0, false); err != nil {
		return err
	}
	// Failed messages are republished on a second channel with confirms, so a
	// message is only acknowledged once its retry copy is safely queued.
	pubCh, err := conn.Channel()
	if err != nil {
		return err
	}
	if err := pubCh.Confirm(false); err != nil {
		return err
	}
	returns := pubCh.NotifyReturn(make(chan amqp.Return, 16))

	const tag = "core-worker"
	deliveries, err := ch.Consume(c.queue, tag, false, false, false, false, nil)
	if err != nil {
		return err
	}
	connClosed := conn.NotifyClose(make(chan *amqp.Error, 1))

	for {
		select {
		case <-ctx.Done():
			_ = ch.Cancel(tag, false)
			return nil
		case cerr := <-connClosed:
			if cerr == nil {
				return errors.New("connection closed")
			}
			return cerr
		case d, ok := <-deliveries:
			if !ok {
				return errors.New("delivery channel closed")
			}
			c.handle(ctx, pubCh, returns, d)
		}
	}
}

func (c *Consumer) handle(ctx context.Context, pubCh *amqp.Channel, returns <-chan amqp.Return, d amqp.Delivery) {
	attempt := attemptOf(d.Headers)
	herr := c.callHandler(ctx, Delivery{
		MessageID:   d.MessageId,
		RoutingKey:  d.RoutingKey,
		ContentType: d.ContentType,
		Headers:     d.Headers,
		Body:        d.Body,
		Attempt:     attempt,
	})
	if herr == nil {
		if err := d.Ack(false); err != nil {
			c.log.Warn("rabbitmq ack failed", "queue", c.queue, "message_id", d.MessageId, "error", err)
		}
		return
	}

	target, dead := NextQueue(c.queue, attempt+1)
	c.log.Warn("rabbitmq handler failed", "queue", c.queue, "message_id", d.MessageId,
		"attempt", attempt+1, "next", target, "dead", dead, "error", herr)

	if err := c.republish(ctx, pubCh, returns, d, target, attempt+1); err != nil {
		// Could not park the message: put it back so it is not lost.
		c.log.Error("rabbitmq republish failed; requeueing", "queue", c.queue, "message_id", d.MessageId, "error", err)
		_ = d.Nack(false, true)
		return
	}
	if err := d.Ack(false); err != nil {
		c.log.Warn("rabbitmq ack failed", "queue", c.queue, "message_id", d.MessageId, "error", err)
	}
}

func (c *Consumer) callHandler(ctx context.Context, del Delivery) (err error) {
	defer func() {
		if r := recover(); r != nil {
			c.log.Error("rabbitmq handler panicked", "queue", c.queue, "message_id", del.MessageID, "panic", r, "stack", string(debug.Stack()))
			err = fmt.Errorf("handler panic: %v", r)
		}
	}()
	return c.handler(ctx, del)
}

// republish copies d to queue through the default exchange and waits for the
// broker to confirm it.
func (c *Consumer) republish(ctx context.Context, pubCh *amqp.Channel, returns <-chan amqp.Return, d amqp.Delivery, queue string, failed int) error {
	ctx, cancel := context.WithTimeout(context.WithoutCancel(ctx), DefaultConfirmTimeout)
	defer cancel()

	// Drain any stale returns from prior publishes.
	for {
		select {
		case <-returns:
		default:
			goto publish
		}
	}

publish:
	dc, err := pubCh.PublishWithDeferredConfirmWithContext(ctx, "", queue, true, false, amqp.Publishing{
		Headers:      retryHeaders(d.Headers, failed),
		ContentType:  d.ContentType,
		DeliveryMode: amqp.Persistent,
		MessageId:    d.MessageId,
		Timestamp:    d.Timestamp,
		Type:         d.Type,
		Body:         d.Body,
	})
	if err != nil {
		return err
	}
	acked, err := dc.WaitContext(ctx)
	if err != nil {
		return err
	}
	if !acked {
		return fmt.Errorf("broker nacked the copy for %q", queue)
	}
	select {
	case ret := <-returns:
		return fmt.Errorf("broker returned unroutable copy for %q (reply=%d %s)", queue, ret.ReplyCode, ret.ReplyText)
	default:
		return nil
	}
}

// attemptOf reads the failed-delivery count from message headers. A missing or
// unreadable header counts as 0.
func attemptOf(h amqp.Table) int {
	switch v := h[AttemptHeader].(type) {
	case int:
		return max(v, 0)
	case int8:
		return max(int(v), 0)
	case int16:
		return max(int(v), 0)
	case int32:
		return max(int(v), 0)
	case int64:
		return max(int(v), 0)
	case uint8:
		return int(v)
	case uint16:
		return int(v)
	case uint32:
		return int(v)
	case uint64:
		return int(v)
	default:
		return 0
	}
}

// retryHeaders returns a copy of h with the attempt counter set to failed.
func retryHeaders(h amqp.Table, failed int) amqp.Table {
	out := make(amqp.Table, len(h)+1)
	for k, v := range h {
		out[k] = v
	}
	out[AttemptHeader] = int32(failed)
	return out
}

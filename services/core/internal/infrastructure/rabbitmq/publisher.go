package rabbitmq

import (
	"context"
	"errors"
	"fmt"
	"sync"
	"time"

	amqp "github.com/rabbitmq/amqp091-go"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/outbox"
)

// DefaultConfirmTimeout bounds the wait for a broker confirm.
const DefaultConfirmTimeout = 10 * time.Second

// ErrUnroutable is returned when the broker accepted a message but no queue
// is bound for its routing key.
var ErrUnroutable = errors.New("rabbitmq: message is unroutable")

// ErrRejected is returned when the broker nacked a message.
var ErrRejected = errors.New("rabbitmq: broker rejected the message")

// Dialer opens a broker connection.
type Dialer func() (*amqp.Connection, error)

// URLDialer dials the AMQP URL.
func URLDialer(url string) Dialer {
	return func() (*amqp.Connection, error) { return amqp.Dial(url) }
}

// Publisher implements outbox.Publisher with publisher confirms. It connects
// lazily, declares the topology on connect, and reconnects on the next call
// after a lost connection. Calls are serialized, which keeps confirms and
// returns matched to the message that caused them.
type Publisher struct {
	dial           Dialer
	topology       Topology
	confirmTimeout time.Duration

	mu      sync.Mutex
	conn    *amqp.Connection
	ch      *amqp.Channel
	returns chan amqp.Return
	closed  chan *amqp.Error
}

var _ outbox.Publisher = (*Publisher)(nil)

// NewPublisher returns a Publisher that dials url.
func NewPublisher(url string) *Publisher {
	return NewPublisherWithDialer(URLDialer(url))
}

// NewPublisherWithDialer returns a Publisher that connects through dial.
func NewPublisherWithDialer(dial Dialer) *Publisher {
	return &Publisher{dial: dial, topology: DefaultTopology(), confirmTimeout: DefaultConfirmTimeout}
}

// Publish sends msg and returns after the broker confirmed it. Connection
// problems wrap outbox.ErrUnavailable; an unroutable or nacked message and a
// rejected exchange are ordinary errors that count against the event.
func (p *Publisher) Publish(ctx context.Context, msg outbox.Message) error {
	p.mu.Lock()
	defer p.mu.Unlock()

	if err := p.ensure(); err != nil {
		return fmt.Errorf("%w: %v", outbox.ErrUnavailable, err)
	}
	drainReturns(p.returns)

	headers := amqp.Table{}
	for k, v := range msg.Headers {
		headers[k] = v
	}
	pubCtx, cancel := context.WithTimeout(ctx, p.confirmTimeout)
	defer cancel()

	dc, err := p.ch.PublishWithDeferredConfirmWithContext(pubCtx, msg.Exchange, msg.RoutingKey, true, false, amqp.Publishing{
		Headers:      headers,
		ContentType:  msg.ContentType,
		DeliveryMode: amqp.Persistent,
		MessageId:    msg.MessageID,
		Timestamp:    time.Now(),
		Body:         msg.Body,
	})
	if err != nil {
		return p.fail(ctx, err)
	}
	acked, err := dc.WaitContext(pubCtx)
	if err != nil {
		return p.fail(ctx, err)
	}
	if !acked {
		// A channel that closed under us nacks pending confirms; tell that
		// apart from a real nack.
		select {
		case cerr := <-p.closed:
			return p.failClosed(cerr)
		default:
			return ErrRejected
		}
	}
	select {
	case r := <-p.returns:
		if r.MessageId == msg.MessageID {
			return fmt.Errorf("%w: exchange %q key %q (%d %s)", ErrUnroutable, r.Exchange, r.RoutingKey, r.ReplyCode, r.ReplyText)
		}
	default:
	}
	return nil
}

// Close closes the channel and connection. The Publisher can be used again
// afterwards; it will reconnect.
func (p *Publisher) Close() error {
	p.mu.Lock()
	defer p.mu.Unlock()
	return p.reset()
}

// fail classifies an error from publishing or waiting for a confirm. A caller
// that gave up is returned as is; anything else means the channel is suspect,
// so it is dropped and the next call reconnects.
func (p *Publisher) fail(ctx context.Context, err error) error {
	if ctx.Err() != nil {
		return ctx.Err()
	}
	var cerr *amqp.Error
	if errors.As(err, &cerr) {
		return p.failClosed(cerr)
	}
	select {
	case cerr := <-p.closed:
		return p.failClosed(cerr)
	default:
	}
	_ = p.reset()
	return fmt.Errorf("%w: %v", outbox.ErrUnavailable, err)
}

// failClosed handles a channel or connection closed by the broker. A 404 means
// the exchange does not exist, which retrying cannot fix, so it counts against
// the event; everything else is treated as an outage.
func (p *Publisher) failClosed(cerr *amqp.Error) error {
	_ = p.reset()
	if cerr != nil && cerr.Code == amqp.NotFound {
		return fmt.Errorf("rabbitmq: publish rejected: %w", cerr)
	}
	if cerr == nil {
		return fmt.Errorf("%w: channel closed", outbox.ErrUnavailable)
	}
	return fmt.Errorf("%w: %v", outbox.ErrUnavailable, cerr)
}

func (p *Publisher) ensure() error {
	if p.ch != nil && !p.ch.IsClosed() {
		return nil
	}
	_ = p.reset()

	conn, err := p.dial()
	if err != nil {
		return err
	}
	ch, err := conn.Channel()
	if err != nil {
		_ = conn.Close()
		return err
	}
	if err := ch.Confirm(false); err != nil {
		_ = conn.Close()
		return err
	}
	if err := DeclareTopology(ch, p.topology); err != nil {
		_ = conn.Close()
		return err
	}
	p.conn = conn
	p.ch = ch
	p.returns = ch.NotifyReturn(make(chan amqp.Return, 16))
	p.closed = ch.NotifyClose(make(chan *amqp.Error, 1))
	return nil
}

func (p *Publisher) reset() error {
	var err error
	if p.conn != nil && !p.conn.IsClosed() {
		err = p.conn.Close()
	}
	p.conn, p.ch, p.returns, p.closed = nil, nil, nil, nil
	return err
}

func drainReturns(ch <-chan amqp.Return) {
	for {
		select {
		case <-ch:
		default:
			return
		}
	}
}

package rabbitmq

import (
	"context"
	"errors"
	"fmt"
	"log/slog"
	"sync"
	"time"

	amqp "github.com/rabbitmq/amqp091-go"
)

// DefaultDepthInterval is how often the dead-letter queues are inspected.
const DefaultDepthInterval = 30 * time.Second

// ErrNoSuchQueue means the broker does not have the queue. The retry and
// dead-letter queues are declared by the first publisher or consumer, so one
// that nobody declared yet holds nothing.
var ErrNoSuchQueue = errors.New("rabbitmq: no such queue")

// DLQQueues returns the name of the dead-letter queue of every main queue.
func DLQQueues() []string {
	main := Queues()
	out := make([]string, len(main))
	for i, q := range main {
		out[i] = DLQName(q.Name)
	}
	return out
}

// QueueInspector reports how many messages wait in a queue.
type QueueInspector interface {
	// MessageCount returns the ready message count, or ErrNoSuchQueue.
	MessageCount(ctx context.Context, queue string) (int, error)
}

// AMQPInspector implements QueueInspector with passive declares. It connects
// on first use and redials after a lost connection.
type AMQPInspector struct {
	dial Dialer

	mu   sync.Mutex
	conn *amqp.Connection
}

var _ QueueInspector = (*AMQPInspector)(nil)

// NewAMQPInspector returns an inspector that connects through dial.
func NewAMQPInspector(dial Dialer) *AMQPInspector { return &AMQPInspector{dial: dial} }

// MessageCount implements QueueInspector. A passive declare on a missing queue
// makes the broker close the channel, so every call uses a channel of its own.
func (i *AMQPInspector) MessageCount(_ context.Context, queue string) (int, error) {
	i.mu.Lock()
	defer i.mu.Unlock()

	if i.conn == nil || i.conn.IsClosed() {
		conn, err := i.dial()
		if err != nil {
			return 0, fmt.Errorf("rabbitmq: connect: %w", err)
		}
		i.conn = conn
	}
	ch, err := i.conn.Channel()
	if err != nil {
		i.dropLocked()
		return 0, fmt.Errorf("rabbitmq: open channel: %w", err)
	}
	defer func() { _ = ch.Close() }()

	q, err := ch.QueueDeclarePassive(queue, true, false, false, false, nil)
	if err != nil {
		var aerr *amqp.Error
		if errors.As(err, &aerr) && aerr.Code == amqp.NotFound {
			return 0, ErrNoSuchQueue
		}
		i.dropLocked()
		return 0, fmt.Errorf("rabbitmq: inspect %q: %w", queue, err)
	}
	return q.Messages, nil
}

// Close closes the connection, if any.
func (i *AMQPInspector) Close() error {
	i.mu.Lock()
	defer i.mu.Unlock()
	if i.conn == nil {
		return nil
	}
	err := i.conn.Close()
	i.conn = nil
	return err
}

func (i *AMQPInspector) dropLocked() {
	if i.conn != nil {
		_ = i.conn.Close()
		i.conn = nil
	}
}

// DLQDepthReporter polls queue depths and reports them, for the dlq_depth
// gauge (007 FR-026).
type DLQDepthReporter struct {
	insp     QueueInspector
	queues   []string
	report   func(queue string, depth int)
	interval time.Duration
	log      *slog.Logger
}

// NewDLQDepthReporter builds a reporter. A non-positive interval means
// DefaultDepthInterval and a nil logger discards logs.
func NewDLQDepthReporter(insp QueueInspector, queues []string, report func(queue string, depth int), interval time.Duration, log *slog.Logger) *DLQDepthReporter {
	if interval <= 0 {
		interval = DefaultDepthInterval
	}
	if log == nil {
		log = slog.New(slog.DiscardHandler)
	}
	return &DLQDepthReporter{insp: insp, queues: queues, report: report, interval: interval, log: log}
}

// Poll inspects every queue once. A missing queue counts as empty. When the
// broker cannot be asked, the last reported value stays: an outage must not
// look like an empty dead-letter queue. One failing queue does not stop the
// others.
func (r *DLQDepthReporter) Poll(ctx context.Context) {
	for _, q := range r.queues {
		n, err := r.insp.MessageCount(ctx, q)
		switch {
		case err == nil:
			r.report(q, n)
		case errors.Is(err, ErrNoSuchQueue):
			r.report(q, 0)
		default:
			r.log.Warn("cannot read dead-letter queue depth", "queue", q, "error", err)
		}
	}
}

// Run polls at once and then every interval until ctx is cancelled.
func (r *DLQDepthReporter) Run(ctx context.Context) error {
	r.Poll(ctx)
	t := time.NewTicker(r.interval)
	defer t.Stop()
	for {
		select {
		case <-ctx.Done():
			return nil
		case <-t.C:
			r.Poll(ctx)
		}
	}
}

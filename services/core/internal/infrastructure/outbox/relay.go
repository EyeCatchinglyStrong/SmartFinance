// Package outbox relays committed outbox rows to the message broker.
//
// Delivery is at-least-once: an event can be published twice if the process
// stops between the broker accepting it and the database recording that, so
// consumers must be idempotent (processed_events).
package outbox

import (
	"context"
	"errors"
	"log/slog"
	"time"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/entities"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/enums"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports"
)

// Defaults for Config (FR-022).
const (
	DefaultExchange      = "sf.events"
	DefaultSource        = "smartfinance/core"
	DefaultPollInterval  = 500 * time.Millisecond
	DefaultBatchSize     = 100
	DefaultMaxRetries    = 5
	DefaultRetention     = 7 * 24 * time.Hour
	DefaultPruneInterval = time.Hour
	DefaultDrainTimeout  = 10 * time.Second

	maxBackoff = 30 * time.Second
)

// ErrUnavailable is returned by a Publisher when the broker cannot be reached
// (connection or channel closed). The relay then stops the batch without
// counting a failure against the event, so an outage does not burn retries.
var ErrUnavailable = errors.New("outbox: broker unavailable")

// Message is what the relay hands to a Publisher.
type Message struct {
	Exchange    string
	RoutingKey  string
	MessageID   string
	ContentType string
	Headers     map[string]string
	Body        []byte
}

// Publisher sends one message and returns only after the broker has confirmed
// it (publisher confirms). A broker nack or an unroutable message is an
// ordinary error; a lost connection must wrap ErrUnavailable.
type Publisher interface {
	Publish(ctx context.Context, msg Message) error
}

// Config tunes the relay. Zero values take the defaults above.
type Config struct {
	PollInterval  time.Duration
	BatchSize     int
	MaxRetries    int
	Retention     time.Duration
	PruneInterval time.Duration
	DrainTimeout  time.Duration
	Source        string
	// Traceparent returns the W3C traceparent for a message, or "" for none.
	Traceparent func(ctx context.Context) string
	// Now is the clock; nil means time.Now.
	Now func() time.Time
	// OnLag is called after each poll with the age of the oldest pending event
	// it found, or 0 when there was none. It feeds outbox_lag_seconds (007
	// FR-026). It must not block.
	OnLag func(lag time.Duration)
}

func (c Config) withDefaults() Config {
	if c.PollInterval <= 0 {
		c.PollInterval = DefaultPollInterval
	}
	if c.BatchSize <= 0 {
		c.BatchSize = DefaultBatchSize
	}
	if c.MaxRetries <= 0 {
		c.MaxRetries = DefaultMaxRetries
	}
	if c.Retention <= 0 {
		c.Retention = DefaultRetention
	}
	if c.PruneInterval <= 0 {
		c.PruneInterval = DefaultPruneInterval
	}
	if c.DrainTimeout <= 0 {
		c.DrainTimeout = DefaultDrainTimeout
	}
	if c.Source == "" {
		c.Source = DefaultSource
	}
	if c.Now == nil {
		c.Now = time.Now
	}
	return c
}

// Relay polls pending outbox rows and publishes them.
type Relay struct {
	uow ports.UnitOfWork
	pub Publisher
	cfg Config
	log *slog.Logger
}

// NewRelay builds a relay. A nil logger discards logs.
func NewRelay(uow ports.UnitOfWork, pub Publisher, cfg Config, log *slog.Logger) *Relay {
	if log == nil {
		log = slog.New(slog.DiscardHandler)
	}
	return &Relay{uow: uow, pub: pub, cfg: cfg.withDefaults(), log: log}
}

// RelayOnce publishes one batch and returns how many events it marked
// published. The rows are locked with SKIP LOCKED for the whole transaction,
// so several relays can run side by side without publishing the same row.
//
// A publish error counts against that event and the batch goes on. ErrUnavailable
// or a cancelled context ends the batch early, counts nothing, and is returned
// after the events already published are committed.
func (r *Relay) RelayOnce(ctx context.Context) (int, error) {
	published := 0
	var stopErr error

	err := r.uow.WithTransaction(func(f ports.RepositoryFactory) error {
		repo := f.Outbox()
		events, err := repo.LockPending(ctx, r.cfg.BatchSize)
		if err != nil {
			return err
		}
		r.reportLag(events)
		for _, ev := range events {
			msg, err := r.message(ctx, ev)
			if err == nil {
				err = r.pub.Publish(ctx, msg)
			}

			switch {
			case err == nil:
				if uerr := repo.UpdateStatus(ctx, ev.EventID, enums.OutboxStatusPublished, nil); uerr != nil {
					return uerr
				}
				published++
			case errors.Is(err, ErrUnavailable), ctx.Err() != nil:
				stopErr = err
				return nil
			default:
				r.log.Warn("outbox publish failed", "event_id", ev.EventID, "routing_key", ev.RoutingKey, "error", err)
				if rerr := repo.RecordFailure(ctx, ev.EventID, err.Error(), r.cfg.MaxRetries); rerr != nil {
					return rerr
				}
			}
		}
		return nil
	})
	if err != nil {
		return published, err
	}
	return published, stopErr
}

// message turns an outbox row into a broker message. The row's topic is the
// exchange; an empty topic means the default exchange.
func (r *Relay) message(ctx context.Context, ev *entities.OutboxEvent) (Message, error) {
	var traceparent string
	if r.cfg.Traceparent != nil {
		traceparent = r.cfg.Traceparent(ctx)
	}
	body, err := BuildEnvelope(ev, r.cfg.Source, traceparent)
	if err != nil {
		return Message{}, err
	}
	exchange := ev.Topic
	if exchange == "" {
		exchange = DefaultExchange
	}
	msg := Message{
		Exchange:    exchange,
		RoutingKey:  ev.RoutingKey,
		MessageID:   ev.EventID,
		ContentType: ContentType,
		Body:        body,
	}
	if traceparent != "" {
		msg.Headers = map[string]string{"traceparent": traceparent}
	}
	return msg, nil
}

// reportLag tells Config.OnLag how old the oldest pending event is. Rows come
// oldest first, so it is the first one. Rows other relays have locked are
// skipped by SKIP LOCKED, which is fine: those are being published.
func (r *Relay) reportLag(events []*entities.OutboxEvent) {
	if r.cfg.OnLag == nil {
		return
	}
	var lag time.Duration
	if len(events) > 0 {
		lag = max(r.cfg.Now().Sub(events[0].CreatedAt), 0)
	}
	r.cfg.OnLag(lag)
}

// Prune deletes published events older than the retention period.
func (r *Relay) Prune(ctx context.Context) (int64, error) {
	cutoff := r.cfg.Now().Add(-r.cfg.Retention)
	return r.uow.Factory().Outbox().DeletePublishedBefore(ctx, cutoff)
}

// Run relays until ctx ends, then drains: it keeps publishing for up to
// DrainTimeout so events committed just before shutdown are not left waiting.
// After an error it waits longer before the next poll (doubling, up to 30 s).
func (r *Relay) Run(ctx context.Context) error {
	wait := r.cfg.PollInterval
	lastPrune := r.cfg.Now()

	for {
		select {
		case <-ctx.Done():
			r.drain()
			return nil
		case <-time.After(wait):
		}

		n, err := r.RelayOnce(ctx)
		switch {
		case err != nil && ctx.Err() == nil:
			r.log.Error("outbox relay failed", "error", err)
			wait = min(max(wait, r.cfg.PollInterval)*2, maxBackoff)
		case n >= r.cfg.BatchSize:
			wait = 0 // a full batch means there is probably more
		default:
			wait = r.cfg.PollInterval
		}

		if now := r.cfg.Now(); now.Sub(lastPrune) >= r.cfg.PruneInterval {
			lastPrune = now
			if removed, perr := r.Prune(ctx); perr != nil {
				r.log.Error("outbox prune failed", "error", perr)
			} else if removed > 0 {
				r.log.Info("outbox pruned", "removed", removed)
			}
		}
	}
}

func (r *Relay) drain() {
	ctx, cancel := context.WithTimeout(context.Background(), r.cfg.DrainTimeout)
	defer cancel()
	for {
		n, err := r.RelayOnce(ctx)
		if err != nil || n == 0 {
			if err != nil {
				r.log.Warn("outbox drain stopped", "error", err)
			}
			return
		}
	}
}

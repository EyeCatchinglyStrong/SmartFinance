package outbox

import (
	"context"
	"database/sql"
	"encoding/json"
	"errors"
	"sync"
	"testing"
	"time"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/entities"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/enums"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports"
	pgports "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports/postgres"
)

// fakeOutbox is an in-memory OutboxRepository.
type fakeOutbox struct {
	mu        sync.Mutex
	events    []*entities.OutboxEvent
	lockErr   error
	published []string
	failures  map[string]int
	lastErr   map[string]string
	maxSeen   int
	pruned    []time.Time
}

func newFakeOutbox(events ...*entities.OutboxEvent) *fakeOutbox {
	return &fakeOutbox{events: events, failures: map[string]int{}, lastErr: map[string]string{}}
}

func (f *fakeOutbox) Create(context.Context, *entities.OutboxEvent) error { return nil }

func (f *fakeOutbox) LockPending(_ context.Context, limit int) ([]*entities.OutboxEvent, error) {
	f.mu.Lock()
	defer f.mu.Unlock()
	if f.lockErr != nil {
		return nil, f.lockErr
	}
	var out []*entities.OutboxEvent
	for _, e := range f.events {
		if e.Status == enums.OutboxStatusPending || e.Status == "" {
			out = append(out, e)
			if limit > 0 && len(out) == limit {
				break
			}
		}
	}
	return out, nil
}

func (f *fakeOutbox) UpdateStatus(_ context.Context, id string, status enums.OutboxStatus, _ *string) error {
	f.mu.Lock()
	defer f.mu.Unlock()
	for _, e := range f.events {
		if e.EventID == id {
			e.Status = status
		}
	}
	if status == enums.OutboxStatusPublished {
		f.published = append(f.published, id)
	}
	return nil
}

func (f *fakeOutbox) RecordFailure(_ context.Context, id, msg string, maxRetries int) error {
	f.mu.Lock()
	defer f.mu.Unlock()
	f.maxSeen = maxRetries
	f.failures[id]++
	f.lastErr[id] = msg
	for _, e := range f.events {
		if e.EventID == id && f.failures[id] >= maxRetries {
			e.Status = enums.OutboxStatusFailed
		}
	}
	return nil
}

func (f *fakeOutbox) DeletePublishedBefore(_ context.Context, cutoff time.Time) (int64, error) {
	f.mu.Lock()
	defer f.mu.Unlock()
	f.pruned = append(f.pruned, cutoff)
	return 3, nil
}

func (f *fakeOutbox) publishedIDs() []string {
	f.mu.Lock()
	defer f.mu.Unlock()
	return append([]string(nil), f.published...)
}

var _ pgports.OutboxRepository = (*fakeOutbox)(nil)

type fakeFactory struct {
	ports.RepositoryFactory
	outbox *fakeOutbox
}

func (f fakeFactory) Outbox() pgports.OutboxRepository { return f.outbox }

type fakeUoW struct{ outbox *fakeOutbox }

func (u fakeUoW) Factory() ports.RepositoryFactory { return fakeFactory{outbox: u.outbox} }

func (u fakeUoW) WithIsolation(sql.IsolationLevel) ports.UnitOfWork { return u }

func (u fakeUoW) WithTransaction(fn func(ports.RepositoryFactory) error) error {
	return fn(fakeFactory{outbox: u.outbox})
}

// fakePublisher records messages and fails the ones listed in errs by message ID.
type fakePublisher struct {
	mu   sync.Mutex
	sent []Message
	errs map[string]error
}

func (p *fakePublisher) Publish(_ context.Context, msg Message) error {
	p.mu.Lock()
	defer p.mu.Unlock()
	if err, ok := p.errs[msg.MessageID]; ok {
		return err
	}
	p.sent = append(p.sent, msg)
	return nil
}

func (p *fakePublisher) sentIDs() []string {
	p.mu.Lock()
	defer p.mu.Unlock()
	var ids []string
	for _, m := range p.sent {
		ids = append(ids, m.MessageID)
	}
	return ids
}

func event(id, topic string) *entities.OutboxEvent {
	return &entities.OutboxEvent{
		EventID:    id,
		Topic:      topic,
		RoutingKey: "classify.job.requested",
		Payload:    []byte(`{"id":"` + id + `"}`),
		Status:     enums.OutboxStatusPending,
		CreatedAt:  time.Date(2026, 11, 13, 9, 0, 0, 0, time.UTC),
	}
}

func equalStrings(a, b []string) bool {
	if len(a) != len(b) {
		return false
	}
	for i := range a {
		if a[i] != b[i] {
			return false
		}
	}
	return true
}

func TestRelayOncePublishesInOrderAndMarksPublished(t *testing.T) {
	t.Parallel()

	repo := newFakeOutbox(event("a", "sf.events"), event("b", ""), event("c", "other.exchange"))
	pub := &fakePublisher{}
	relay := NewRelay(fakeUoW{repo}, pub, Config{Traceparent: func(context.Context) string { return "00-t-s-01" }}, nil)

	n, err := relay.RelayOnce(context.Background())
	if err != nil || n != 3 {
		t.Fatalf("RelayOnce = %d, %v; want 3, nil", n, err)
	}
	if got := repo.publishedIDs(); !equalStrings(got, []string{"a", "b", "c"}) {
		t.Errorf("marked published = %v", got)
	}

	// Exchange comes from the row's topic; empty means the default exchange.
	wantExchange := []string{"sf.events", DefaultExchange, "other.exchange"}
	for i, m := range pub.sent {
		if m.Exchange != wantExchange[i] {
			t.Errorf("message %d exchange = %q, want %q", i, m.Exchange, wantExchange[i])
		}
		if m.RoutingKey != "classify.job.requested" || m.ContentType != ContentType {
			t.Errorf("message %d routing/content type = %q / %q", i, m.RoutingKey, m.ContentType)
		}
		if m.Headers["traceparent"] != "00-t-s-01" {
			t.Errorf("message %d traceparent header = %q", i, m.Headers["traceparent"])
		}
		var env Envelope
		if err := json.Unmarshal(m.Body, &env); err != nil || env.ID != m.MessageID || env.Type != m.RoutingKey {
			t.Errorf("message %d body is not the expected envelope: %v %s", i, err, m.Body)
		}
	}

	// Nothing is left to do on the next pass.
	if n, err := relay.RelayOnce(context.Background()); n != 0 || err != nil {
		t.Errorf("second RelayOnce = %d, %v; want 0, nil", n, err)
	}
}

func TestRelayOnceRespectsBatchSize(t *testing.T) {
	t.Parallel()

	repo := newFakeOutbox(event("a", ""), event("b", ""), event("c", ""))
	relay := NewRelay(fakeUoW{repo}, &fakePublisher{}, Config{BatchSize: 2}, nil)

	if n, _ := relay.RelayOnce(context.Background()); n != 2 {
		t.Errorf("first batch = %d, want 2", n)
	}
	if n, _ := relay.RelayOnce(context.Background()); n != 1 {
		t.Errorf("second batch = %d, want 1", n)
	}
}

func TestRelayOnceCountsPublishErrorAndContinues(t *testing.T) {
	t.Parallel()

	repo := newFakeOutbox(event("a", ""), event("bad", ""), event("c", ""))
	pub := &fakePublisher{errs: map[string]error{"bad": errors.New("unroutable")}}
	relay := NewRelay(fakeUoW{repo}, pub, Config{MaxRetries: 3}, nil)

	n, err := relay.RelayOnce(context.Background())
	if err != nil || n != 2 {
		t.Fatalf("RelayOnce = %d, %v; want 2, nil", n, err)
	}
	if repo.failures["bad"] != 1 || repo.lastErr["bad"] != "unroutable" || repo.maxSeen != 3 {
		t.Errorf("failure not recorded as expected: %v %v max=%d", repo.failures, repo.lastErr, repo.maxSeen)
	}
	if got := repo.publishedIDs(); !equalStrings(got, []string{"a", "c"}) {
		t.Errorf("marked published = %v, want [a c]", got)
	}

	// Two more passes reach MaxRetries; then the event is failed and left alone.
	_, _ = relay.RelayOnce(context.Background())
	_, _ = relay.RelayOnce(context.Background())
	if repo.failures["bad"] != 3 {
		t.Errorf("failures = %d, want 3", repo.failures["bad"])
	}
	_, _ = relay.RelayOnce(context.Background())
	if repo.failures["bad"] != 3 {
		t.Errorf("a failed event must not be retried, failures = %d", repo.failures["bad"])
	}
}

func TestRelayOnceBrokerUnavailableStopsWithoutCountingFailure(t *testing.T) {
	t.Parallel()

	repo := newFakeOutbox(event("a", ""), event("down", ""), event("c", ""))
	pub := &fakePublisher{errs: map[string]error{"down": ErrUnavailable}}
	relay := NewRelay(fakeUoW{repo}, pub, Config{}, nil)

	n, err := relay.RelayOnce(context.Background())
	if !errors.Is(err, ErrUnavailable) || n != 1 {
		t.Fatalf("RelayOnce = %d, %v; want 1, ErrUnavailable", n, err)
	}
	if len(repo.failures) != 0 {
		t.Errorf("an outage must not count against events: %v", repo.failures)
	}
	if got := repo.publishedIDs(); !equalStrings(got, []string{"a"}) {
		t.Errorf("events before the outage stay published: %v", got)
	}
	if got := pub.sentIDs(); !equalStrings(got, []string{"a"}) {
		t.Errorf("nothing after the outage should be sent: %v", got)
	}
}

func TestRelayOnceInvalidPayloadIsCountedNotPublished(t *testing.T) {
	t.Parallel()

	bad := event("bad", "")
	bad.Payload = []byte("not json")
	repo := newFakeOutbox(bad, event("ok", ""))
	pub := &fakePublisher{}
	relay := NewRelay(fakeUoW{repo}, pub, Config{}, nil)

	n, err := relay.RelayOnce(context.Background())
	if err != nil || n != 1 {
		t.Fatalf("RelayOnce = %d, %v; want 1, nil", n, err)
	}
	if repo.failures["bad"] != 1 {
		t.Errorf("invalid payload should count as a failure: %v", repo.failures)
	}
	if got := pub.sentIDs(); !equalStrings(got, []string{"ok"}) {
		t.Errorf("sent = %v, want [ok]", got)
	}
}

func TestRelayOnceCancelledContextCountsNothing(t *testing.T) {
	t.Parallel()

	repo := newFakeOutbox(event("a", ""))
	ctx, cancel := context.WithCancel(context.Background())
	pub := &cancellingPublisher{cancel: cancel}
	relay := NewRelay(fakeUoW{repo}, pub, Config{}, nil)

	_, err := relay.RelayOnce(ctx)
	if !errors.Is(err, context.Canceled) {
		t.Fatalf("err = %v, want context.Canceled", err)
	}
	if len(repo.failures) != 0 {
		t.Errorf("shutdown must not count as a failure: %v", repo.failures)
	}
}

type cancellingPublisher struct{ cancel context.CancelFunc }

func (p *cancellingPublisher) Publish(ctx context.Context, _ Message) error {
	p.cancel()
	return ctx.Err()
}

func TestRelayOnceLockErrorIsReturned(t *testing.T) {
	t.Parallel()

	repo := newFakeOutbox()
	repo.lockErr = errors.New("db down")
	relay := NewRelay(fakeUoW{repo}, &fakePublisher{}, Config{}, nil)

	if _, err := relay.RelayOnce(context.Background()); err == nil || err.Error() != "db down" {
		t.Errorf("err = %v, want db down", err)
	}
}

func TestPruneUsesRetention(t *testing.T) {
	t.Parallel()

	repo := newFakeOutbox()
	now := time.Date(2026, 11, 13, 12, 0, 0, 0, time.UTC)
	relay := NewRelay(fakeUoW{repo}, &fakePublisher{}, Config{Now: func() time.Time { return now }}, nil)

	removed, err := relay.Prune(context.Background())
	if err != nil || removed != 3 {
		t.Fatalf("Prune = %d, %v; want 3, nil", removed, err)
	}
	want := now.Add(-7 * 24 * time.Hour)
	if len(repo.pruned) != 1 || !repo.pruned[0].Equal(want) {
		t.Errorf("cutoff = %v, want %v", repo.pruned, want)
	}
}

func TestRunPublishesThenDrainsOnCancel(t *testing.T) {
	t.Parallel()

	repo := newFakeOutbox(event("a", ""), event("b", ""))
	pub := &fakePublisher{}
	relay := NewRelay(fakeUoW{repo}, pub, Config{PollInterval: 5 * time.Millisecond, DrainTimeout: time.Second}, nil)

	ctx, cancel := context.WithCancel(context.Background())
	done := make(chan error, 1)
	go func() { done <- relay.Run(ctx) }()

	deadline := time.Now().Add(2 * time.Second)
	for len(repo.publishedIDs()) < 2 {
		if time.Now().After(deadline) {
			t.Fatalf("Run did not publish both events: %v", repo.publishedIDs())
		}
		time.Sleep(5 * time.Millisecond)
	}

	// An event committed just before shutdown is picked up by the drain.
	repo.mu.Lock()
	repo.events = append(repo.events, event("late", ""))
	repo.mu.Unlock()
	cancel()

	select {
	case err := <-done:
		if err != nil {
			t.Errorf("Run returned %v", err)
		}
	case <-time.After(3 * time.Second):
		t.Fatal("Run did not stop after cancel")
	}
	if got := repo.publishedIDs(); !equalStrings(got, []string{"a", "b", "late"}) {
		t.Errorf("published = %v, want [a b late]", got)
	}
}

func TestRelayOnceReportsLagOfOldestPendingEvent(t *testing.T) {
	t.Parallel()

	now := time.Date(2026, 11, 13, 9, 0, 42, 0, time.UTC) // events were created at 09:00:00
	var got []time.Duration
	cfg := Config{Now: func() time.Time { return now }, OnLag: func(lag time.Duration) { got = append(got, lag) }}
	repo := newFakeOutbox(event("a", ""), event("b", ""))
	relay := NewRelay(fakeUoW{repo}, &fakePublisher{}, cfg, nil)

	if _, err := relay.RelayOnce(context.Background()); err != nil {
		t.Fatalf("RelayOnce: %v", err)
	}
	// Nothing pending on the second pass: the lag drops to zero.
	if _, err := relay.RelayOnce(context.Background()); err != nil {
		t.Fatalf("RelayOnce: %v", err)
	}
	if len(got) != 2 || got[0] != 42*time.Second || got[1] != 0 {
		t.Errorf("reported lags = %v, want [42s 0s]", got)
	}
}

func TestRelayOnceLagNeverNegative(t *testing.T) {
	t.Parallel()

	now := time.Date(2026, 11, 13, 8, 59, 0, 0, time.UTC) // clock behind the row
	var got time.Duration = -1
	relay := NewRelay(fakeUoW{newFakeOutbox(event("a", ""))}, &fakePublisher{},
		Config{Now: func() time.Time { return now }, OnLag: func(l time.Duration) { got = l }}, nil)
	_, _ = relay.RelayOnce(context.Background())
	if got != 0 {
		t.Errorf("lag = %v, want 0", got)
	}
}

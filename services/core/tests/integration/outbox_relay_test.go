//go:build integration

package integration

import (
	"context"
	"database/sql"
	"errors"
	"fmt"
	"os"
	"sync"
	"testing"
	"time"

	"github.com/google/uuid"
	_ "github.com/jackc/pgx/v5/stdlib"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/outbox"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/persistence"
)

// recordingPublisher records the IDs it sends and fails the ones in errs.
// delay holds each publish open so concurrent relays overlap.
type recordingPublisher struct {
	mu    sync.Mutex
	sent  map[string]int
	errs  map[string]error
	delay time.Duration
}

func (p *recordingPublisher) Publish(_ context.Context, msg outbox.Message) error {
	time.Sleep(p.delay)
	p.mu.Lock()
	defer p.mu.Unlock()
	if err, ok := p.errs[msg.MessageID]; ok {
		return err
	}
	if p.sent == nil {
		p.sent = map[string]int{}
	}
	p.sent[msg.MessageID]++
	return nil
}

func (p *recordingPublisher) count(id string) int {
	p.mu.Lock()
	defer p.mu.Unlock()
	return p.sent[id]
}

func TestOutboxRelayAgainstPostgres(t *testing.T) {
	dsn := os.Getenv("CORE_DATABASE_URL")
	if dsn == "" {
		t.Skip("skipping outbox relay integration test: CORE_DATABASE_URL not set")
	}

	sqlDB, err := sql.Open("pgx", dsn)
	if err != nil {
		t.Fatalf("open DB: %v", err)
	}
	defer sqlDB.Close()

	gormDB, err := persistence.NewGORMDatabase(dsn)
	if err != nil {
		t.Fatalf("open gorm DB: %v", err)
	}
	uow := persistence.NewUnitOfWork(gormDB)

	// The relay takes every pending row, so start from an empty queue. This
	// database is only used by the test suite (the migration round-trip test
	// drops and recreates its schema).
	if _, err := sqlDB.Exec(`DELETE FROM core.outbox_events WHERE status = 'pending'`); err != nil {
		t.Fatalf("clear pending events: %v", err)
	}

	batch := uuid.New().String()[:8]
	seed := func(t *testing.T, n int, prefix string) []string {
		ids := make([]string, n)
		for i := range ids {
			ids[i] = fmt.Sprintf("%s-%s-%02d", prefix, batch, i)
			_, err := sqlDB.Exec(`
				INSERT INTO core.outbox_events (id, event_id, topic, routing_key, payload, status, created_at)
				VALUES ($1, $2, 'sf.events', 'classify.job.requested', $3::jsonb, 'pending', $4)`,
				uuid.New(), ids[i], fmt.Sprintf(`{"n":%d}`, i), time.Now().Add(time.Duration(i)*time.Millisecond))
			if err != nil {
				t.Fatalf("seed %s: %v", ids[i], err)
			}
		}
		return ids
	}
	status := func(t *testing.T, id string) (string, int, sql.NullString) {
		var st string
		var retries int
		var lastErr sql.NullString
		if err := sqlDB.QueryRow(`SELECT status, retry_count, last_error FROM core.outbox_events WHERE event_id = $1`, id).Scan(&st, &retries, &lastErr); err != nil {
			t.Fatalf("read %s: %v", id, err)
		}
		return st, retries, lastErr
	}

	t.Run("publishes and marks published", func(t *testing.T) {
		ids := seed(t, 5, "pub")
		pub := &recordingPublisher{}
		relay := outbox.NewRelay(uow, pub, outbox.Config{}, nil)

		n, err := relay.RelayOnce(context.Background())
		if err != nil || n != 5 {
			t.Fatalf("RelayOnce = %d, %v; want 5, nil", n, err)
		}
		for _, id := range ids {
			if st, _, _ := status(t, id); st != "published" {
				t.Errorf("%s status = %s, want published", id, st)
			}
			var publishedAt sql.NullTime
			if err := sqlDB.QueryRow(`SELECT published_at FROM core.outbox_events WHERE event_id = $1`, id).Scan(&publishedAt); err != nil || !publishedAt.Valid {
				t.Errorf("%s published_at not set (%v)", id, err)
			}
		}
	})

	t.Run("failure is counted then the event is failed", func(t *testing.T) {
		ids := seed(t, 1, "fail")
		pub := &recordingPublisher{errs: map[string]error{ids[0]: errors.New("nack")}}
		relay := outbox.NewRelay(uow, pub, outbox.Config{MaxRetries: 2}, nil)

		for i := 1; i <= 3; i++ {
			if _, err := relay.RelayOnce(context.Background()); err != nil {
				t.Fatalf("RelayOnce #%d: %v", i, err)
			}
		}
		st, retries, lastErr := status(t, ids[0])
		if st != "failed" || retries != 2 || lastErr.String != "nack" {
			t.Errorf("status=%s retries=%d last_error=%q; want failed, 2, nack (third pass must skip it)", st, retries, lastErr.String)
		}
	})

	t.Run("broker outage does not count against events", func(t *testing.T) {
		ids := seed(t, 2, "down")
		pub := &recordingPublisher{errs: map[string]error{ids[0]: outbox.ErrUnavailable}}
		relay := outbox.NewRelay(uow, pub, outbox.Config{}, nil)

		if _, err := relay.RelayOnce(context.Background()); !errors.Is(err, outbox.ErrUnavailable) {
			t.Fatalf("err = %v, want ErrUnavailable", err)
		}
		for _, id := range ids {
			if st, retries, _ := status(t, id); st != "pending" || retries != 0 {
				t.Errorf("%s status=%s retries=%d; want pending, 0", id, st, retries)
			}
		}
		// Clear them so later subtests start empty.
		if _, err := sqlDB.Exec(`DELETE FROM core.outbox_events WHERE status = 'pending'`); err != nil {
			t.Fatal(err)
		}
	})

	t.Run("two relays never publish the same row", func(t *testing.T) {
		ids := seed(t, 20, "race")
		pub := &recordingPublisher{delay: 20 * time.Millisecond}
		var wg sync.WaitGroup
		for range 2 {
			wg.Add(1)
			go func() {
				defer wg.Done()
				relay := outbox.NewRelay(uow, pub, outbox.Config{BatchSize: 10}, nil)
				for {
					n, err := relay.RelayOnce(context.Background())
					if err != nil {
						t.Errorf("RelayOnce: %v", err)
						return
					}
					if n == 0 {
						return
					}
				}
			}()
		}
		wg.Wait()
		for _, id := range ids {
			if got := pub.count(id); got != 1 {
				t.Errorf("%s published %d times, want exactly once", id, got)
			}
		}
	})

	t.Run("prune removes only old published rows", func(t *testing.T) {
		old := "prune-old-" + batch
		recent := "prune-recent-" + batch
		pending := "prune-pending-" + batch
		for _, row := range []struct {
			id, status string
			age        time.Duration
		}{{old, "published", 8 * 24 * time.Hour}, {recent, "published", time.Hour}, {pending, "pending", 8 * 24 * time.Hour}} {
			_, err := sqlDB.Exec(`
				INSERT INTO core.outbox_events (id, event_id, topic, routing_key, payload, status, created_at, published_at)
				VALUES ($1, $2, 'sf.events', 'k', '{}'::jsonb, $3, now() - $4::interval, CASE WHEN $3 = 'published' THEN now() - $4::interval END)`,
				uuid.New(), row.id, row.status, fmt.Sprintf("%d seconds", int(row.age.Seconds())))
			if err != nil {
				t.Fatalf("seed %s: %v", row.id, err)
			}
		}

		relay := outbox.NewRelay(uow, &recordingPublisher{}, outbox.Config{}, nil)
		removed, err := relay.Prune(context.Background())
		if err != nil || removed < 1 {
			t.Fatalf("Prune = %d, %v; want at least 1", removed, err)
		}

		exists := func(id string) bool {
			var n int
			if err := sqlDB.QueryRow(`SELECT count(*) FROM core.outbox_events WHERE event_id = $1`, id).Scan(&n); err != nil {
				t.Fatal(err)
			}
			return n == 1
		}
		if exists(old) {
			t.Error("old published row should be pruned")
		}
		if !exists(recent) {
			t.Error("recent published row must stay")
		}
		if !exists(pending) {
			t.Error("old pending row must never be pruned")
		}
	})
}

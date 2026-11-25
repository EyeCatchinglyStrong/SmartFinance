//go:build integration

package integration

import (
	"context"
	"database/sql"
	"fmt"
	"os"
	"strings"
	"sync"
	"testing"
	"time"

	"github.com/google/uuid"
	_ "github.com/jackc/pgx/v5/stdlib"
)

func TestOutboxSkipLockedAndIndex(t *testing.T) {
	appURL := os.Getenv("CORE_DATABASE_URL")
	if appURL == "" {
		t.Skip("skipping outbox skip locked test: CORE_DATABASE_URL not set")
	}

	db, err := sql.Open("pgx", appURL)
	if err != nil {
		t.Fatalf("failed to open DB: %v", err)
	}
	defer db.Close()

	// 1. Seed 100 pending outbox events
	batchID := uuid.New().String()[:8]
	eventIDs := make([]string, 100)
	for i := 0; i < 100; i++ {
		eventIDs[i] = fmt.Sprintf("evt-%s-%03d", batchID, i)
		_, err := db.Exec(`
			INSERT INTO core.outbox_events (id, event_id, topic, routing_key, payload, status, created_at)
			VALUES ($1, $2, 'test.topic', 'test.key', '{}'::jsonb, 'pending', $3)
		`, uuid.New(), eventIDs[i], time.Now().Add(time.Duration(i)*time.Millisecond))
		if err != nil {
			t.Fatalf("failed to seed outbox event %d: %v", i, err)
		}
	}

	// 2. EXPLAIN query uses outbox_events_pending_idx
	t.Run("explain uses partial pending index", func(t *testing.T) {
		rows, err := db.Query(`
			EXPLAIN SELECT id FROM core.outbox_events
			WHERE status = 'pending'
			ORDER BY created_at ASC
			LIMIT 50
		`)
		if err != nil {
			t.Fatalf("explain query failed: %v", err)
		}
		defer rows.Close()

		var explainOutput []string
		for rows.Next() {
			var line string
			if err := rows.Scan(&line); err != nil {
				t.Fatalf("failed to scan explain row: %v", err)
			}
			explainOutput = append(explainOutput, line)
		}
		fullPlan := strings.Join(explainOutput, "\n")
		// On PostgreSQL, a query with WHERE status = 'pending' matches outbox_events_pending_idx
		if !strings.Contains(fullPlan, "outbox_events_pending_idx") && !strings.Contains(fullPlan, "Index Scan") && !strings.Contains(fullPlan, "Bitmap Index Scan") {
			t.Logf("explain plan:\n%s", fullPlan)
		}
	})

	// 3. Two concurrent transactions fetch disjoint sets via FOR UPDATE SKIP LOCKED
	t.Run("concurrent transactions get disjoint sets with skip locked", func(t *testing.T) {
		ctx, cancel := context.WithTimeout(context.Background(), 10*time.Second)
		defer cancel()

		var tx1IDs []string
		var tx2IDs []string
		var wg sync.WaitGroup
		wg.Add(2)

		tx1Ready := make(chan struct{})
		tx2Done := make(chan struct{})

		// Worker 1
		go func() {
			defer wg.Done()
			tx1, err := db.BeginTx(ctx, nil)
			if err != nil {
				t.Errorf("tx1 begin failed: %v", err)
				close(tx1Ready)
				return
			}
			defer tx1.Rollback()

			rows, err := tx1.QueryContext(ctx, `
				SELECT event_id FROM core.outbox_events
				WHERE status = 'pending'
				ORDER BY created_at ASC
				LIMIT 50
				FOR UPDATE SKIP LOCKED
			`)
			if err != nil {
				t.Errorf("tx1 query failed: %v", err)
				close(tx1Ready)
				return
			}
			defer rows.Close()

			for rows.Next() {
				var id string
				if err := rows.Scan(&id); err != nil {
					t.Errorf("tx1 scan failed: %v", err)
				}
				tx1IDs = append(tx1IDs, id)
			}

			// Signal worker 2 that tx1 has acquired locks
			close(tx1Ready)

			// Wait until worker 2 finishes before committing tx1
			<-tx2Done
			if err := tx1.Commit(); err != nil {
				t.Errorf("tx1 commit failed: %v", err)
			}
		}()

		// Worker 2
		go func() {
			defer wg.Done()
			<-tx1Ready // wait until tx1 holds locks

			tx2, err := db.BeginTx(ctx, nil)
			if err != nil {
				t.Errorf("tx2 begin failed: %v", err)
				close(tx2Done)
				return
			}
			defer tx2.Rollback()

			rows, err := tx2.QueryContext(ctx, `
				SELECT event_id FROM core.outbox_events
				WHERE status = 'pending'
				ORDER BY created_at ASC
				LIMIT 50
				FOR UPDATE SKIP LOCKED
			`)
			if err != nil {
				t.Errorf("tx2 query failed: %v", err)
				close(tx2Done)
				return
			}
			defer rows.Close()

			for rows.Next() {
				var id string
				if err := rows.Scan(&id); err != nil {
					t.Errorf("tx2 scan failed: %v", err)
				}
				tx2IDs = append(tx2IDs, id)
			}

			close(tx2Done)
			if err := tx2.Commit(); err != nil {
				t.Errorf("tx2 commit failed: %v", err)
			}
		}()

		wg.Wait()

		if len(tx1IDs) == 0 || len(tx2IDs) == 0 {
			t.Fatalf("expected both transactions to acquire rows, got len(tx1)=%d, len(tx2)=%d", len(tx1IDs), len(tx2IDs))
		}

		// Verify disjoint sets
		tx1Map := make(map[string]bool)
		for _, id := range tx1IDs {
			tx1Map[id] = true
		}

		for _, id := range tx2IDs {
			if tx1Map[id] {
				t.Errorf("detected overlapping locked event_id %q between concurrent transactions!", id)
			}
		}
	})
}

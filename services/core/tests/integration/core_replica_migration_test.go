//go:build integration

package integration_test

import (
	"crypto/rand"
	"database/sql"
	"os"
	"testing"
	"time"

	"github.com/google/uuid"
	_ "github.com/jackc/pgx/v5/stdlib"
)

func TestMigration_CoreReplicaTablesAndView(t *testing.T) {
	dsn := os.Getenv("CORE_DATABASE_URL")
	if dsn == "" {
		t.Skip("skipping replica migration test: CORE_DATABASE_URL not set")
	}

	db, err := sql.Open("pgx", dsn)
	if err != nil {
		t.Fatalf("open db: %v", err)
	}
	defer db.Close()

	uid := uuid.New()
	devID := uuid.New()
	accID := uuid.New()
	txID := uuid.New()
	hmac := make([]byte, 32)
	_, _ = rand.Read(hmac)

	t.Cleanup(func() {
		_, _ = db.Exec(`DELETE FROM core.users WHERE id = $1`, uid)
	})

	if _, err := db.Exec(`INSERT INTO core.users (id, phone_hmac, role) VALUES ($1, $2, 'user')`, uid, hmac); err != nil {
		t.Fatalf("insert user: %v", err)
	}

	now := time.Now().UTC()
	var seq1, seq2 int64
	if err := db.QueryRow(`
		INSERT INTO core.replica_accounts (user_id, id, version, updated_at, device_id, kind)
		VALUES ($1, $2, 1, $3, $4, 'bank')
		RETURNING server_seq`, uid, accID, now, devID).Scan(&seq1); err != nil {
		t.Fatalf("insert replica_accounts: %v", err)
	}

	if err := db.QueryRow(`
		INSERT INTO core.replica_transactions (user_id, id, version, updated_at, device_id, account_id, occurred_at, amount_minor, currency, direction, type, status, source)
		VALUES ($1, $2, 1, $3, $4, $5, $3, 50000, 'IRR', 'outflow', 'expense', 'confirmed', 'manual')
		RETURNING server_seq`, uid, txID, now, devID, accID).Scan(&seq2); err != nil {
		t.Fatalf("insert replica_transactions: %v", err)
	}
	if seq2 <= seq1 {
		t.Fatalf("expected monotonic server_seq, got %d <= %d", seq2, seq1)
	}

	var viewCount int
	if err := db.QueryRow(`SELECT COUNT(*) FROM core.replica_changes WHERE user_id = $1 AND server_seq >= $2`, uid, seq1).Scan(&viewCount); err != nil {
		t.Fatalf("query replica_changes view: %v", err)
	}
	if viewCount != 2 {
		t.Fatalf("expected 2 rows in replica_changes view, got %d", viewCount)
	}
}

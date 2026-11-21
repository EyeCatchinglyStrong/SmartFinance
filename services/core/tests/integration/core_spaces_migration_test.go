//go:build integration

package integration_test

import (
	"crypto/rand"
	"database/sql"
	"os"
	"testing"

	"github.com/google/uuid"
	_ "github.com/jackc/pgx/v5/stdlib"
)

func TestMigration_CoreSpacesConstraints(t *testing.T) {
	dsn := os.Getenv("CORE_DATABASE_URL")
	if dsn == "" {
		t.Skip("skipping spaces migration test: CORE_DATABASE_URL not set")
	}

	db, err := sql.Open("pgx", dsn)
	if err != nil {
		t.Fatalf("open db: %v", err)
	}
	defer db.Close()

	// Seed a user and space
	uid1, uid2 := uuid.New(), uuid.New()
	hmac1, hmac2 := make([]byte, 32), make([]byte, 32)
	_, _ = rand.Read(hmac1)
	_, _ = rand.Read(hmac2)
	spaceID := uuid.New()
	m1, m2 := uuid.New(), uuid.New()

	t.Cleanup(func() {
		_, _ = db.Exec(`DELETE FROM core.spaces WHERE id = $1`, spaceID)
		_, _ = db.Exec(`DELETE FROM core.users WHERE id IN ($1, $2)`, uid1, uid2)
	})

	_, err = db.Exec(`INSERT INTO core.users (id, phone_hmac, role) VALUES ($1, $2, 'user'), ($3, $4, 'user')`, uid1, hmac1, uid2, hmac2)
	if err != nil {
		t.Fatalf("insert users: %v", err)
	}
	_, err = db.Exec(`INSERT INTO core.spaces (id, name_enc, dek_wrapped, kek_id, created_by) VALUES ($1, $2, $3, 'kek-1', $4)`,
		spaceID, []byte("enc"), []byte("dek"), uid1)
	if err != nil {
		t.Fatalf("insert space: %v", err)
	}

	// 1. Only one active owner per space
	_, err = db.Exec(`INSERT INTO core.space_members (id, space_id, user_id, role, kind) VALUES ($1, $2, $3, 'owner', 'user')`, m1, spaceID, uid1)
	if err != nil {
		t.Fatalf("insert owner 1: %v", err)
	}
	_, err = db.Exec(`INSERT INTO core.space_members (id, space_id, user_id, role, kind) VALUES ($1, $2, $3, 'owner', 'user')`, m2, spaceID, uid2)
	if err == nil {
		t.Fatal("expected second active owner insert to fail")
	}
	_, err = db.Exec(`INSERT INTO core.space_members (id, space_id, user_id, role, kind) VALUES ($1, $2, $3, 'member', 'user')`, m2, spaceID, uid2)
	if err != nil {
		t.Fatalf("insert member 2: %v", err)
	}

	// 2. Deferred trigger rejects mismatched shares sum on COMMIT
	expBad := uuid.New()
	txBad, err := db.Begin()
	if err != nil {
		t.Fatalf("begin txBad: %v", err)
	}
	_, err = txBad.Exec(`INSERT INTO core.space_expenses (id, space_id, paid_by_member_id, created_by_member_id, total_amount_minor, description_enc, split_type) VALUES ($1, $2, $3, $3, 1000, $4, 'exact')`,
		expBad, spaceID, m1, []byte("desc"))
	if err != nil {
		t.Fatalf("insert expense: %v", err)
	}
	_, err = txBad.Exec(`INSERT INTO core.space_expense_shares (expense_id, member_id, amount_minor) VALUES ($1, $2, 400), ($1, $3, 500)`, expBad, m1, m2)
	if err != nil {
		t.Fatalf("insert shares: %v", err)
	}
	if err := txBad.Commit(); err == nil {
		t.Fatal("expected deferred shares sum trigger to reject 400+500 != 1000 on commit")
	}

	// 3. Deferred trigger accepts exact shares sum on COMMIT
	expGood := uuid.New()
	txGood, err := db.Begin()
	if err != nil {
		t.Fatalf("begin txGood: %v", err)
	}
	_, err = txGood.Exec(`INSERT INTO core.space_expenses (id, space_id, paid_by_member_id, created_by_member_id, total_amount_minor, description_enc, split_type) VALUES ($1, $2, $3, $3, 1000, $4, 'equal')`,
		expGood, spaceID, m1, []byte("desc"))
	if err != nil {
		t.Fatalf("insert good expense: %v", err)
	}
	_, err = txGood.Exec(`INSERT INTO core.space_expense_shares (expense_id, member_id, amount_minor) VALUES ($1, $2, 500), ($1, $3, 500)`, expGood, m1, m2)
	if err != nil {
		t.Fatalf("insert good shares: %v", err)
	}
	if err := txGood.Commit(); err != nil {
		t.Fatalf("expected commit to succeed for 500+500=1000, got %v", err)
	}
}

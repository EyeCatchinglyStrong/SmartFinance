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

func TestMigration_CoreAdminRoleTrigger(t *testing.T) {
	dsn := os.Getenv("CORE_DATABASE_URL")
	if dsn == "" {
		t.Skip("skipping admin migration test: CORE_DATABASE_URL not set")
	}

	db, err := sql.Open("pgx", dsn)
	if err != nil {
		t.Fatalf("open db: %v", err)
	}
	defer db.Close()

	uidUser := uuid.New()
	uidAdmin := uuid.New()
	h1, h2 := make([]byte, 32), make([]byte, 32)
	_, _ = rand.Read(h1)
	_, _ = rand.Read(h2)

	t.Cleanup(func() {
		_, _ = db.Exec(`DELETE FROM core.users WHERE id IN ($1, $2)`, uidUser, uidAdmin)
	})

	if _, err := db.Exec(`INSERT INTO core.users (id, phone_hmac, role) VALUES ($1, $2, 'user'), ($3, $4, 'admin')`,
		uidUser, h1, uidAdmin, h2); err != nil {
		t.Fatalf("insert users: %v", err)
	}

	// Non-admin user must be rejected by trg_check_admin_user_role
	if _, err := db.Exec(`INSERT INTO core.admin_credentials (user_id, email, password_hash, totp_seed_enc) VALUES ($1, 'nonadmin@example.com', 'hash', $2)`,
		uidUser, []byte("seed")); err == nil {
		t.Fatal("expected trigger to reject non-admin user in admin_credentials")
	}

	// Admin user must succeed
	if _, err := db.Exec(`INSERT INTO core.admin_credentials (user_id, email, password_hash, totp_seed_enc, permissions) VALUES ($1, 'admin@example.com', 'hash', $2, ARRAY['catalog_publisher'])`,
		uidAdmin, []byte("seed")); err != nil {
		t.Fatalf("insert admin_credentials for admin user: %v", err)
	}
}

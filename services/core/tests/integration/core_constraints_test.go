//go:build integration

package integration

import (
	"crypto/rand"
	"database/sql"
	"net/url"
	"os"
	"testing"

	"github.com/google/uuid"
	_ "github.com/jackc/pgx/v5/stdlib"
)

func TestCoreConstraints(t *testing.T) {
	appURL := os.Getenv("CORE_DATABASE_URL")
	if appURL == "" {
		t.Skip("skipping core constraints test: CORE_DATABASE_URL not set")
	}

	db, err := sql.Open("pgx", appURL)
	if err != nil {
		t.Fatalf("failed to open DB: %v", err)
	}
	defer db.Close()

	t.Run("users phone_hmac uniqueness among non-deleted", func(t *testing.T) {
		hmac := make([]byte, 32)
		_, _ = rand.Read(hmac)

		id1 := uuid.New()
		id2 := uuid.New()
		id3 := uuid.New()
		t.Cleanup(func() {
			_, _ = db.Exec(`DELETE FROM core.users WHERE id IN ($1, $2, $3)`, id1, id2, id3)
		})

		// 1. Insert user 1
		_, err := db.Exec(`
			INSERT INTO core.users (id, phone_hmac, role, dek_wrapped, kek_id)
			VALUES ($1, $2, 'user', $3, 'kek-1')
		`, id1, hmac, []byte("dek1"))
		if err != nil {
			t.Fatalf("insert user 1 failed: %v", err)
		}

		// 2. Insert user 2 with same phone_hmac should fail
		_, err = db.Exec(`
			INSERT INTO core.users (id, phone_hmac, role, dek_wrapped, kek_id)
			VALUES ($1, $2, 'user', $3, 'kek-1')
		`, id2, hmac, []byte("dek2"))
		if err == nil {
			t.Error("expected duplicate active phone_hmac insert to fail, got nil")
		}

		// 3. Soft delete user 1
		_, err = db.Exec(`UPDATE core.users SET deleted_at = now() WHERE id = $1`, id1)
		if err != nil {
			t.Fatalf("soft-deleting user 1 failed: %v", err)
		}

		// 4. Insert user 3 with same phone_hmac now succeeds
		_, err = db.Exec(`
			INSERT INTO core.users (id, phone_hmac, role, dek_wrapped, kek_id)
			VALUES ($1, $2, 'user', $3, 'kek-1')
		`, id3, hmac, []byte("dek3"))
		if err != nil {
			t.Errorf("insert user 3 after soft-deleting user 1 failed: %v", err)
		}
	})

	t.Run("users role check constraint", func(t *testing.T) {
		hmac := make([]byte, 32)
		_, _ = rand.Read(hmac)
		id := uuid.New()

		_, err := db.Exec(`
			INSERT INTO core.users (id, phone_hmac, role, dek_wrapped, kek_id)
			VALUES ($1, $2, 'superuser_invalid', $3, 'kek-1')
		`, id, hmac, []byte("dek"))
		if err == nil {
			t.Error("expected check constraint violation on invalid role, got nil")
		}
	})

	t.Run("template_bundles immutability trigger", func(t *testing.T) {
		testVer := 99999
		_, err := db.Exec(`
			INSERT INTO core.taxonomy_versions (version, published_at, id_mapping)
			VALUES ($1, now(), '[]'::jsonb)
			ON CONFLICT (version) DO NOTHING
		`, testVer)
		if err != nil {
			t.Fatalf("failed to insert taxonomy version: %v", err)
		}

		// Insert bundle
		_, err = db.Exec(`
			INSERT INTO core.template_bundles (version, taxonomy_version, bundle, signature, key_id)
			VALUES ($1, $2, '{"templates":[]}'::jsonb, $3, 'key-1')
		`, testVer, testVer, []byte("sig"))
		if err != nil {
			t.Fatalf("insert template bundle failed: %v", err)
		}

		// Update bundle must fail due to trigger / revoked UPDATE privilege
		_, err = db.Exec(`
			UPDATE core.template_bundles SET key_id = 'new-key' WHERE version = $1
		`, testVer)
		if err == nil {
			t.Error("expected error when updating template_bundles, got nil")
		}

		// Delete bundle must fail due to revoked DELETE privilege on sf_core_app
		_, err = db.Exec(`
			DELETE FROM core.template_bundles WHERE version = $1
		`, testVer)
		if err == nil {
			t.Error("expected privilege error when deleting template_bundles, got nil")
		}
	})

	t.Run("audit_log append-only privileges", func(t *testing.T) {
		// App role sf_core_app can INSERT, but cannot UPDATE or DELETE
		var id int64
		err := db.QueryRow(`
			INSERT INTO core.audit_log (action, meta)
			VALUES ('test_action', '{"k":"v"}'::jsonb)
			RETURNING id
		`).Scan(&id)
		if err != nil {
			t.Fatalf("insert into audit_log failed: %v", err)
		}

		// If connected as sf_core_app, UPDATE/DELETE should be permission denied
		u, err := url.Parse(appURL)
		if err == nil && u.User != nil && u.User.Username() == "sf_core_app" {
			_, err = db.Exec(`UPDATE core.audit_log SET action = 'tampered' WHERE id = $1`, id)
			if err == nil {
				t.Error("expected UPDATE on audit_log to be denied for sf_core_app, got nil")
			}

			_, err = db.Exec(`DELETE FROM core.audit_log WHERE id = $1`, id)
			if err == nil {
				t.Error("expected DELETE on audit_log to be denied for sf_core_app, got nil")
			}
		}
	})

	t.Run("processed_events composite primary key conflict", func(t *testing.T) {
		eventID := uuid.New().String()
		consumer := "test-consumer"

		_, err := db.Exec(`
			INSERT INTO core.processed_events (event_id, consumer)
			VALUES ($1, $2)
		`, eventID, consumer)
		if err != nil {
			t.Fatalf("insert into processed_events failed: %v", err)
		}

		// Duplicate insert must fail with PK conflict
		_, err = db.Exec(`
			INSERT INTO core.processed_events (event_id, consumer)
			VALUES ($1, $2)
		`, eventID, consumer)
		if err == nil {
			t.Error("expected duplicate processed_event to fail with PK conflict, got nil")
		}
	})
}

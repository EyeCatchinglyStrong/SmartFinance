//go:build integration

package integration

import (
	"database/sql"
	"os"
	"testing"

	_ "github.com/jackc/pgx/v5/stdlib"
)

func TestSchemaIsolation(t *testing.T) {
	appURL := os.Getenv("CORE_DATABASE_URL")
	if appURL == "" {
		t.Skip("skipping schema isolation integration test: CORE_DATABASE_URL not set")
	}

	db, err := sql.Open("pgx", appURL)
	if err != nil {
		t.Fatalf("failed to open DB: %v", err)
	}
	defer db.Close()

	// 1. SELECT on a table in ai schema should fail with permission denied (INV-5, FR-018)
	t.Run("sf_core_app cannot select ai schema", func(t *testing.T) {
		_, err := db.Exec("SELECT * FROM ai.some_table LIMIT 1;")
		if err == nil {
			t.Error("expected error accessing ai schema, got nil")
		}
	})

	// 2. CREATE TABLE in public should fail
	t.Run("cannot create table in public schema", func(t *testing.T) {
		_, err := db.Exec("CREATE TABLE public.forbidden_test (id int);")
		if err == nil {
			t.Error("expected error creating table in public, got nil")
		}
	})

	// 3. sf_core_app (runtime role) cannot CREATE TABLE in core (DML only, not DDL)
	t.Run("sf_core_app cannot execute DDL in core schema", func(t *testing.T) {
		_, err := db.Exec("CREATE TABLE core.forbidden_ddl_test (id int);")
		if err == nil {
			t.Error("expected error creating table with sf_core_app, got nil")
		}
	})
}

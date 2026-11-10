//go:build integration

package integration

import (
	"database/sql"
	"os"
	"regexp"
	"strings"
	"testing"

	_ "github.com/jackc/pgx/v5/stdlib"
)

func TestSchemaPrivacyAndMoneyTypes(t *testing.T) {
	dbURL := os.Getenv("CORE_DATABASE_URL")
	if dbURL == "" {
		t.Skip("skipping schema privacy test: CORE_DATABASE_URL not set")
	}

	db, err := sql.Open("pgx", dbURL)
	if err != nil {
		t.Fatalf("failed to open DB: %v", err)
	}
	defer db.Close()

	rows, err := db.Query(`
		SELECT table_schema, table_name, column_name, data_type
		FROM information_schema.columns
		WHERE table_schema IN ('core', 'ai')
		ORDER BY table_schema, table_name, ordinal_position;
	`)
	if err != nil {
		t.Fatalf("failed to query information_schema.columns: %v", err)
	}
	defer rows.Close()

	forbiddenRegex := regexp.MustCompile(`(?i)(^|_)(body|sms|pan|card_number|iban|address|phone)($|_)`)
	whitelist := map[string]bool{
		"phone_hmac": true,
		"phone_enc":  true,
	}

	type columnInfo struct {
		schema   string
		table    string
		column   string
		dataType string
	}

	var columns []columnInfo
	for rows.Next() {
		var c columnInfo
		if err := rows.Scan(&c.schema, &c.table, &c.column, &c.dataType); err != nil {
			t.Fatalf("failed to scan column row: %v", err)
		}
		columns = append(columns, c)
	}

	t.Run("privacy scan forbidden column names", func(t *testing.T) {
		for _, col := range columns {
			colName := strings.ToLower(col.column)
			if forbiddenRegex.MatchString(colName) {
				if !whitelist[colName] {
					t.Errorf("privacy violation: forbidden column %q found in %s.%s (FR-060, INV-2)",
						col.column, col.schema, col.table)
				}
			}
		}
	})

	t.Run("money columns must be bigint", func(t *testing.T) {
		for _, col := range columns {
			colName := strings.ToLower(col.column)
			if strings.HasSuffix(colName, "_minor") || strings.HasSuffix(colName, "_cents") {
				if col.dataType != "bigint" {
					t.Errorf("money type violation: column %s.%s.%s has type %q, expected bigint (FR-061, INV-7)",
						col.schema, col.table, col.column, col.dataType)
				}
			}
		}
	})
}

//go:build integration

package integration_test

import (
	"context"
	"crypto/rand"
	"database/sql"
	"os"
	"testing"

	"github.com/google/uuid"
	_ "github.com/jackc/pgx/v5/stdlib"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/entities"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/enums"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/persistence"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/persistence/repository/postgres"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/uuidv7"
)

func TestMigration_CoreUserKeysAndSoftDeleteShred(t *testing.T) {
	dsn := os.Getenv("CORE_DATABASE_URL")
	if dsn == "" {
		t.Skip("skipping migration integration test: CORE_DATABASE_URL not set")
	}

	db, err := sql.Open("pgx", dsn)
	if err != nil {
		t.Fatalf("failed to open db: %v", err)
	}
	defer db.Close()

	// 1. Verify core.user_keys table exists and core.users no longer has dek_wrapped/kek_id.
	var exists bool
	if err := db.QueryRow(`
		SELECT EXISTS (
			SELECT 1 FROM information_schema.tables
			WHERE table_schema = 'core' AND table_name = 'user_keys'
		)
	`).Scan(&exists); err != nil || !exists {
		t.Fatalf("expected core.user_keys table to exist (err=%v, exists=%v)", err, exists)
	}

	var legacyCols int
	if err := db.QueryRow(`
		SELECT count(*) FROM information_schema.columns
		WHERE table_schema = 'core' AND table_name = 'users' AND column_name IN ('dek_wrapped', 'kek_id')
	`).Scan(&legacyCols); err != nil || legacyCols != 0 {
		t.Fatalf("expected dek_wrapped/kek_id dropped from core.users, got count=%d err=%v", legacyCols, err)
	}

	// 2. Verify UserRepository writes DEK to core.user_keys and SoftDelete shreds it.
	gormDB, err := persistence.NewGORMDatabase(dsn)
	if err != nil {
		t.Fatalf("failed to connect gorm: %v", err)
	}
	repo := postgres.NewUserRepository(gormDB)

	hmac := make([]byte, 32)
	_, _ = rand.Read(hmac)
	uid := uuidv7.New()
	t.Cleanup(func() {
		_, _ = db.Exec(`DELETE FROM core.users WHERE id = $1`, uuid.UUID(uid))
	})

	ctx := context.Background()
	err = repo.Create(ctx, &entities.User{
		ID:         uid,
		PhoneHMAC:  hmac,
		PhoneEnc:   []byte("enc-phone"),
		Role:       enums.UserRoleUser,
		DEKWrapped: []byte("wrapped-dek"),
		KEKID:      "kek-v1",
	})
	if err != nil {
		t.Fatalf("Create user failed: %v", err)
	}

	got, err := repo.GetByID(ctx, uid)
	if err != nil {
		t.Fatalf("GetByID failed: %v", err)
	}
	if string(got.DEKWrapped) != "wrapped-dek" || got.KEKID != "kek-v1" {
		t.Fatalf("expected DEK from core.user_keys, got %q / %q", got.DEKWrapped, got.KEKID)
	}

	if err := repo.SoftDelete(ctx, uid); err != nil {
		t.Fatalf("SoftDelete failed: %v", err)
	}

	var keyCount int
	if err := db.QueryRow(`SELECT count(*) FROM core.user_keys WHERE user_id = $1`, uuid.UUID(uid)).Scan(&keyCount); err != nil {
		t.Fatalf("query user_keys failed: %v", err)
	}
	if keyCount != 0 {
		t.Fatalf("expected core.user_keys row deleted on SoftDelete, got %d", keyCount)
	}
}

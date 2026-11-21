package postgres

import (
	"context"
	"crypto/rand"
	"errors"
	"fmt"
	"os"
	"testing"
	"time"

	"github.com/google/uuid"
	gormpg "gorm.io/driver/postgres"
	"gorm.io/gorm"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/entities"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/enums"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports/postgres"
)

func getTestDB(t *testing.T) *gorm.DB {
	t.Helper()
	dbURL := os.Getenv("CORE_DATABASE_URL")
	if dbURL == "" {
		t.Skip("skipping repository integration tests: CORE_DATABASE_URL not set")
	}

	db, err := gorm.Open(gormpg.Open(dbURL), &gorm.Config{})
	if err != nil {
		t.Fatalf("failed to open GORM DB: %v", err)
	}
	return db
}

func TestRepositories_All(t *testing.T) {
	db := getTestDB(t)
	ctx := context.Background()

	// 1. UserRepository
	t.Run("UserRepository_CRUD", func(t *testing.T) {
		repo := NewUserRepository(db)
		hmac := make([]byte, 32)
		_, _ = rand.Read(hmac)

		user := &entities.User{
			PhoneHMAC:  hmac,
			Role:       enums.UserRoleUser,
			DEKWrapped: []byte("dek"),
			KEKID:      "kek-1",
		}

		if err := repo.Create(ctx, user); err != nil {
			t.Fatalf("failed to create user: %v", err)
		}
		t.Cleanup(func() {
			_ = db.Exec(`DELETE FROM core.users WHERE id = ?`, user.ID.ToGoogleUUID()).Error
		})

		fetched, err := repo.GetByID(ctx, user.ID)
		if err != nil {
			t.Fatalf("failed to get user by ID: %v", err)
		}
		if fetched.Role != enums.UserRoleUser {
			t.Errorf("expected role user, got %s", fetched.Role)
		}

		byHMAC, err := repo.GetByPhoneHMAC(ctx, hmac)
		if err != nil || byHMAC.ID != user.ID {
			t.Fatalf("failed to get user by phone HMAC: %v", err)
		}

		user.Role = enums.UserRoleAdmin
		if err := repo.Update(ctx, user); err != nil {
			t.Fatalf("failed to update user: %v", err)
		}

		if err := repo.SoftDelete(ctx, user.ID); err != nil {
			t.Fatalf("failed to soft delete user: %v", err)
		}
		if _, err := repo.GetByID(ctx, user.ID); !errors.Is(err, postgres.ErrNotFound) {
			t.Errorf("expected postgres.ErrNotFound after SoftDelete, got %v", err)
		}
	})

	// 2. DeviceRepository
	t.Run("DeviceRepository_CRUD", func(t *testing.T) {
		repo := NewDeviceRepository(db)
		pubKey := make([]byte, 32)
		_, _ = rand.Read(pubKey)
		platform := "android"

		dev := &entities.Device{
			PublicKey:  pubKey,
			Platform:   &platform,
			AppVersion: "1.0.0",
		}

		if err := repo.Create(ctx, dev); err != nil {
			t.Fatalf("failed to create device: %v", err)
		}
		t.Cleanup(func() {
			_ = db.Exec(`DELETE FROM core.devices WHERE id = ?`, dev.ID.ToGoogleUUID()).Error
		})

		fetched, err := repo.GetByID(ctx, dev.ID)
		if err != nil || fetched.AppVersion != "1.0.0" {
			t.Fatalf("failed to get device: %v", err)
		}

		byPub, err := repo.GetByPublicKey(ctx, pubKey)
		if err != nil || byPub.ID != dev.ID {
			t.Fatalf("failed to get device by public key: %v", err)
		}

		if err := repo.UpdateLastSeen(ctx, dev.ID); err != nil {
			t.Fatalf("failed to update last seen: %v", err)
		}

		if err := repo.Revoke(ctx, dev.ID); err != nil {
			t.Fatalf("failed to revoke device: %v", err)
		}
	})

	// 3. AuditLogRepository
	t.Run("AuditLogRepository_AppendAndList", func(t *testing.T) {
		repo := NewAuditLogRepository(db)
		entry := &entities.AuditEntry{
			ActorType: enums.ActorTypeSystem,
			Action:    "test_append",
			Meta:      []byte(`{"key":"val"}`),
		}

		if err := repo.Append(ctx, entry); err != nil {
			t.Fatalf("failed to append audit entry: %v", err)
		}

		list, err := repo.List(ctx, 10, 0)
		if err != nil || len(list) == 0 {
			t.Fatalf("failed to list audit entries: %v", err)
		}
	})

	// 4. TaxonomyRepository
	t.Run("TaxonomyRepository_CRUD", func(t *testing.T) {
		repo := NewTaxonomyRepository(db)
		verNum := int(time.Now().UnixNano()%1000000) + 10000
		catID := fmt.Sprintf("test.cat.%d", verNum)

		ver := &entities.TaxonomyVersion{
			Version:     verNum,
			PublishedAt: time.Now(),
		}
		if err := repo.CreateVersion(ctx, ver); err != nil {
			t.Fatalf("failed to create version: %v", err)
		}

		cat := &entities.TaxonomyCategory{
			ID:              catID,
			TaxonomyVersion: verNum,
			LabelFA:         "تست",
			LabelEN:         "Test",
			Icon:            "test_icon",
			ColorToken:      "stamp-teal",
			Kind:            enums.CategoryKindExpense,
			SortOrder:       1,
			IsActive:        1,
		}
		if err := repo.CreateCategory(ctx, cat); err != nil {
			t.Fatalf("failed to create category: %v", err)
		}

		latest, err := repo.GetLatestVersion(ctx)
		if err != nil {
			t.Fatalf("failed to get latest version: %v", err)
		}
		if latest.Version < 1 {
			t.Errorf("expected version >= 1")
		}

		cats, err := repo.GetCategoriesByVersion(ctx, verNum)
		if err != nil {
			t.Fatalf("failed to get categories: %v", err)
		}
		if len(cats) == 0 {
			t.Errorf("expected categories for version %d", verNum)
		}
	})

	// 5. TemplateBundleRepository
	t.Run("TemplateBundleRepository_CRUD", func(t *testing.T) {
		repo := NewTemplateBundleRepository(db)
		testVer := int(time.Now().UnixNano()%1000000) + 20000
		// Ensure taxonomy version exists
		_ = NewTaxonomyRepository(db).CreateVersion(ctx, &entities.TaxonomyVersion{
			Version:     testVer,
			PublishedAt: time.Now(),
		})

		bundle := &entities.TemplateBundle{
			Version:         testVer,
			TaxonomyVersion: testVer,
			Bundle:          []byte(`{"rules":[]}`),
			Signature:       []byte("sig"),
			KeyID:           "key-1",
			PublishedAt:     time.Now(),
		}

		if err := repo.Create(ctx, bundle); err != nil {
			t.Fatalf("failed to create bundle: %v", err)
		}

		fetched, err := repo.GetByVersion(ctx, testVer)
		if err != nil || fetched.KeyID != "key-1" {
			t.Fatalf("failed to get bundle by version: %v", err)
		}

		latest, err := repo.GetLatest(ctx)
		if err != nil {
			t.Fatalf("failed to get latest bundle: %v", err)
		}
		if latest.Version < testVer {
			t.Errorf("expected latest version >= %d", testVer)
		}
	})

	// 6. OutboxRepository
	t.Run("OutboxRepository_CRUD", func(t *testing.T) {
		repo := NewOutboxRepository(db)
		evtID := fmt.Sprintf("evt-%s", uuid.New().String())
		evt := &entities.OutboxEvent{
			EventID:    evtID,
			Topic:      "tx.created",
			RoutingKey: "key.1",
			Payload:    []byte(`{"amount":100}`),
			Status:     enums.OutboxStatusPending,
		}

		if err := repo.Create(ctx, evt); err != nil {
			t.Fatalf("failed to create outbox event: %v", err)
		}
		t.Cleanup(func() {
			_ = db.Exec(`DELETE FROM core.outbox_events WHERE event_id = ?`, evtID).Error
		})

		locked, err := repo.LockPending(ctx, 5)
		if err != nil {
			t.Fatalf("failed to lock pending: %v", err)
		}
		if len(locked) == 0 {
			t.Errorf("expected at least 1 pending event")
		}

		if err := repo.UpdateStatus(ctx, evtID, enums.OutboxStatusPublished, nil); err != nil {
			t.Fatalf("failed to update status: %v", err)
		}
	})

	// 7. ProcessedEventRepository
	t.Run("ProcessedEventRepository_CRUD", func(t *testing.T) {
		repo := NewProcessedEventRepository(db)
		evtID := uuid.New().String()
		consumer := "test-cons"

		exists, err := repo.Exists(ctx, evtID, consumer)
		if err != nil || exists {
			t.Errorf("expected event to not exist initially")
		}

		if err := repo.Record(ctx, evtID, consumer); err != nil {
			t.Fatalf("failed to record processed event: %v", err)
		}
		t.Cleanup(func() {
			_ = db.Exec(`DELETE FROM core.processed_events WHERE event_id = ? AND consumer = ?`, evtID, consumer).Error
		})

		exists, err = repo.Exists(ctx, evtID, consumer)
		if err != nil || !exists {
			t.Errorf("expected event to exist after recording")
		}
	})
}

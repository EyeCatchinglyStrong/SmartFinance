//go:build integration

package integration_test

import (
	"context"
	"crypto/rand"
	"database/sql"
	"errors"
	"os"
	"sync"
	"sync/atomic"
	"testing"
	"time"

	gormpg "gorm.io/driver/postgres"
	"gorm.io/gorm"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/entities"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/enums"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports/postgres"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/persistence"
	pgrepo "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/persistence/repository/postgres"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/uuidv7"
)

func TestConcurrency_SyncPushesAndSettlementConfirmations(t *testing.T) {
	dsn := os.Getenv("CORE_DATABASE_URL")
	if dsn == "" {
		t.Skip("skipping concurrency test: CORE_DATABASE_URL not set")
	}
	db, err := gorm.Open(gormpg.Open(dsn), &gorm.Config{})
	if err != nil {
		t.Fatalf("open gorm: %v", err)
	}
	ctx := context.Background()
	uow := persistence.NewUnitOfWork(db)
	userRepo := pgrepo.NewUserRepository(db)
	repRepo := pgrepo.NewReplicaRepository(db)
	spaceRepo := pgrepo.NewSpaceRepository(db)

	hmac := make([]byte, 32)
	_, _ = rand.Read(hmac)
	u := &entities.User{PhoneHMAC: hmac, Role: enums.UserRoleUser, DEKWrapped: []byte("dek"), KEKID: "kek-1"}
	if err := userRepo.Create(ctx, u); err != nil {
		t.Fatalf("create user: %v", err)
	}
	t.Cleanup(func() {
		_ = db.Exec(`DELETE FROM core.users WHERE id = ?`, u.ID.ToGoogleUUID()).Error
	})

	// 1. Competing sync pushes for one record across 1,000 iterations (20 workers x 50)
	recID := uuidv7.New()
	baseTime := time.Now().UTC().Truncate(time.Microsecond)
	if _, _, err := repRepo.UpsertRecord(ctx, &postgres.ReplicaRecord{
		Table:     "accounts",
		UserID:    u.ID,
		ID:        recID,
		Version:   0,
		UpdatedAt: baseTime,
		DeviceID:  uuidv7.New(),
		Plaintext: map[string]any{"kind": "bank"},
	}); err != nil {
		t.Fatalf("seed replica record: %v", err)
	}

	const totalPushes = 1000
	var wg sync.WaitGroup
	var errCount atomic.Int64
	for w := 0; w < 20; w++ {
		wg.Add(1)
		go func(worker int) {
			defer wg.Done()
			devID := uuidv7.New()
			for k := 0; k < 50; k++ {
				ver := worker*50 + k + 1
				_, _, err := repRepo.UpsertRecord(ctx, &postgres.ReplicaRecord{
					Table:     "accounts",
					UserID:    u.ID,
					ID:        recID,
					Version:   ver,
					UpdatedAt: baseTime.Add(time.Duration(ver) * time.Millisecond),
					DeviceID:  devID,
					Plaintext: map[string]any{"kind": "bank"},
				})
				if err != nil {
					errCount.Add(1)
				}
			}
		}(w)
	}
	wg.Wait()
	if errCount.Load() != 0 {
		t.Fatalf("expected 0 errors across %d competing sync pushes, got %d", totalPushes, errCount.Load())
	}

	var maxVer int
	if err := db.Raw(`SELECT version FROM core.replica_accounts WHERE user_id = ? AND id = ?`, u.ID.ToGoogleUUID(), recID.ToGoogleUUID()).Row().Scan(&maxVer); err != nil {
		t.Fatalf("query final version: %v", err)
	}
	if maxVer != totalPushes {
		t.Fatalf("lost update: expected final version %d, got %d", totalPushes, maxVer)
	}

	// 2. Competing settlement confirmations: exactly 1 state transition from pending -> confirmed
	sp := &entities.Space{NameEnc: []byte("n"), DEKWrapped: []byte("d"), KEKID: "k", Currency: "IRR", CreatedBy: &u.ID}
	owner := &entities.SpaceMember{UserID: &u.ID, NicknameEnc: []byte("o"), Role: entities.SpaceRoleOwner, Kind: entities.SpaceMemberKindUser}
	if err := spaceRepo.CreateSpace(ctx, sp, owner); err != nil {
		t.Fatalf("CreateSpace: %v", err)
	}
	t.Cleanup(func() {
		_ = db.Exec(`DELETE FROM core.spaces WHERE id = ?`, sp.ID.ToGoogleUUID()).Error
	})
	ph := &entities.SpaceMember{SpaceID: sp.ID, NicknameEnc: []byte("p"), Role: entities.SpaceRoleMember, Kind: entities.SpaceMemberKindPlaceholder}
	if err := spaceRepo.AddMember(ctx, ph); err != nil {
		t.Fatalf("AddMember: %v", err)
	}
	st := &entities.Settlement{
		SpaceID:           sp.ID,
		FromMemberID:      ph.ID,
		ToMemberID:        owner.ID,
		AmountMinor:       10000,
		Currency:          "IRR",
		CreatedByMemberID: owner.ID,
	}
	if err := spaceRepo.CreateSettlement(ctx, st); err != nil {
		t.Fatalf("CreateSettlement: %v", err)
	}

	var confirmedCount atomic.Int64
	for i := 0; i < 20; i++ {
		wg.Add(1)
		go func() {
			defer wg.Done()
			err := persistence.RunInTx(ctx, uow, persistence.TxOptions{Isolation: sql.LevelSerializable, MaxRetries: 8}, func(f ports.RepositoryFactory) error {
				_, err := f.Spaces().ConfirmSettlement(ctx, sp.ID, st.ID, time.Now().UTC())
				return err
			})
			if err == nil {
				confirmedCount.Add(1)
			} else if !errors.Is(err, postgres.ErrNotFound) {
				t.Errorf("unexpected error on competing confirm: %v", err)
			}
		}()
	}
	wg.Wait()
	if confirmedCount.Load() != 1 {
		t.Fatalf("expected exactly 1 confirmation transition, got %d", confirmedCount.Load())
	}
}

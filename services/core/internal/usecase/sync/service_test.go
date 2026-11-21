package sync

import (
	"bytes"
	"context"
	"errors"
	"testing"
	"time"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports/postgres"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/uuidv7"
)

type memReplicaRepo struct {
	seq     int64
	records map[string]*postgres.ReplicaRecord
	rollups map[string]int64
}

func newMemReplicaRepo() *memReplicaRepo {
	return &memReplicaRepo{
		records: make(map[string]*postgres.ReplicaRecord),
		rollups: make(map[string]int64),
	}
}

func (m *memReplicaRepo) UpsertRecord(_ context.Context, rec *postgres.ReplicaRecord) (postgres.UpsertOutcome, int64, error) {
	key := rec.UserID.String() + "|" + rec.Table + "|" + rec.ID.String()
	m.seq++
	m.records[key] = rec
	return postgres.UpsertApplied, m.seq, nil
}

func (m *memReplicaRepo) PullChanges(_ context.Context, userID uuidv7.UUID, afterSeq int64, limit int) ([]postgres.ReplicaChange, bool, error) {
	var out []postgres.ReplicaChange
	var i int64
	for _, rec := range m.records {
		if rec.UserID != userID {
			continue
		}
		i++
		if i > afterSeq {
			out = append(out, postgres.ReplicaChange{
				TableName: rec.Table,
				UserID:    rec.UserID,
				ID:        rec.ID,
				Version:   rec.Version,
				UpdatedAt: rec.UpdatedAt,
				DeviceID:  rec.DeviceID,
				DeletedAt: rec.DeletedAt,
				ServerSeq: i,
			})
		}
	}
	if limit > 0 && len(out) > limit {
		return out[:limit], true, nil
	}
	return out, false, nil
}

func (m *memReplicaRepo) TouchSyncDevice(_ context.Context, _, _ uuidv7.UUID, _, _ *time.Time) error {
	return nil
}

func (m *memReplicaRepo) GetSyncStatus(_ context.Context, userID uuidv7.UUID) (*postgres.SyncStatus, error) {
	var c int64
	for _, rec := range m.records {
		if rec.UserID == userID && rec.DeletedAt == nil {
			c++
		}
	}
	return &postgres.SyncStatus{RecordCount: c, ActiveDevices: 1}, nil
}

func (m *memReplicaRepo) ApplyRollupDelta(_ context.Context, userID uuidv7.UUID, periodYM int, categoryID, direction string, deltaMinor int64, _ int) error {
	k := userID.String() + "|" + categoryID + "|" + direction
	_ = periodYM
	m.rollups[k] += deltaMinor
	return nil
}

func (m *memReplicaRepo) RecomputeMonthlyRollups(_ context.Context, _ uuidv7.UUID) ([]postgres.MonthlyRollup, error) {
	return nil, nil
}

func (m *memReplicaRepo) DeleteAllForUser(_ context.Context, userID uuidv7.UUID) error {
	for k, rec := range m.records {
		if rec.UserID == userID {
			delete(m.records, k)
		}
	}
	return nil
}

type stubCipher struct{}

func (stubCipher) Encrypt(_ []byte, userID, table, id, field string, plaintext []byte) ([]byte, error) {
	return append([]byte("ENC:"+userID+"|"+table+"|"+id+"|"+field+":"), bytes.Repeat([]byte("*"), len(plaintext))...), nil
}

func (stubCipher) Decrypt(_ []byte, _, _, _, _ string, ciphertext []byte) ([]byte, error) {
	return ciphertext, nil
}

type stubDEK struct{}

func (stubDEK) UnwrapUserDEK(_ context.Context, _ uuidv7.UUID) ([]byte, error) {
	return make([]byte, 32), nil
}

func TestToJalaliYM(t *testing.T) {
	// 2026-03-21 UTC is 1405-01-01 in Asia/Tehran
	ym := ToJalaliYM(time.Date(2026, 3, 21, 12, 0, 0, 0, time.UTC))
	if ym != 140501 {
		t.Fatalf("expected 140501, got %d", ym)
	}
}

func TestSyncService_PushPullStatusDeleteAndLeakScan(t *testing.T) {
	ctx := context.Background()
	repo := newMemReplicaRepo()
	svc := NewService(repo, nil, stubCipher{}, stubDEK{})
	now := time.Now().UTC()
	svc.nowFn = func() time.Time { return now }

	uid := uuidv7.New()
	otherUID := uuidv7.New()
	devID := uuidv7.New()
	txID := uuidv7.New()

	// Guest forbidden
	if _, err := svc.Push(ctx, uid, devID, true, nil); !errors.Is(err, ErrGuestForbidden) {
		t.Fatalf("expected ErrGuestForbidden, got %v", err)
	}

	// Push 1 encrypted transaction
	res, err := svc.Push(ctx, uid, devID, false, []PushItem{{
		Table:     "transactions",
		ID:        txID,
		Version:   1,
		UpdatedAt: now,
		DeviceID:  devID,
		Payload: map[string]any{
			"account_id":    uuidv7.New().String(),
			"occurred_at":   now,
			"amount_minor":  int64(2840000),
			"currency":      "IRR",
			"direction":     "outflow",
			"type":          "expense",
			"category_id":   "food",
			"status":        "confirmed",
			"source":        "manual",
			"merchant_name": "اسنپ‌فود محرمانه",
			"note":          "یادداشت تستی",
		},
	}})
	if err != nil || res.Applied != 1 {
		t.Fatalf("Push failed: res=%+v err=%v", res, err)
	}

	// Leak scan: synthetic markers must NOT appear in stored Encrypted bytes
	for _, rec := range repo.records {
		for _, ct := range rec.Encrypted {
			if bytes.Contains(ct, []byte("اسنپ‌فود")) || bytes.Contains(ct, []byte("یادداشت")) {
				t.Fatal("plaintext leaked into encrypted column")
			}
		}
	}

	// Pull for other user returns 0 rows
	otherPull, err := svc.Pull(ctx, otherUID, devID, false, 0, 50)
	if err != nil || len(otherPull.Changes) != 0 {
		t.Fatalf("expected 0 changes for other user, got %+v err=%v", otherPull, err)
	}

	// Status + OnUserDeleted
	st, err := svc.Status(ctx, uid, false)
	if err != nil || st.RecordCount != 1 {
		t.Fatalf("Status: %+v err=%v", st, err)
	}
	if err := svc.OnUserDeleted(ctx, uid); err != nil {
		t.Fatalf("OnUserDeleted: %v", err)
	}
	stAfter, _ := svc.Status(ctx, uid, false)
	if stAfter.RecordCount != 0 {
		t.Fatalf("expected 0 records after OnUserDeleted, got %d", stAfter.RecordCount)
	}
}

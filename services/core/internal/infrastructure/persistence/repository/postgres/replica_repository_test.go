package postgres

import (
	"context"
	"crypto/rand"
	"encoding/json"
	"os"
	"path/filepath"
	"testing"
	"time"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/entities"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/enums"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports/postgres"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/uuidv7"
)

type lwwVec struct {
	Name    string `json:"name"`
	Current struct {
		UpdatedAt time.Time `json:"updated_at"`
		Version   int       `json:"version"`
		DeviceID  string    `json:"device_id"`
		Deleted   bool      `json:"deleted"`
	} `json:"current"`
	Incoming struct {
		UpdatedAt time.Time `json:"updated_at"`
		Version   int       `json:"version"`
		DeviceID  string    `json:"device_id"`
		Deleted   bool      `json:"deleted"`
	} `json:"incoming"`
	Expected string `json:"expected"`
}

func TestReplicaRepository_LWWVectorsAndPull(t *testing.T) {
	db := getTestDB(t)
	ctx := context.Background()

	vecPath := filepath.Join("..", "..", "..", "..", "..", "..", "..", "testdata", "sync-lww-vectors.json")
	raw, err := os.ReadFile(vecPath)
	if err != nil {
		t.Fatalf("read vectors: %v", err)
	}
	var parsed struct {
		Vectors []lwwVec `json:"vectors"`
	}
	if err := json.Unmarshal(raw, &parsed); err != nil {
		t.Fatalf("unmarshal vectors: %v", err)
	}

	userRepo := NewUserRepository(db)
	repRepo := NewReplicaRepository(db)

	hmac := make([]byte, 32)
	_, _ = rand.Read(hmac)
	u := &entities.User{PhoneHMAC: hmac, Role: enums.UserRoleUser, DEKWrapped: []byte("dek"), KEKID: "kek-1"}
	if err := userRepo.Create(ctx, u); err != nil {
		t.Fatalf("create user: %v", err)
	}
	t.Cleanup(func() {
		_ = db.Exec(`DELETE FROM core.users WHERE id = ?`, u.ID.ToGoogleUUID()).Error
	})

	for _, tc := range parsed.Vectors {
		t.Run(tc.Name, func(t *testing.T) {
			recID := uuidv7.New()
			curDev, _ := uuidv7.Parse(tc.Current.DeviceID)
			incDev, _ := uuidv7.Parse(tc.Incoming.DeviceID)
			var curDel, incDel *time.Time
			if tc.Current.Deleted {
				ts := tc.Current.UpdatedAt
				curDel = &ts
			}
			if tc.Incoming.Deleted {
				ts := tc.Incoming.UpdatedAt
				incDel = &ts
			}

			out1, seq1, err := repRepo.UpsertRecord(ctx, &postgres.ReplicaRecord{
				Table:     "accounts",
				UserID:    u.ID,
				ID:        recID,
				Version:   tc.Current.Version,
				UpdatedAt: tc.Current.UpdatedAt,
				DeviceID:  curDev,
				DeletedAt: curDel,
				Plaintext: map[string]any{"kind": "bank"},
			})
			if err != nil || out1 != postgres.UpsertApplied || seq1 == 0 {
				t.Fatalf("seed upsert failed: out=%s seq=%d err=%v", out1, seq1, err)
			}

			out2, _, err := repRepo.UpsertRecord(ctx, &postgres.ReplicaRecord{
				Table:     "accounts",
				UserID:    u.ID,
				ID:        recID,
				Version:   tc.Incoming.Version,
				UpdatedAt: tc.Incoming.UpdatedAt,
				DeviceID:  incDev,
				DeletedAt: incDel,
				Plaintext: map[string]any{"kind": "bank"},
			})
			if err != nil {
				t.Fatalf("incoming upsert failed: %v", err)
			}
			want := postgres.UpsertStale
			if tc.Expected == "apply" {
				want = postgres.UpsertApplied
			}
			if out2 != want {
				t.Fatalf("got %s, want %s (expected=%s)", out2, want, tc.Expected)
			}
		})
	}

	changes, hasMore, err := repRepo.PullChanges(ctx, u.ID, 0, 10)
	if err != nil || len(changes) != 10 || !hasMore {
		t.Fatalf("PullChanges: len=%d hasMore=%v err=%v", len(changes), hasMore, err)
	}
}

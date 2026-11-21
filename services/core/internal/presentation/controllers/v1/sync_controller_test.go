package v1

import (
	"bytes"
	"context"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"testing"
	"time"

	"github.com/gin-gonic/gin"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports/postgres"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/uuidv7"
	syncuc "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/usecase/sync"
)

type ctrlReplicaRepo struct {
	seq     int64
	records map[string]*postgres.ReplicaRecord
}

func newCtrlReplicaRepo() *ctrlReplicaRepo {
	return &ctrlReplicaRepo{records: make(map[string]*postgres.ReplicaRecord)}
}

func (m *ctrlReplicaRepo) UpsertRecord(_ context.Context, rec *postgres.ReplicaRecord) (postgres.UpsertOutcome, int64, error) {
	m.seq++
	m.records[rec.UserID.String()+"|"+rec.Table+"|"+rec.ID.String()] = rec
	return postgres.UpsertApplied, m.seq, nil
}
func (m *ctrlReplicaRepo) PullChanges(_ context.Context, uid uuidv7.UUID, afterSeq int64, limit int) ([]postgres.ReplicaChange, bool, error) {
	var out []postgres.ReplicaChange
	var i int64
	for _, r := range m.records {
		if r.UserID != uid {
			continue
		}
		i++
		if i > afterSeq {
			out = append(out, postgres.ReplicaChange{TableName: r.Table, UserID: r.UserID, ID: r.ID, Version: r.Version, UpdatedAt: r.UpdatedAt, DeviceID: r.DeviceID, ServerSeq: i})
		}
	}
	if limit > 0 && len(out) > limit {
		return out[:limit], true, nil
	}
	return out, false, nil
}
func (m *ctrlReplicaRepo) TouchSyncDevice(_ context.Context, _, _ uuidv7.UUID, _, _ *time.Time) error {
	return nil
}
func (m *ctrlReplicaRepo) GetSyncStatus(_ context.Context, uid uuidv7.UUID) (*postgres.SyncStatus, error) {
	var c int64
	for _, r := range m.records {
		if r.UserID == uid {
			c++
		}
	}
	return &postgres.SyncStatus{RecordCount: c, ActiveDevices: 1}, nil
}
func (m *ctrlReplicaRepo) ApplyRollupDelta(_ context.Context, _ uuidv7.UUID, _ int, _, _ string, _ int64, _ int) error {
	return nil
}
func (m *ctrlReplicaRepo) RecomputeMonthlyRollups(_ context.Context, _ uuidv7.UUID) ([]postgres.MonthlyRollup, error) {
	return nil, nil
}
func (m *ctrlReplicaRepo) DeleteAllForUser(_ context.Context, _ uuidv7.UUID) error { return nil }

type ctrlSyncCipher struct{}

func (ctrlSyncCipher) Encrypt(_ []byte, _, _, _, _ string, pt []byte) ([]byte, error) {
	return append([]byte("enc:"), pt...), nil
}
func (ctrlSyncCipher) Decrypt(_ []byte, _, _, _, _ string, ct []byte) ([]byte, error) {
	return ct, nil
}

type ctrlSyncDEK struct{}

func (ctrlSyncDEK) UnwrapUserDEK(_ context.Context, _ uuidv7.UUID) ([]byte, error) {
	return make([]byte, 32), nil
}

func TestSyncController_Endpoints(t *testing.T) {
	gin.SetMode(gin.TestMode)
	repo := newCtrlReplicaRepo()
	svc := syncuc.NewService(repo, nil, ctrlSyncCipher{}, ctrlSyncDEK{})
	ctrl := NewSyncController(svc)

	uid := uuidv7.New()
	devID := uuidv7.New()

	doReq := func(isGuest bool, method, path string, body any) *httptest.ResponseRecorder {
		r := gin.New()
		r.Use(func(c *gin.Context) {
			c.Set("user_id", uid.String())
			c.Set("device_id", devID.String())
			if isGuest {
				c.Set("is_guest", true)
			}
			c.Next()
		})
		r.POST("/v1/sync/push", ctrl.Push)
		r.GET("/v1/sync/pull", ctrl.Pull)
		r.GET("/v1/sync/status", ctrl.Status)
		var buf bytes.Buffer
		if body != nil {
			_ = json.NewEncoder(&buf).Encode(body)
		}
		req := httptest.NewRequest(method, path, &buf)
		req.Header.Set("Content-Type", "application/json")
		rec := httptest.NewRecorder()
		r.ServeHTTP(rec, req)
		return rec
	}

	// Guest token -> 403
	if rec := doReq(true, http.MethodGet, "/v1/sync/status", nil); rec.Code != http.StatusForbidden {
		t.Fatalf("expected 403 for guest, got %d", rec.Code)
	}

	// Invalid field -> 422
	badBody := map[string]any{
		"items": []map[string]any{{
			"table":      "accounts",
			"id":         uuidv7.New().String(),
			"version":    1,
			"updated_at": time.Now().UTC(),
			"device_id":  devID.String(),
			"payload":    map[string]any{"raw_sms": "bad"},
		}},
	}
	if rec := doReq(false, http.MethodPost, "/v1/sync/push", badBody); rec.Code != http.StatusUnprocessableEntity {
		t.Fatalf("expected 422 for unknown field, got %d", rec.Code)
	}

	// Valid push -> 200
	goodBody := map[string]any{
		"items": []map[string]any{{
			"table":      "accounts",
			"id":         uuidv7.New().String(),
			"version":    1,
			"updated_at": time.Now().UTC(),
			"device_id":  devID.String(),
			"payload":    map[string]any{"kind": "bank", "alias": "ملّت"},
		}},
	}
	if rec := doReq(false, http.MethodPost, "/v1/sync/push", goodBody); rec.Code != http.StatusOK {
		t.Fatalf("expected 200 on push, got %d: %s", rec.Code, rec.Body.String())
	}

	// Pull & Status -> 200
	if rec := doReq(false, http.MethodGet, "/v1/sync/pull?after_seq=0", nil); rec.Code != http.StatusOK {
		t.Fatalf("expected 200 on pull, got %d", rec.Code)
	}
	if rec := doReq(false, http.MethodGet, "/v1/sync/status", nil); rec.Code != http.StatusOK {
		t.Fatalf("expected 200 on status, got %d", rec.Code)
	}
}

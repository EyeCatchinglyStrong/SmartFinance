//go:build integration

package e2e_test

import (
	"bytes"
	"context"
	"crypto/rand"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"os"
	"strconv"
	"testing"
	"time"

	"github.com/gin-gonic/gin"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/envelope"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/persistence"
	infraRepo "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/persistence/repository/postgres"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/uuidv7"
	v1 "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/controllers/v1"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/middleware"
	spacesuc "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/usecase/spaces"
	syncuc "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/usecase/sync"
)

type e2eSyncCipher struct{}

func (e2eSyncCipher) Encrypt(_ []byte, _, _, _, _ string, pt []byte) ([]byte, error) {
	return append([]byte("enc:"), pt...), nil
}
func (e2eSyncCipher) Decrypt(_ []byte, _, _, _, _ string, ct []byte) ([]byte, error) {
	return bytes.TrimPrefix(ct, []byte("enc:")), nil
}

type e2eSyncDEK struct {
	dek []byte
}

func (d e2eSyncDEK) UnwrapUserDEK(_ context.Context, _ uuidv7.UUID) ([]byte, error) {
	return d.dek, nil
}

func seedSyntheticUser(t *testing.T, dbExec func(string, ...any) error) uuidv7.UUID {
	t.Helper()
	uid := uuidv7.New()
	hmac := make([]byte, 32)
	if _, err := rand.Read(hmac); err != nil {
		t.Fatalf("rand hmac: %v", err)
	}
	err := dbExec(`INSERT INTO core.users (id, phone_hmac, role, dek_wrapped, kek_id) VALUES ($1, $2, 'user', $3, 'e2e-kek')`,
		uid.ToGoogleUUID(), hmac, []byte{0x01})
	if err != nil {
		t.Fatalf("seed user: %v", err)
	}
	return uid
}

func TestSync_TwoDevicesPushPullAndRestoreAfterDelete(t *testing.T) {
	dsn := os.Getenv("CORE_DATABASE_URL")
	if dsn == "" {
		t.Skip("skipping sync E2E test: CORE_DATABASE_URL not set")
	}

	db, err := persistence.NewGORMDatabase(dsn)
	if err != nil {
		t.Fatalf("open db: %v", err)
	}
	sqlDB, err := db.DB()
	if err != nil {
		t.Fatalf("sql db: %v", err)
	}
	defer sqlDB.Close()

	uid := seedSyntheticUser(t, func(q string, args ...any) error {
		return db.Exec(q, args...).Error
	})
	t.Cleanup(func() {
		_ = db.Exec(`DELETE FROM core.users WHERE id = ?`, uid.ToGoogleUUID())
	})

	devA := uuidv7.New()
	devB := uuidv7.New()
	dek := make([]byte, 32)
	_, _ = rand.Read(dek)

	repo := infraRepo.NewReplicaRepository(db)
	svc := syncuc.NewService(repo, nil, e2eSyncCipher{}, e2eSyncDEK{dek: dek})
	ctrl := v1.NewSyncController(svc)

	gin.SetMode(gin.TestMode)
	doReq := func(dev uuidv7.UUID, method, target string, body any) *httptest.ResponseRecorder {
		r := gin.New()
		r.Use(func(c *gin.Context) {
			c.Set("user_id", uid.String())
			c.Set("device_id", dev.String())
			c.Next()
		})
		r.POST("/v1/sync/push", ctrl.Push)
		r.GET("/v1/sync/pull", ctrl.Pull)
		r.GET("/v1/sync/status", ctrl.Status)
		var buf bytes.Buffer
		if body != nil {
			_ = json.NewEncoder(&buf).Encode(body)
		}
		req := httptest.NewRequest(method, target, &buf)
		req.Header.Set("Content-Type", "application/json")
		w := httptest.NewRecorder()
		r.ServeHTTP(w, req)
		return w
	}

	// 1. Device A pushes 1 account + 3 transactions
	accID := uuidv7.New()
	tx1, tx2, tx3 := uuidv7.New(), uuidv7.New(), uuidv7.New()
	baseTime := time.Now().UTC().Truncate(time.Second)

	pushBody := map[string]any{
		"items": []map[string]any{
			{
				"table": "accounts", "id": accID.String(), "version": 1,
				"updated_at": baseTime, "device_id": devA.String(),
				"payload": map[string]any{"kind": "bank", "bank_id": "bank-mellat", "initial_balance_minor": int64(5000000)},
			},
			{
				"table": "transactions", "id": tx1.String(), "version": 1,
				"updated_at": baseTime, "device_id": devA.String(),
				"payload": map[string]any{"account_id": accID.String(), "occurred_at": baseTime.Format(time.RFC3339), "amount_minor": int64(100000), "currency": "IRR", "direction": "debit", "type": "purchase", "status": "confirmed", "source": "sms"},
			},
			{
				"table": "transactions", "id": tx2.String(), "version": 1,
				"updated_at": baseTime, "device_id": devA.String(),
				"payload": map[string]any{"account_id": accID.String(), "occurred_at": baseTime.Format(time.RFC3339), "amount_minor": int64(200000), "currency": "IRR", "direction": "debit", "type": "purchase", "status": "confirmed", "source": "sms"},
			},
			{
				"table": "transactions", "id": tx3.String(), "version": 1,
				"updated_at": baseTime, "device_id": devA.String(),
				"payload": map[string]any{"account_id": accID.String(), "occurred_at": baseTime.Format(time.RFC3339), "amount_minor": int64(300000), "currency": "IRR", "direction": "credit", "type": "deposit", "status": "confirmed", "source": "sms"},
			},
		},
	}
	if w := doReq(devA, http.MethodPost, "/v1/sync/push", pushBody); w.Code != http.StatusOK {
		t.Fatalf("device A push failed: %d %s", w.Code, w.Body.String())
	}

	// 2. Device B pulls from since=0 and receives all 4 records
	pullRec := doReq(devB, http.MethodGet, "/v1/sync/pull?after_seq=0", nil)
	if pullRec.Code != http.StatusOK {
		t.Fatalf("device B pull failed: %d %s", pullRec.Code, pullRec.Body.String())
	}
	var pull1 struct {
		Items []struct {
			Table     string `json:"table"`
			ID        string `json:"id"`
			Version   int    `json:"version"`
			DeletedAt any    `json:"deleted_at"`
		} `json:"items"`
		Cursor int64 `json:"cursor"`
	}
	if err := json.Unmarshal(pullRec.Body.Bytes(), &pull1); err != nil {
		t.Fatalf("unmarshal pull1: %v", err)
	}
	if len(pull1.Items) != 4 {
		t.Fatalf("expected 4 items on initial pull, got %d: %s", len(pull1.Items), pullRec.Body.String())
	}

	// 3. Device A updates tx1 (v2) and tombstones tx2 (v2)
	updTime := baseTime.Add(10 * time.Second)
	deltaBody := map[string]any{
		"items": []map[string]any{
			{
				"table": "transactions", "id": tx1.String(), "version": 2,
				"updated_at": updTime, "device_id": devA.String(),
				"payload": map[string]any{"account_id": accID.String(), "occurred_at": baseTime.Format(time.RFC3339), "amount_minor": int64(150000), "currency": "IRR", "direction": "debit", "type": "purchase", "status": "confirmed", "source": "sms"},
			},
			{
				"table": "transactions", "id": tx2.String(), "version": 2,
				"updated_at": updTime, "device_id": devA.String(),
				"deleted_at": updTime,
				"payload":    map[string]any{"account_id": accID.String(), "occurred_at": baseTime.Format(time.RFC3339), "amount_minor": int64(200000), "currency": "IRR", "direction": "debit", "type": "purchase", "status": "confirmed", "source": "sms"},
			},
		},
	}
	if w := doReq(devA, http.MethodPost, "/v1/sync/push", deltaBody); w.Code != http.StatusOK {
		t.Fatalf("device A delta push failed: %d %s", w.Code, w.Body.String())
	}

	// 4. Device B pulls incremental delta
	deltaRec := doReq(devB, http.MethodGet, "/v1/sync/pull?after_seq="+strconv.FormatInt(pull1.Cursor, 10), nil)
	if deltaRec.Code != http.StatusOK {
		t.Fatalf("device B delta pull failed: %d %s", deltaRec.Code, deltaRec.Body.String())
	}
	var pull2 struct {
		Items []struct {
			ID        string  `json:"id"`
			Version   int     `json:"version"`
			DeletedAt *string `json:"deleted_at"`
		} `json:"items"`
	}
	if err := json.Unmarshal(deltaRec.Body.Bytes(), &pull2); err != nil {
		t.Fatalf("unmarshal pull2: %v", err)
	}
	if len(pull2.Items) != 2 {
		t.Fatalf("expected 2 delta items, got %d: %s", len(pull2.Items), deltaRec.Body.String())
	}

	// 5. Device B simulates local wipe & restore (after_seq=0)
	restoreRec := doReq(devB, http.MethodGet, "/v1/sync/pull?after_seq=0", nil)
	if restoreRec.Code != http.StatusOK {
		t.Fatalf("device B restore pull failed: %d %s", restoreRec.Code, restoreRec.Body.String())
	}
	var restored struct {
		Items []struct {
			ID        string  `json:"id"`
			Version   int     `json:"version"`
			DeletedAt *string `json:"deleted_at"`
		} `json:"items"`
	}
	if err := json.Unmarshal(restoreRec.Body.Bytes(), &restored); err != nil {
		t.Fatalf("unmarshal restore: %v", err)
	}
	if len(restored.Items) != 4 {
		t.Fatalf("expected 4 records on full restore, got %d", len(restored.Items))
	}
	foundTombstone := false
	for _, item := range restored.Items {
		if item.ID == tx2.String() && item.DeletedAt != nil && item.Version == 2 {
			foundTombstone = true
		}
	}
	if !foundTombstone {
		t.Fatalf("expected tombstoned tx2 (v2) in restore pull: %s", restoreRec.Body.String())
	}
}

func TestSpaces_TwoUsersExpenseAndSettlementE2E(t *testing.T) {
	dsn := os.Getenv("CORE_DATABASE_URL")
	if dsn == "" {
		t.Skip("skipping spaces E2E test: CORE_DATABASE_URL not set")
	}

	db, err := persistence.NewGORMDatabase(dsn)
	if err != nil {
		t.Fatalf("open db: %v", err)
	}
	sqlDB, err := db.DB()
	if err != nil {
		t.Fatalf("sql db: %v", err)
	}
	defer sqlDB.Close()

	exec := func(q string, args ...any) error { return db.Exec(q, args...).Error }
	userA := seedSyntheticUser(t, exec)
	userB := seedSyntheticUser(t, exec)

	var createdSpaceID string
	t.Cleanup(func() {
		if createdSpaceID != "" {
			_ = db.Exec(`DELETE FROM core.spaces WHERE id = ?`, createdSpaceID)
		}
		_ = db.Exec(`DELETE FROM core.users WHERE id IN (?, ?)`, userA.ToGoogleUUID(), userB.ToGoogleUUID())
	})

	kek := make([]byte, 32)
	_, _ = rand.Read(kek)
	prov, err := envelope.NewLocalKEKProvider("e2e-kek", kek)
	if err != nil {
		t.Fatalf("kek provider: %v", err)
	}
	repo := infraRepo.NewSpaceRepository(db)
	svc := spacesuc.NewService(repo, nil, envelope.NewSpaceKeyring(prov), []byte("e2e-invite-secret-32-bytes-long!"), nil, nil)
	bal := spacesuc.NewBalanceService(repo)
	ctrl := v1.NewSpacesController(svc, bal, repo)

	gin.SetMode(gin.TestMode)
	doReq := func(actor uuidv7.UUID, method, target string, body any) *httptest.ResponseRecorder {
		r := gin.New()
		r.Use(func(c *gin.Context) {
			c.Set("user_id", actor.String())
			c.Next()
		})
		r.POST("/v1/spaces", ctrl.CreateSpace)
		r.POST("/v1/spaces/join", ctrl.JoinSpace)
		g := r.Group("/v1/spaces/:space_id", middleware.SpaceMembershipMiddleware(repo))
		g.GET("", ctrl.GetSpace)
		g.POST("/expenses", ctrl.AddExpense)
		g.GET("/settlement-plan", ctrl.GetSettlementPlan)
		g.POST("/settlements", ctrl.CreateSettlement)
		g.POST("/settlements/:settlement_id", ctrl.ConfirmSettlement)

		var buf bytes.Buffer
		if body != nil {
			_ = json.NewEncoder(&buf).Encode(body)
		}
		req := httptest.NewRequest(method, target, &buf)
		req.Header.Set("Content-Type", "application/json")
		w := httptest.NewRecorder()
		r.ServeHTTP(w, req)
		return w
	}

	// 1. User A creates a space
	cr := doReq(userA, http.MethodPost, "/v1/spaces", map[string]string{"name": "سفر تست"})
	if cr.Code != http.StatusCreated {
		t.Fatalf("create space: %d %s", cr.Code, cr.Body.String())
	}
	var created struct {
		ID         string `json:"id"`
		InviteCode string `json:"invite_code"`
	}
	if err := json.Unmarshal(cr.Body.Bytes(), &created); err != nil {
		t.Fatalf("unmarshal created space: %v", err)
	}
	createdSpaceID = created.ID
	spaceID, _ := uuidv7.Parse(created.ID)
	ownerMember, err := repo.GetMemberByUserID(context.Background(), spaceID, userA)
	if err != nil {
		t.Fatalf("get owner member: %v", err)
	}

	// 2. User B joins with invite code
	jr := doReq(userB, http.MethodPost, "/v1/spaces/join", map[string]string{"invite_code": created.InviteCode, "nickname": "ب"})
	if jr.Code != http.StatusOK {
		t.Fatalf("join space: %d %s", jr.Code, jr.Body.String())
	}
	var joined struct {
		MemberID string `json:"member_id"`
	}
	if err := json.Unmarshal(jr.Body.Bytes(), &joined); err != nil {
		t.Fatalf("unmarshal joined: %v", err)
	}

	// 3. User A pays 200,000 IRR split equally (B owes A 100,000 IRR)
	er := doReq(userA, http.MethodPost, "/v1/spaces/"+created.ID+"/expenses", map[string]any{
		"paid_by_member_id":  ownerMember.ID.String(),
		"total_amount_minor": int64(200000),
		"description":        "ناهار",
		"split_type":         "equal",
		"shares": []map[string]any{
			{"member_id": ownerMember.ID.String()},
			{"member_id": joined.MemberID},
		},
	})
	if er.Code != http.StatusCreated {
		t.Fatalf("add expense: %d %s", er.Code, er.Body.String())
	}

	// 4. Settlement plan shows B owes A 100,000 IRR
	pr := doReq(userA, http.MethodGet, "/v1/spaces/"+created.ID+"/settlement-plan", nil)
	if pr.Code != http.StatusOK {
		t.Fatalf("settlement plan: %d %s", pr.Code, pr.Body.String())
	}
	var plan struct {
		Transfers []struct {
			FromMemberID string `json:"from_member_id"`
			ToMemberID   string `json:"to_member_id"`
			AmountMinor  int64  `json:"amount_minor"`
		} `json:"transfers"`
	}
	if err := json.Unmarshal(pr.Body.Bytes(), &plan); err != nil {
		t.Fatalf("unmarshal plan: %v", err)
	}
	if len(plan.Transfers) != 1 || plan.Transfers[0].AmountMinor != 100000 {
		t.Fatalf("expected 1 transfer of 100000, got %s", pr.Body.String())
	}

	// 5. User B records settlement, User A confirms, balance settles to 0
	sr := doReq(userB, http.MethodPost, "/v1/spaces/"+created.ID+"/settlements", map[string]any{
		"from_member_id": joined.MemberID,
		"to_member_id":   ownerMember.ID.String(),
		"amount_minor":   int64(100000),
	})
	if sr.Code != http.StatusCreated {
		t.Fatalf("create settlement: %d %s", sr.Code, sr.Body.String())
	}
	var settlement struct {
		ID string `json:"id"`
	}
	if err := json.Unmarshal(sr.Body.Bytes(), &settlement); err != nil {
		t.Fatalf("unmarshal settlement: %v", err)
	}
	if cf := doReq(userA, http.MethodPost, "/v1/spaces/"+created.ID+"/settlements/"+settlement.ID+":confirm", nil); cf.Code != http.StatusOK {
		t.Fatalf("confirm settlement: %d %s", cf.Code, cf.Body.String())
	}

	pr2 := doReq(userA, http.MethodGet, "/v1/spaces/"+created.ID+"/settlement-plan", nil)
	if pr2.Code != http.StatusOK {
		t.Fatalf("settlement plan after confirm: %d %s", pr2.Code, pr2.Body.String())
	}
	var settledPlan struct {
		Transfers []any `json:"transfers"`
	}
	if err := json.Unmarshal(pr2.Body.Bytes(), &settledPlan); err != nil {
		t.Fatalf("unmarshal settled plan: %v", err)
	}
	if len(settledPlan.Transfers) != 0 {
		t.Fatalf("expected 0 transfers after settlement confirm, got %s", pr2.Body.String())
	}
}

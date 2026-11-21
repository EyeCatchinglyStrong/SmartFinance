package v1

import (
	"bytes"
	"context"
	"crypto/rand"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"testing"
	"time"

	"github.com/gin-gonic/gin"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/entities"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports/postgres"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/envelope"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/uuidv7"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/middleware"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/usecase/spaces"
)

type ctrlSpaceRepo struct {
	spaces      map[uuidv7.UUID]*entities.Space
	members     map[uuidv7.UUID]*entities.SpaceMember
	expenses    map[uuidv7.UUID]*entities.SpaceExpense
	settlements map[uuidv7.UUID]*entities.Settlement
}

func newCtrlSpaceRepo() *ctrlSpaceRepo {
	return &ctrlSpaceRepo{
		spaces:      make(map[uuidv7.UUID]*entities.Space),
		members:     make(map[uuidv7.UUID]*entities.SpaceMember),
		expenses:    make(map[uuidv7.UUID]*entities.SpaceExpense),
		settlements: make(map[uuidv7.UUID]*entities.Settlement),
	}
}

func (r *ctrlSpaceRepo) CreateSpace(_ context.Context, sp *entities.Space, owner *entities.SpaceMember) error {
	r.spaces[sp.ID] = sp
	if owner != nil {
		r.members[owner.ID] = owner
	}
	return nil
}
func (r *ctrlSpaceRepo) GetSpaceByID(_ context.Context, id uuidv7.UUID) (*entities.Space, error) {
	sp, ok := r.spaces[id]
	if !ok || sp.DeletedAt != nil {
		return nil, postgres.ErrNotFound
	}
	return sp, nil
}
func (r *ctrlSpaceRepo) GetSpaceByInviteCodeHMAC(_ context.Context, hmac []byte) (*entities.Space, error) {
	for _, sp := range r.spaces {
		if sp.DeletedAt == nil && bytes.Equal(sp.InviteCodeHMAC, hmac) {
			return sp, nil
		}
	}
	return nil, postgres.ErrNotFound
}
func (r *ctrlSpaceRepo) ListSpacesForUser(_ context.Context, uid uuidv7.UUID) ([]*entities.Space, error) {
	var out []*entities.Space
	for _, m := range r.members {
		if m.LeftAt == nil && m.UserID != nil && *m.UserID == uid {
			if sp, ok := r.spaces[m.SpaceID]; ok && sp.DeletedAt == nil {
				out = append(out, sp)
			}
		}
	}
	return out, nil
}
func (r *ctrlSpaceRepo) UpdateSpace(_ context.Context, sp *entities.Space) error {
	r.spaces[sp.ID] = sp
	return nil
}
func (r *ctrlSpaceRepo) SoftDeleteSpace(_ context.Context, id uuidv7.UUID) error {
	sp, ok := r.spaces[id]
	if !ok {
		return postgres.ErrNotFound
	}
	now := time.Now()
	sp.DeletedAt = &now
	return nil
}
func (r *ctrlSpaceRepo) AddMember(_ context.Context, m *entities.SpaceMember) error {
	r.members[m.ID] = m
	return nil
}
func (r *ctrlSpaceRepo) GetMemberByID(_ context.Context, sid, mid uuidv7.UUID) (*entities.SpaceMember, error) {
	m, ok := r.members[mid]
	if !ok || m.SpaceID != sid {
		return nil, postgres.ErrNotFound
	}
	return m, nil
}
func (r *ctrlSpaceRepo) GetMemberByUserID(_ context.Context, sid, uid uuidv7.UUID) (*entities.SpaceMember, error) {
	for _, m := range r.members {
		if m.SpaceID == sid && m.LeftAt == nil && m.UserID != nil && *m.UserID == uid {
			return m, nil
		}
	}
	return nil, postgres.ErrNotFound
}
func (r *ctrlSpaceRepo) ListActiveMembers(_ context.Context, sid uuidv7.UUID) ([]*entities.SpaceMember, error) {
	var out []*entities.SpaceMember
	for _, m := range r.members {
		if m.SpaceID == sid && m.LeftAt == nil {
			out = append(out, m)
		}
	}
	return out, nil
}
func (r *ctrlSpaceRepo) CountActiveMembers(_ context.Context, sid uuidv7.UUID) (int, error) {
	ms, _ := r.ListActiveMembers(context.Background(), sid)
	return len(ms), nil
}
func (r *ctrlSpaceRepo) UpdateMember(_ context.Context, m *entities.SpaceMember) error {
	r.members[m.ID] = m
	return nil
}
func (r *ctrlSpaceRepo) CreateExpense(_ context.Context, e *entities.SpaceExpense) error {
	r.expenses[e.ID] = e
	return nil
}
func (r *ctrlSpaceRepo) GetExpenseByID(_ context.Context, sid, eid uuidv7.UUID) (*entities.SpaceExpense, error) {
	e, ok := r.expenses[eid]
	if !ok || e.SpaceID != sid || e.DeletedAt != nil {
		return nil, postgres.ErrNotFound
	}
	return e, nil
}
func (r *ctrlSpaceRepo) ListExpenses(_ context.Context, sid uuidv7.UUID, _ int, _ *time.Time, _ *uuidv7.UUID) ([]*entities.SpaceExpense, error) {
	var out []*entities.SpaceExpense
	for _, e := range r.expenses {
		if e.SpaceID == sid && e.DeletedAt == nil {
			out = append(out, e)
		}
	}
	return out, nil
}
func (r *ctrlSpaceRepo) SoftDeleteExpense(_ context.Context, sid, eid uuidv7.UUID) error {
	e, ok := r.expenses[eid]
	if !ok || e.SpaceID != sid {
		return postgres.ErrNotFound
	}
	now := time.Now()
	e.DeletedAt = &now
	return nil
}
func (r *ctrlSpaceRepo) CreateSettlement(_ context.Context, st *entities.Settlement) error {
	r.settlements[st.ID] = st
	return nil
}
func (r *ctrlSpaceRepo) GetSettlementByID(_ context.Context, sid, id uuidv7.UUID) (*entities.Settlement, error) {
	st, ok := r.settlements[id]
	if !ok || st.SpaceID != sid {
		return nil, postgres.ErrNotFound
	}
	return st, nil
}
func (r *ctrlSpaceRepo) ListSettlements(_ context.Context, sid uuidv7.UUID) ([]*entities.Settlement, error) {
	var out []*entities.Settlement
	for _, st := range r.settlements {
		if st.SpaceID == sid {
			out = append(out, st)
		}
	}
	return out, nil
}
func (r *ctrlSpaceRepo) ConfirmSettlement(_ context.Context, sid, id uuidv7.UUID, at time.Time) (*entities.Settlement, error) {
	st, ok := r.settlements[id]
	if !ok || st.SpaceID != sid {
		return nil, postgres.ErrNotFound
	}
	st.Status = entities.SettlementStatusConfirmed
	st.ConfirmedAt = &at
	return st, nil
}
func (r *ctrlSpaceRepo) CancelSettlement(_ context.Context, sid, id uuidv7.UUID) error {
	st, ok := r.settlements[id]
	if !ok || st.SpaceID != sid {
		return postgres.ErrNotFound
	}
	st.Status = entities.SettlementStatusCancelled
	return nil
}
func (r *ctrlSpaceRepo) ComputeMemberBalances(_ context.Context, sid uuidv7.UUID) (map[uuidv7.UUID]int64, error) {
	bal := make(map[uuidv7.UUID]int64)
	for _, m := range r.members {
		if m.SpaceID == sid && m.LeftAt == nil {
			bal[m.ID] = 0
		}
	}
	for _, e := range r.expenses {
		if e.SpaceID == sid && e.DeletedAt == nil {
			bal[e.PaidByMemberID] += e.TotalAmountMinor
			for _, sh := range e.Shares {
				bal[sh.MemberID] -= sh.AmountMinor
			}
		}
	}
	for _, st := range r.settlements {
		if st.SpaceID == sid && st.Status == entities.SettlementStatusConfirmed {
			bal[st.FromMemberID] += st.AmountMinor
			bal[st.ToMemberID] -= st.AmountMinor
		}
	}
	return bal, nil
}

func TestSpacesController_HTTPMatrix(t *testing.T) {
	gin.SetMode(gin.TestMode)
	kek := make([]byte, 32)
	_, _ = rand.Read(kek)
	prov, _ := envelope.NewLocalKEKProvider("kek-1", kek)
	repo := newCtrlSpaceRepo()
	svc := spaces.NewService(repo, nil, envelope.NewSpaceKeyring(prov), []byte("secret"), nil, nil)
	bal := spaces.NewBalanceService(repo)
	ctrl := NewSpacesController(svc, bal, repo)

	ownerID := uuidv7.New()
	joinerID := uuidv7.New()
	outsiderID := uuidv7.New()

	doReq := func(uid string, method, path string, body any) *httptest.ResponseRecorder {
		r := gin.New()
		r.Use(func(c *gin.Context) {
			if uid != "" {
				c.Set("user_id", uid)
			}
			c.Next()
		})
		r.POST("/v1/spaces", ctrl.CreateSpace)
		r.GET("/v1/spaces", ctrl.ListSpaces)
		r.POST("/v1/spaces/join", ctrl.JoinSpace)
		sp := r.Group("/v1/spaces/:space_id", middleware.SpaceMembershipMiddleware(repo))
		sp.GET("", ctrl.GetSpace)
		sp.PATCH("", middleware.RequireSpaceRole(entities.SpaceRoleOwner), ctrl.UpdateSpace)
		sp.DELETE("", middleware.RequireSpaceRole(entities.SpaceRoleOwner), ctrl.DeleteSpace)
		sp.POST("/invite-code:rotate", middleware.RequireSpaceRole(entities.SpaceRoleOwner), ctrl.RotateInviteCode)
		sp.POST("/members", middleware.RequireSpaceRole(entities.SpaceRoleOwner), ctrl.AddPlaceholderMember)
		sp.DELETE("/members/:member_id", ctrl.RemoveMember)
		sp.GET("/expenses", ctrl.ListExpenses)
		sp.POST("/expenses", ctrl.AddExpense)
		sp.DELETE("/expenses/:expense_id", ctrl.DeleteExpense)
		sp.GET("/settlement-plan", ctrl.GetSettlementPlan)
		sp.POST("/settlements", ctrl.CreateSettlement)
		sp.POST("/settlements/:settlement_id", ctrl.ConfirmSettlement)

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

	// 401 unauthenticated & 422 empty name
	if rec := doReq("", http.MethodGet, "/v1/spaces", nil); rec.Code != http.StatusUnauthorized {
		t.Fatalf("expected 401, got %d", rec.Code)
	}
	if rec := doReq(ownerID.String(), http.MethodPost, "/v1/spaces", map[string]string{"name": ""}); rec.Code != http.StatusUnprocessableEntity {
		t.Fatalf("expected 422, got %d", rec.Code)
	}

	// 201 create + 200 list
	rec := doReq(ownerID.String(), http.MethodPost, "/v1/spaces", map[string]string{"name": "سفر شمال"})
	if rec.Code != http.StatusCreated {
		t.Fatalf("expected 201, got %d: %s", rec.Code, rec.Body.String())
	}
	var created struct {
		ID         string `json:"id"`
		InviteCode string `json:"invite_code"`
	}
	_ = json.Unmarshal(rec.Body.Bytes(), &created)
	spaceID, _ := uuidv7.Parse(created.ID)
	ownerMember, _ := repo.GetMemberByUserID(context.Background(), spaceID, ownerID)

	if rec := doReq(ownerID.String(), http.MethodGet, "/v1/spaces", nil); rec.Code != http.StatusOK {
		t.Fatalf("ListSpaces expected 200, got %d", rec.Code)
	}

	// 404 non-member
	if rec := doReq(outsiderID.String(), http.MethodGet, "/v1/spaces/"+created.ID, nil); rec.Code != http.StatusNotFound {
		t.Fatalf("expected 404 for outsider, got %d", rec.Code)
	}

	// Rotate invite, join, rename, add placeholder
	rotRec := doReq(ownerID.String(), http.MethodPost, "/v1/spaces/"+created.ID+"/invite-code:rotate", nil)
	if rotRec.Code != http.StatusOK {
		t.Fatalf("RotateInviteCode expected 200, got %d", rotRec.Code)
	}
	var rotResp struct {
		InviteCode string `json:"invite_code"`
	}
	_ = json.Unmarshal(rotRec.Body.Bytes(), &rotResp)

	joinRec := doReq(joinerID.String(), http.MethodPost, "/v1/spaces/join", map[string]string{"invite_code": rotResp.InviteCode, "nickname": "سارا"})
	if joinRec.Code != http.StatusOK {
		t.Fatalf("JoinSpace expected 200, got %d: %s", joinRec.Code, joinRec.Body.String())
	}
	var joinResp struct {
		MemberID string `json:"member_id"`
	}
	_ = json.Unmarshal(joinRec.Body.Bytes(), &joinResp)

	// Member cannot rename (403); owner can rename (204)
	if rec := doReq(joinerID.String(), http.MethodPatch, "/v1/spaces/"+created.ID, map[string]string{"name": "x"}); rec.Code != http.StatusForbidden {
		t.Fatalf("expected 403 for member PATCH, got %d", rec.Code)
	}
	if rec := doReq(ownerID.String(), http.MethodPatch, "/v1/spaces/"+created.ID, map[string]string{"name": "سفر گیلان"}); rec.Code != http.StatusNoContent {
		t.Fatalf("expected 204 for owner PATCH, got %d", rec.Code)
	}

	// Add placeholder
	phRec := doReq(ownerID.String(), http.MethodPost, "/v1/spaces/"+created.ID+"/members", map[string]string{"nickname": "علی"})
	if phRec.Code != http.StatusCreated {
		t.Fatalf("AddPlaceholderMember expected 201, got %d", phRec.Code)
	}

	// Add expense, list expenses, settlement plan
	expRec := doReq(ownerID.String(), http.MethodPost, "/v1/spaces/"+created.ID+"/expenses", map[string]any{
		"paid_by_member_id":  ownerMember.ID.String(),
		"total_amount_minor": 100000,
		"description":        "شام",
		"split_type":         "equal",
		"shares": []map[string]any{
			{"member_id": ownerMember.ID.String()},
			{"member_id": joinResp.MemberID},
		},
	})
	if expRec.Code != http.StatusCreated {
		t.Fatalf("AddExpense expected 201, got %d: %s", expRec.Code, expRec.Body.String())
	}
	var expResp struct {
		ID string `json:"id"`
	}
	_ = json.Unmarshal(expRec.Body.Bytes(), &expResp)

	if rec := doReq(ownerID.String(), http.MethodGet, "/v1/spaces/"+created.ID+"/expenses", nil); rec.Code != http.StatusOK {
		t.Fatalf("ListExpenses expected 200, got %d", rec.Code)
	}
	if rec := doReq(ownerID.String(), http.MethodGet, "/v1/spaces/"+created.ID+"/settlement-plan", nil); rec.Code != http.StatusOK {
		t.Fatalf("GetSettlementPlan expected 200, got %d", rec.Code)
	}

	// Delete space with non-zero balance -> 409
	if rec := doReq(ownerID.String(), http.MethodDelete, "/v1/spaces/"+created.ID, nil); rec.Code != http.StatusConflict {
		t.Fatalf("expected 409 on delete with non-zero balance, got %d", rec.Code)
	}

	// Create settlement + confirm by receiver
	stRec := doReq(joinerID.String(), http.MethodPost, "/v1/spaces/"+created.ID+"/settlements", map[string]any{
		"from_member_id": joinResp.MemberID,
		"to_member_id":   ownerMember.ID.String(),
		"amount_minor":   50000,
	})
	if stRec.Code != http.StatusCreated {
		t.Fatalf("CreateSettlement expected 201, got %d", stRec.Code)
	}
	var stResp struct {
		ID string `json:"id"`
	}
	_ = json.Unmarshal(stRec.Body.Bytes(), &stResp)

	if rec := doReq(ownerID.String(), http.MethodPost, "/v1/spaces/"+created.ID+"/settlements/"+stResp.ID+":confirm", nil); rec.Code != http.StatusOK {
		t.Fatalf("ConfirmSettlement expected 200, got %d: %s", rec.Code, rec.Body.String())
	}

	// Remove joiner + get space + delete space (now 0 balance)
	if rec := doReq(ownerID.String(), http.MethodDelete, "/v1/spaces/"+created.ID+"/members/"+joinResp.MemberID, nil); rec.Code != http.StatusNoContent {
		t.Fatalf("RemoveMember expected 204, got %d", rec.Code)
	}
	if rec := doReq(ownerID.String(), http.MethodGet, "/v1/spaces/"+created.ID, nil); rec.Code != http.StatusOK {
		t.Fatalf("GetSpace expected 200, got %d", rec.Code)
	}
	if rec := doReq(ownerID.String(), http.MethodDelete, "/v1/spaces/"+created.ID+"/expenses/"+expResp.ID, nil); rec.Code != http.StatusNoContent {
		t.Fatalf("DeleteExpense expected 204, got %d", rec.Code)
	}
	// Reset settlement in test repo so space balance is 0, then delete space
	repo.settlements = map[uuidv7.UUID]*entities.Settlement{}
	if rec := doReq(ownerID.String(), http.MethodDelete, "/v1/spaces/"+created.ID, nil); rec.Code != http.StatusNoContent {
		t.Fatalf("DeleteSpace expected 204, got %d", rec.Code)
	}
}

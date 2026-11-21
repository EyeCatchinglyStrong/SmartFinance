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

	// 401 unauthenticated
	if rec := doReq("", http.MethodGet, "/v1/spaces", nil); rec.Code != http.StatusUnauthorized {
		t.Fatalf("expected 401, got %d", rec.Code)
	}

	// 422 empty name
	if rec := doReq(ownerID.String(), http.MethodPost, "/v1/spaces", map[string]string{"name": ""}); rec.Code != http.StatusUnprocessableEntity {
		t.Fatalf("expected 422, got %d", rec.Code)
	}

	// 201 create
	rec := doReq(ownerID.String(), http.MethodPost, "/v1/spaces", map[string]string{"name": "سفر شمال"})
	if rec.Code != http.StatusCreated {
		t.Fatalf("expected 201, got %d: %s", rec.Code, rec.Body.String())
	}
	var created struct {
		ID string `json:"id"`
	}
	_ = json.Unmarshal(rec.Body.Bytes(), &created)

	// 404 non-member
	if rec := doReq(outsiderID.String(), http.MethodGet, "/v1/spaces/"+created.ID, nil); rec.Code != http.StatusNotFound {
		t.Fatalf("expected 404 for outsider, got %d", rec.Code)
	}

	// 200 owner get & 204 delete
	if rec := doReq(ownerID.String(), http.MethodGet, "/v1/spaces/"+created.ID, nil); rec.Code != http.StatusOK {
		t.Fatalf("expected 200 for owner, got %d", rec.Code)
	}
	if rec := doReq(ownerID.String(), http.MethodDelete, "/v1/spaces/"+created.ID, nil); rec.Code != http.StatusNoContent {
		t.Fatalf("expected 204 on delete, got %d", rec.Code)
	}
}

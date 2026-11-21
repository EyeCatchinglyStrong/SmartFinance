package v1

import (
	"errors"
	"net/http"
	"strconv"
	"strings"
	"time"

	"github.com/gin-gonic/gin"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/entities"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports/postgres"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/uuidv7"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/controllers"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/middleware"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/usecase/spaces"
)

// SpacesController exposes /v1/spaces endpoints (013).
type SpacesController struct {
	svc      *spaces.Service
	balances *spaces.BalanceService
	repo     postgres.SpaceRepository
}

// NewSpacesController constructs a SpacesController.
func NewSpacesController(svc *spaces.Service, balances *spaces.BalanceService, repo postgres.SpaceRepository) *SpacesController {
	return &SpacesController{svc: svc, balances: balances, repo: repo}
}

func currentUserID(c *gin.Context) (uuidv7.UUID, bool) {
	raw := strings.TrimSpace(c.GetString("user_id"))
	if raw == "" {
		controllers.RenderProblem(c, http.StatusUnauthorized, "unauthorized", "authenticated user required", nil)
		return uuidv7.UUID{}, false
	}
	id, err := uuidv7.Parse(raw)
	if err != nil {
		controllers.RenderProblem(c, http.StatusUnauthorized, "unauthorized", "invalid user identity", nil)
		return uuidv7.UUID{}, false
	}
	return id, true
}

func mapSpaceErr(c *gin.Context, err error) {
	var rl *spaces.JoinRateLimitError
	switch {
	case errors.As(err, &rl):
		c.Header("Retry-After", strconv.Itoa(rl.RetryAfterSeconds))
		controllers.RenderProblem(c, http.StatusTooManyRequests, "rate-limited", err.Error(), nil)
	case errors.Is(err, spaces.ErrValidation), errors.Is(err, entities.ErrSpaceCurrencyInvalid), errors.Is(err, entities.ErrSpaceSharesSumMismatch):
		controllers.RenderProblem(c, http.StatusUnprocessableEntity, "invalid-params", err.Error(), nil)
	case errors.Is(err, spaces.ErrInvalidInviteCode):
		controllers.RenderProblem(c, http.StatusNotFound, "invalid-invite-code", err.Error(), nil)
	case errors.Is(err, spaces.ErrForbidden):
		controllers.RenderProblem(c, http.StatusForbidden, "forbidden", err.Error(), nil)
	case errors.Is(err, spaces.ErrConflict), errors.Is(err, spaces.ErrNonZeroBalance), errors.Is(err, entities.ErrSpaceMemberLimitReached):
		controllers.RenderProblem(c, http.StatusConflict, "conflict", err.Error(), nil)
	case errors.Is(err, postgres.ErrNotFound):
		controllers.RenderProblem(c, http.StatusNotFound, "not-found", err.Error(), nil)
	default:
		controllers.RenderProblem(c, http.StatusInternalServerError, "internal-error", "unexpected error", nil)
	}
}

func (ctrl *SpacesController) CreateSpace(c *gin.Context) {
	uid, ok := currentUserID(c)
	if !ok {
		return
	}
	var req struct {
		Name          string `json:"name"`
		OwnerNickname string `json:"owner_nickname"`
	}
	if err := c.ShouldBindJSON(&req); err != nil {
		controllers.RenderProblem(c, http.StatusBadRequest, "bad-request", err.Error(), nil)
		return
	}
	sum, err := ctrl.svc.CreateSpace(c.Request.Context(), uid, req.Name, req.OwnerNickname, 7*24*time.Hour)
	if err != nil {
		mapSpaceErr(c, err)
		return
	}
	c.JSON(http.StatusCreated, gin.H{
		"id":          sum.Space.ID.String(),
		"name":        sum.Name,
		"invite_code": sum.InviteCode,
		"currency":    sum.Space.Currency,
	})
}

func (ctrl *SpacesController) ListSpaces(c *gin.Context) {
	uid, ok := currentUserID(c)
	if !ok {
		return
	}
	items, err := ctrl.svc.ListSpaces(c.Request.Context(), uid)
	if err != nil {
		mapSpaceErr(c, err)
		return
	}
	out := make([]gin.H, len(items))
	for i, it := range items {
		out[i] = gin.H{"id": it.Space.ID.String(), "name": it.Name, "currency": it.Space.Currency}
	}
	c.JSON(http.StatusOK, gin.H{"spaces": out})
}

func (ctrl *SpacesController) JoinSpace(c *gin.Context) {
	uid, ok := currentUserID(c)
	if !ok {
		return
	}
	var req struct {
		InviteCode    string  `json:"invite_code"`
		Nickname      string  `json:"nickname"`
		ClaimMemberID *string `json:"claim_member_id"`
	}
	if err := c.ShouldBindJSON(&req); err != nil {
		controllers.RenderProblem(c, http.StatusBadRequest, "bad-request", err.Error(), nil)
		return
	}
	var claimID *uuidv7.UUID
	if req.ClaimMemberID != nil && *req.ClaimMemberID != "" {
		id, err := uuidv7.Parse(*req.ClaimMemberID)
		if err != nil {
			controllers.RenderProblem(c, http.StatusUnprocessableEntity, "invalid-params", "invalid claim_member_id", nil)
			return
		}
		claimID = &id
	}
	sp, m, err := ctrl.svc.JoinSpace(c.Request.Context(), uid, req.InviteCode, req.Nickname, claimID)
	if err != nil {
		mapSpaceErr(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"space_id": sp.ID.String(), "member_id": m.ID.String(), "role": m.Role})
}

func (ctrl *SpacesController) GetSpace(c *gin.Context) {
	spaceID, err := uuidv7.Parse(c.Param("space_id"))
	if err != nil {
		controllers.RenderProblem(c, http.StatusNotFound, "not-found", "space not found", nil)
		return
	}
	sp, err := ctrl.repo.GetSpaceByID(c.Request.Context(), spaceID)
	if err != nil {
		mapSpaceErr(c, err)
		return
	}
	members, err := ctrl.repo.ListActiveMembers(c.Request.Context(), spaceID)
	if err != nil {
		mapSpaceErr(c, err)
		return
	}
	bal, plan, err := ctrl.balances.SettlementPlan(c.Request.Context(), spaceID)
	if err != nil {
		mapSpaceErr(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{
		"id":              sp.ID.String(),
		"currency":        sp.Currency,
		"member_count":    len(members),
		"balances":        bal,
		"settlement_plan": plan,
	})
}

func (ctrl *SpacesController) UpdateSpace(c *gin.Context) {
	uid, ok := currentUserID(c)
	if !ok {
		return
	}
	spaceID, err := uuidv7.Parse(c.Param("space_id"))
	if err != nil {
		controllers.RenderProblem(c, http.StatusNotFound, "not-found", "space not found", nil)
		return
	}
	var req struct {
		Name string `json:"name"`
	}
	if err := c.ShouldBindJSON(&req); err != nil {
		controllers.RenderProblem(c, http.StatusBadRequest, "bad-request", err.Error(), nil)
		return
	}
	if err := ctrl.svc.RenameSpace(c.Request.Context(), uid, spaceID, req.Name); err != nil {
		mapSpaceErr(c, err)
		return
	}
	c.Status(http.StatusNoContent)
}

func (ctrl *SpacesController) DeleteSpace(c *gin.Context) {
	uid, ok := currentUserID(c)
	if !ok {
		return
	}
	spaceID, err := uuidv7.Parse(c.Param("space_id"))
	if err != nil {
		controllers.RenderProblem(c, http.StatusNotFound, "not-found", "space not found", nil)
		return
	}
	if err := ctrl.svc.DeleteSpace(c.Request.Context(), uid, spaceID); err != nil {
		mapSpaceErr(c, err)
		return
	}
	c.Status(http.StatusNoContent)
}

func (ctrl *SpacesController) RotateInviteCode(c *gin.Context) {
	uid, ok := currentUserID(c)
	if !ok {
		return
	}
	spaceID, err := uuidv7.Parse(c.Param("space_id"))
	if err != nil {
		controllers.RenderProblem(c, http.StatusNotFound, "not-found", "space not found", nil)
		return
	}
	code, exp, err := ctrl.svc.RotateInviteCode(c.Request.Context(), uid, spaceID, 7*24*time.Hour)
	if err != nil {
		mapSpaceErr(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"invite_code": code, "expires_at": exp})
}

func (ctrl *SpacesController) AddPlaceholderMember(c *gin.Context) {
	uid, ok := currentUserID(c)
	if !ok {
		return
	}
	spaceID, err := uuidv7.Parse(c.Param("space_id"))
	if err != nil {
		controllers.RenderProblem(c, http.StatusNotFound, "not-found", "space not found", nil)
		return
	}
	var req struct {
		Nickname string `json:"nickname"`
	}
	if err := c.ShouldBindJSON(&req); err != nil {
		controllers.RenderProblem(c, http.StatusBadRequest, "bad-request", err.Error(), nil)
		return
	}
	m, err := ctrl.svc.AddPlaceholderMember(c.Request.Context(), uid, spaceID, req.Nickname)
	if err != nil {
		mapSpaceErr(c, err)
		return
	}
	c.JSON(http.StatusCreated, gin.H{"member_id": m.ID.String(), "kind": m.Kind})
}

func (ctrl *SpacesController) RemoveMember(c *gin.Context) {
	uid, ok := currentUserID(c)
	if !ok {
		return
	}
	spaceID, err := uuidv7.Parse(c.Param("space_id"))
	if err != nil {
		controllers.RenderProblem(c, http.StatusNotFound, "not-found", "space not found", nil)
		return
	}
	memberID, err := uuidv7.Parse(c.Param("member_id"))
	if err != nil {
		controllers.RenderProblem(c, http.StatusNotFound, "not-found", "member not found", nil)
		return
	}
	if err := ctrl.svc.RemoveMember(c.Request.Context(), uid, spaceID, memberID); err != nil {
		mapSpaceErr(c, err)
		return
	}
	c.Status(http.StatusNoContent)
}

func (ctrl *SpacesController) ListExpenses(c *gin.Context) {
	spaceID, err := uuidv7.Parse(c.Param("space_id"))
	if err != nil {
		controllers.RenderProblem(c, http.StatusNotFound, "not-found", "space not found", nil)
		return
	}
	items, err := ctrl.repo.ListExpenses(c.Request.Context(), spaceID, 50, nil, nil)
	if err != nil {
		mapSpaceErr(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"expenses": items})
}

func (ctrl *SpacesController) AddExpense(c *gin.Context) {
	uid, ok := currentUserID(c)
	if !ok {
		return
	}
	actor, ok := middleware.SpaceMemberFromContext(c)
	if !ok || actor == nil {
		controllers.RenderProblem(c, http.StatusNotFound, "not-found", "space not found", nil)
		return
	}
	spaceID, err := uuidv7.Parse(c.Param("space_id"))
	if err != nil {
		controllers.RenderProblem(c, http.StatusNotFound, "not-found", "space not found", nil)
		return
	}
	var req struct {
		PaidByMemberID   string `json:"paid_by_member_id"`
		TotalAmountMinor int64  `json:"total_amount_minor"`
		Description      string `json:"description"`
		SplitType        string `json:"split_type"`
		Shares           []struct {
			MemberID    string `json:"member_id"`
			AmountMinor int64  `json:"amount_minor"`
			PercentBP   *int   `json:"percent_bp"`
		} `json:"shares"`
	}
	if err := c.ShouldBindJSON(&req); err != nil {
		controllers.RenderProblem(c, http.StatusBadRequest, "bad-request", err.Error(), nil)
		return
	}
	payerID, err := uuidv7.Parse(req.PaidByMemberID)
	if err != nil {
		controllers.RenderProblem(c, http.StatusUnprocessableEntity, "invalid-params", "invalid paid_by_member_id", nil)
		return
	}
	parts := make([]spaces.ExpenseShareInput, len(req.Shares))
	for i, sh := range req.Shares {
		mid, err := uuidv7.Parse(sh.MemberID)
		if err != nil {
			controllers.RenderProblem(c, http.StatusUnprocessableEntity, "invalid-params", "invalid share member_id", nil)
			return
		}
		parts[i] = spaces.ExpenseShareInput{MemberID: mid, AmountMinor: sh.AmountMinor, PercentBP: sh.PercentBP}
	}
	exp, err := ctrl.svc.AddExpense(c.Request.Context(), spaces.AddExpenseInput{
		SpaceID:          spaceID,
		ActorMemberID:    actor.ID,
		ActorUserID:      uid,
		PaidByMemberID:   payerID,
		TotalAmountMinor: req.TotalAmountMinor,
		Description:      req.Description,
		SplitType:        entities.SplitType(req.SplitType),
		Participants:     parts,
	})
	if err != nil {
		mapSpaceErr(c, err)
		return
	}
	c.JSON(http.StatusCreated, gin.H{"id": exp.ID.String(), "total_amount_minor": exp.TotalAmountMinor})
}

func (ctrl *SpacesController) DeleteExpense(c *gin.Context) {
	uid, ok := currentUserID(c)
	if !ok {
		return
	}
	spaceID, err := uuidv7.Parse(c.Param("space_id"))
	if err != nil {
		controllers.RenderProblem(c, http.StatusNotFound, "not-found", "space not found", nil)
		return
	}
	expID, err := uuidv7.Parse(c.Param("expense_id"))
	if err != nil {
		controllers.RenderProblem(c, http.StatusNotFound, "not-found", "expense not found", nil)
		return
	}
	if err := ctrl.svc.DeleteExpense(c.Request.Context(), uid, spaceID, expID); err != nil {
		mapSpaceErr(c, err)
		return
	}
	c.Status(http.StatusNoContent)
}

func (ctrl *SpacesController) GetSettlementPlan(c *gin.Context) {
	spaceID, err := uuidv7.Parse(c.Param("space_id"))
	if err != nil {
		controllers.RenderProblem(c, http.StatusNotFound, "not-found", "space not found", nil)
		return
	}
	bal, plan, err := ctrl.balances.SettlementPlan(c.Request.Context(), spaceID)
	if err != nil {
		mapSpaceErr(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"balances": bal, "transfers": plan})
}

func (ctrl *SpacesController) CreateSettlement(c *gin.Context) {
	uid, ok := currentUserID(c)
	if !ok {
		return
	}
	actor, ok := middleware.SpaceMemberFromContext(c)
	if !ok || actor == nil {
		controllers.RenderProblem(c, http.StatusNotFound, "not-found", "space not found", nil)
		return
	}
	spaceID, err := uuidv7.Parse(c.Param("space_id"))
	if err != nil {
		controllers.RenderProblem(c, http.StatusNotFound, "not-found", "space not found", nil)
		return
	}
	var req struct {
		FromMemberID string  `json:"from_member_id"`
		ToMemberID   string  `json:"to_member_id"`
		AmountMinor  int64   `json:"amount_minor"`
		Method       *string `json:"method"`
	}
	if err := c.ShouldBindJSON(&req); err != nil {
		controllers.RenderProblem(c, http.StatusBadRequest, "bad-request", err.Error(), nil)
		return
	}
	fromID, err := uuidv7.Parse(req.FromMemberID)
	if err != nil {
		controllers.RenderProblem(c, http.StatusUnprocessableEntity, "invalid-params", "invalid from_member_id", nil)
		return
	}
	toID, err := uuidv7.Parse(req.ToMemberID)
	if err != nil {
		controllers.RenderProblem(c, http.StatusUnprocessableEntity, "invalid-params", "invalid to_member_id", nil)
		return
	}
	st, err := ctrl.svc.CreateSettlement(c.Request.Context(), uid, spaceID, actor.ID, fromID, toID, req.AmountMinor, req.Method)
	if err != nil {
		mapSpaceErr(c, err)
		return
	}
	c.JSON(http.StatusCreated, gin.H{"id": st.ID.String(), "status": st.Status})
}

func (ctrl *SpacesController) ConfirmSettlement(c *gin.Context) {
	uid, ok := currentUserID(c)
	if !ok {
		return
	}
	actor, ok := middleware.SpaceMemberFromContext(c)
	if !ok || actor == nil {
		controllers.RenderProblem(c, http.StatusNotFound, "not-found", "space not found", nil)
		return
	}
	spaceID, err := uuidv7.Parse(c.Param("space_id"))
	if err != nil {
		controllers.RenderProblem(c, http.StatusNotFound, "not-found", "space not found", nil)
		return
	}
	rawSID := strings.TrimSuffix(c.Param("settlement_id"), ":confirm")
	sid, err := uuidv7.Parse(rawSID)
	if err != nil {
		controllers.RenderProblem(c, http.StatusNotFound, "not-found", "settlement not found", nil)
		return
	}
	st, err := ctrl.svc.ConfirmSettlement(c.Request.Context(), uid, spaceID, actor.ID, sid)
	if err != nil {
		mapSpaceErr(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"id": st.ID.String(), "status": st.Status, "confirmed_at": st.ConfirmedAt})
}

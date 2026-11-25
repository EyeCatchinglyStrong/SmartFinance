package v1

import (
	"errors"
	"net/http"
	"strconv"
	"strings"

	"github.com/gin-gonic/gin"

	portpg "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports/postgres"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/uuidv7"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/controllers"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/usecase/admin"
)

// AdminStudioController exposes Parser Studio endpoints under /admin/v1/.
type AdminStudioController struct {
	svc *admin.StudioService
}

func NewAdminStudioController(svc *admin.StudioService) *AdminStudioController {
	return &AdminStudioController{svc: svc}
}

func (ctrl *AdminStudioController) ListTemplates(c *gin.Context) {
	items, ver, err := ctrl.svc.ListTemplates(c.Request.Context())
	if err != nil {
		mapAdminErr(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{
		"bundle_version": ver,
		"templates":      items,
	})
}

func (ctrl *AdminStudioController) ListBundles(c *gin.Context) {
	limit := 20
	if raw := c.Query("limit"); raw != "" {
		if n, err := strconv.Atoi(raw); err == nil && n > 0 {
			limit = n
		}
	}
	bundles, err := ctrl.svc.ListBundles(c.Request.Context(), limit)
	if err != nil {
		mapAdminErr(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"bundles": bundles})
}

type createDraftRequest struct {
	BankID         string  `json:"bank_id" binding:"required"`
	BaseTemplateID *string `json:"base_template_id"`
	ProposalID     *string `json:"proposal_id"`
	YAML           string  `json:"yaml" binding:"required"`
}

func (ctrl *AdminStudioController) CreateDraft(c *gin.Context) {
	uid, ok := currentUserID(c)
	if !ok {
		return
	}
	var req createDraftRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		controllers.RenderProblem(c, http.StatusUnprocessableEntity, "invalid-params", "invalid draft payload", nil)
		return
	}
	var propID *uuidv7.UUID
	if req.ProposalID != nil && strings.TrimSpace(*req.ProposalID) != "" {
		parsed, err := uuidv7.Parse(*req.ProposalID)
		if err != nil {
			controllers.RenderProblem(c, http.StatusUnprocessableEntity, "invalid-params", "invalid proposal_id", nil)
			return
		}
		propID = &parsed
	}
	draft, err := ctrl.svc.CreateDraft(c.Request.Context(), uid, req.BankID, req.BaseTemplateID, propID, req.YAML)
	if err != nil {
		mapAdminErr(c, err)
		return
	}
	c.JSON(http.StatusCreated, draft)
}

func (ctrl *AdminStudioController) ListDrafts(c *gin.Context) {
	items, err := ctrl.svc.ListDrafts(c.Request.Context(), 50)
	if err != nil {
		mapAdminErr(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"drafts": items})
}

func parseDraftParam(c *gin.Context) (uuidv7.UUID, bool) {
	raw := strings.TrimSpace(c.Param("draft_id"))
	raw = strings.TrimSuffix(raw, ":test")
	id, err := uuidv7.Parse(raw)
	if err != nil {
		controllers.RenderProblem(c, http.StatusNotFound, "not-found", "draft not found", nil)
		return uuidv7.UUID{}, false
	}
	return id, true
}

func (ctrl *AdminStudioController) GetDraft(c *gin.Context) {
	id, ok := parseDraftParam(c)
	if !ok {
		return
	}
	draft, err := ctrl.svc.GetDraft(c.Request.Context(), id)
	if err != nil {
		if errors.Is(err, portpg.ErrNotFound) {
			controllers.RenderProblem(c, http.StatusNotFound, "not-found", "draft not found", nil)
			return
		}
		mapAdminErr(c, err)
		return
	}
	c.JSON(http.StatusOK, draft)
}

type updateDraftRequest struct {
	Version int    `json:"version" binding:"required"`
	YAML    string `json:"yaml" binding:"required"`
}

func (ctrl *AdminStudioController) UpdateDraft(c *gin.Context) {
	uid, ok := currentUserID(c)
	if !ok {
		return
	}
	id, ok := parseDraftParam(c)
	if !ok {
		return
	}
	var req updateDraftRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		controllers.RenderProblem(c, http.StatusUnprocessableEntity, "invalid-params", "invalid draft update payload", nil)
		return
	}
	draft, err := ctrl.svc.UpdateDraft(c.Request.Context(), uid, id, req.Version, req.YAML)
	if err != nil {
		if errors.Is(err, portpg.ErrNotFound) {
			controllers.RenderProblem(c, http.StatusNotFound, "not-found", "draft not found", nil)
			return
		}
		mapAdminErr(c, err)
		return
	}
	c.JSON(http.StatusOK, draft)
}

func (ctrl *AdminStudioController) DeleteDraft(c *gin.Context) {
	id, ok := parseDraftParam(c)
	if !ok {
		return
	}
	if err := ctrl.svc.DeleteDraft(c.Request.Context(), id); err != nil {
		if errors.Is(err, portpg.ErrNotFound) {
			controllers.RenderProblem(c, http.StatusNotFound, "not-found", "draft not found", nil)
			return
		}
		mapAdminErr(c, err)
		return
	}
	c.Status(http.StatusNoContent)
}

func (ctrl *AdminStudioController) TestDraft(c *gin.Context) {
	uid, ok := currentUserID(c)
	if !ok {
		return
	}
	id, ok := parseDraftParam(c)
	if !ok {
		return
	}
	rep, err := ctrl.svc.TestDraft(c.Request.Context(), uid, id)
	if err != nil {
		if errors.Is(err, portpg.ErrNotFound) {
			controllers.RenderProblem(c, http.StatusNotFound, "not-found", "draft not found", nil)
			return
		}
		mapAdminErr(c, err)
		return
	}
	c.JSON(http.StatusOK, rep)
}

type publishBundleRequest struct {
	TOTPCode              string   `json:"totp_code" binding:"required"`
	DraftIDs              []string `json:"draft_ids"`
	ExpectedActiveVersion int      `json:"expected_active_version"`
}

func (ctrl *AdminStudioController) PublishBundle(c *gin.Context) {
	uid, ok := currentUserID(c)
	if !ok {
		return
	}
	var req publishBundleRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		controllers.RenderProblem(c, http.StatusUnprocessableEntity, "invalid-params", "invalid publish payload", nil)
		return
	}
	ids := make([]uuidv7.UUID, 0, len(req.DraftIDs))
	for _, raw := range req.DraftIDs {
		id, err := uuidv7.Parse(raw)
		if err != nil {
			controllers.RenderProblem(c, http.StatusUnprocessableEntity, "invalid-params", "invalid draft_id", nil)
			return
		}
		ids = append(ids, id)
	}
	res, err := ctrl.svc.PublishBundle(c.Request.Context(), uid, req.TOTPCode, ids, req.ExpectedActiveVersion)
	if err != nil {
		if errors.Is(err, portpg.ErrNotFound) {
			controllers.RenderProblem(c, http.StatusNotFound, "not-found", "draft not found", nil)
			return
		}
		mapAdminErr(c, err)
		return
	}
	c.JSON(http.StatusCreated, res)
}

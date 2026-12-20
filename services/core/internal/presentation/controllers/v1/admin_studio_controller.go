package v1

import (
	"errors"
	"net/http"
	"strconv"
	"strings"
	"time"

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
	var bundleSHA, keyID string
	if bundles, berr := ctrl.svc.ListBundles(c.Request.Context(), 1); berr == nil && len(bundles) > 0 {
		bundleSHA = bundles[0].SHA256
		keyID = bundles[0].KeyID
	}
	c.JSON(http.StatusOK, toAdminTemplateListDTO(items, ver, bundleSHA, keyID))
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
	out := make([]bundleInfoDTO, 0, len(bundles))
	for _, b := range bundles {
		out = append(out, toBundleInfoDTO(b))
	}
	c.JSON(http.StatusOK, gin.H{"bundles": out})
}

type createDraftRequest struct {
	Source         string  `json:"source" binding:"required"`
	TemplateID     *string `json:"template_id"`
	BaseTemplateID *string `json:"base_template_id"`
	ProposalID     *string `json:"proposal_id"`
	BankID         string  `json:"bank_id"`
	YAML           string  `json:"yaml"`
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
	bankID := strings.TrimSpace(req.BankID)
	baseTemplateID := req.BaseTemplateID
	if baseTemplateID == nil && req.TemplateID != nil && strings.TrimSpace(*req.TemplateID) != "" {
		t := strings.TrimSpace(*req.TemplateID)
		baseTemplateID = &t
	}
	yamlBody := strings.TrimSpace(req.YAML)
	var propID *uuidv7.UUID

	switch strings.TrimSpace(req.Source) {
	case "proposal":
		if req.ProposalID == nil || strings.TrimSpace(*req.ProposalID) == "" {
			controllers.RenderProblem(c, http.StatusUnprocessableEntity, "invalid-params", "proposal_id is required when source is proposal", nil)
			return
		}
		parsed, err := uuidv7.Parse(strings.TrimSpace(*req.ProposalID))
		if err != nil {
			controllers.RenderProblem(c, http.StatusUnprocessableEntity, "invalid-params", "invalid proposal_id", nil)
			return
		}
		propID = &parsed
		prop, err := ctrl.svc.GetProposal(c.Request.Context(), parsed)
		if err != nil {
			if errors.Is(err, portpg.ErrNotFound) {
				controllers.RenderProblem(c, http.StatusNotFound, "not-found", "proposal not found", nil)
				return
			}
			mapAdminErr(c, err)
			return
		}
		if bankID == "" {
			bankID = prop.BankID
		}
		if baseTemplateID == nil {
			baseTemplateID = prop.BaseTemplateID
		}
		if yamlBody == "" {
			yamlBody = strings.TrimSpace(prop.ProposedYAML)
		}
	case "template":
		if baseTemplateID == nil || strings.TrimSpace(*baseTemplateID) == "" {
			controllers.RenderProblem(c, http.StatusUnprocessableEntity, "invalid-params", "template_id is required when source is template", nil)
			return
		}
		if bankID == "" {
			bankID = "bank-unknown"
		}
	case "empty":
		if bankID == "" {
			controllers.RenderProblem(c, http.StatusUnprocessableEntity, "invalid-params", "bank_id is required when source is empty", nil)
			return
		}
	default:
		controllers.RenderProblem(c, http.StatusUnprocessableEntity, "invalid-params", "source must be one of template, proposal, empty", nil)
		return
	}

	if yamlBody == "" {
		yamlBody = "id: draft_" + bankID + "\nbank_id: " + bankID + "\npattern: '^$'\nfixtures: []\n"
	}

	draft, err := ctrl.svc.CreateDraft(c.Request.Context(), uid, bankID, baseTemplateID, propID, yamlBody)
	if err != nil {
		mapAdminErr(c, err)
		return
	}
	c.JSON(http.StatusCreated, toTemplateDraftDTO(draft))
}

func (ctrl *AdminStudioController) ListDrafts(c *gin.Context) {
	items, err := ctrl.svc.ListDrafts(c.Request.Context(), 50)
	if err != nil {
		mapAdminErr(c, err)
		return
	}
	out := make([]templateDraftDTO, 0, len(items))
	for i := range items {
		out = append(out, toTemplateDraftDTO(&items[i]))
	}
	c.JSON(http.StatusOK, gin.H{"drafts": out})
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
	c.JSON(http.StatusOK, toTemplateDraftDTO(draft))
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
	c.JSON(http.StatusOK, toTemplateDraftDTO(draft))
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
	c.JSON(http.StatusOK, toDraftTestResultDTO(*rep))
}

type publishBundleRequest struct {
	TOTP                  string   `json:"totp" binding:"required"`
	DraftIDs              []string `json:"draft_ids" binding:"required,min=1"`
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
	res, err := ctrl.svc.PublishBundle(c.Request.Context(), uid, req.TOTP, ids, req.ExpectedActiveVersion)
	if err != nil {
		if errors.Is(err, portpg.ErrNotFound) {
			controllers.RenderProblem(c, http.StatusNotFound, "not-found", "draft not found", nil)
			return
		}
		mapAdminErr(c, err)
		return
	}
	c.JSON(http.StatusCreated, bundleInfoDTO{
		Version:       res.Version,
		SHA256:        res.SHA256,
		KeyID:         res.KeyID,
		PublishedAt:   time.Now().UTC().Format(time.RFC3339),
		PublishedBy:   nil,
		TemplateCount: len(ids),
	})
}

package v1

import (
	"errors"
	"net/http"
	"strings"

	"github.com/gin-gonic/gin"

	portpg "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports/postgres"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/uuidv7"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/controllers"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/usecase/admin"
)

// AdminProposalsController exposes AI proposals and quality endpoints under /admin/v1/.
type AdminProposalsController struct {
	svc *admin.ProposalService
}

func NewAdminProposalsController(svc *admin.ProposalService) *AdminProposalsController {
	return &AdminProposalsController{svc: svc}
}

func (ctrl *AdminProposalsController) ListProposals(c *gin.Context) {
	status := strings.TrimSpace(c.Query("status"))
	items, err := ctrl.svc.ListProposals(c.Request.Context(), status, 50)
	if err != nil {
		mapAdminErr(c, err)
		return
	}
	out := make([]templateProposalDTO, 0, len(items))
	for _, p := range items {
		out = append(out, toTemplateProposalDTO(p))
	}
	c.JSON(http.StatusOK, gin.H{"proposals": out})
}

func parseProposalParam(c *gin.Context) (uuidv7.UUID, bool) {
	raw := strings.TrimSpace(c.Param("proposal_id"))
	raw = strings.TrimSuffix(raw, ":reject")
	id, err := uuidv7.Parse(raw)
	if err != nil {
		controllers.RenderProblem(c, http.StatusNotFound, "not-found", "proposal not found", nil)
		return uuidv7.UUID{}, false
	}
	return id, true
}

func (ctrl *AdminProposalsController) GetSamples(c *gin.Context) {
	id, ok := parseProposalParam(c)
	if !ok {
		return
	}
	samples, err := ctrl.svc.GetSamples(c.Request.Context(), id)
	if err != nil {
		if errors.Is(err, portpg.ErrNotFound) {
			controllers.RenderProblem(c, http.StatusNotFound, "not-found", "proposal not found", nil)
			return
		}
		mapAdminErr(c, err)
		return
	}
	if len(samples) > 10 {
		samples = samples[:10]
	}
	out := make([]proposalSampleDTO, 0, len(samples))
	for _, s := range samples {
		out = append(out, proposalSampleDTO{
			SkeletonText: s.SkeletonText,
			DeviceCount:  s.SeenCount,
		})
	}
	c.JSON(http.StatusOK, gin.H{"samples": out})
}

type rejectProposalRequest struct {
	Reason string `json:"reason"`
}

func (ctrl *AdminProposalsController) RejectProposal(c *gin.Context) {
	uid, ok := currentUserID(c)
	if !ok {
		return
	}
	id, ok := parseProposalParam(c)
	if !ok {
		return
	}
	var req rejectProposalRequest
	if err := c.ShouldBindJSON(&req); err != nil || len(strings.TrimSpace(req.Reason)) < 3 {
		controllers.RenderProblem(c, http.StatusUnprocessableEntity, "invalid-params", "reason must be at least 3 characters", nil)
		return
	}
	if err := ctrl.svc.RejectProposal(c.Request.Context(), uid, id, req.Reason); err != nil {
		if errors.Is(err, portpg.ErrNotFound) {
			controllers.RenderProblem(c, http.StatusNotFound, "not-found", "proposal not found", nil)
			return
		}
		mapAdminErr(c, err)
		return
	}
	c.Status(http.StatusNoContent)
}

func (ctrl *AdminProposalsController) GetQuality(c *gin.Context) {
	windowDays := 1
	switch strings.TrimSpace(c.Query("window")) {
	case "", "24h":
		windowDays = 1
	case "7d":
		windowDays = 7
	case "30d":
		windowDays = 30
	default:
		controllers.RenderProblem(c, http.StatusUnprocessableEntity, "invalid-params", "window must be one of 24h, 7d, 30d", nil)
		return
	}
	stats, err := ctrl.svc.GetQuality(c.Request.Context(), windowDays)
	if err != nil {
		mapAdminErr(c, err)
		return
	}
	c.JSON(http.StatusOK, toQualityStatsDTO(stats))
}

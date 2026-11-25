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
	c.JSON(http.StatusOK, gin.H{"proposals": items})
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
	c.JSON(http.StatusOK, gin.H{"samples": samples})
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
	_ = c.ShouldBindJSON(&req)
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
	windowDays := 7
	if raw := c.Query("window_days"); raw != "" {
		if n, err := strconv.Atoi(raw); err == nil && n > 0 {
			windowDays = n
		}
	}
	stats, err := ctrl.svc.GetQuality(c.Request.Context(), windowDays)
	if err != nil {
		mapAdminErr(c, err)
		return
	}
	c.JSON(http.StatusOK, stats)
}

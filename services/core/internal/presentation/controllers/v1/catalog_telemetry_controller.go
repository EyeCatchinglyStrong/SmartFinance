package v1

import (
	"errors"
	"net/http"
	"strings"
	"time"

	"github.com/gin-gonic/gin"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/controllers"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/usecase/catalog"
)

// CatalogTelemetryController exposes /v1/catalog/skeletons and /v1/catalog/parse-stats.
type CatalogTelemetryController struct {
	svc *catalog.TelemetryService
}

func NewCatalogTelemetryController(svc *catalog.TelemetryService) *CatalogTelemetryController {
	return &CatalogTelemetryController{svc: svc}
}

type submitSkeletonsRequest struct {
	Items []catalog.SkeletonItem `json:"items" binding:"required"`
}

func currentDeviceID(c *gin.Context) (string, bool) {
	devID := strings.TrimSpace(c.GetString("device_id"))
	if devID == "" {
		devID = strings.TrimSpace(c.GetHeader("X-Device-Id"))
	}
	if devID == "" {
		controllers.RenderProblem(c, http.StatusUnauthorized, "unauthorized", "device token required", nil)
		return "", false
	}
	return devID, true
}

func (ctrl *CatalogTelemetryController) SubmitSkeletons(c *gin.Context) {
	devID, ok := currentDeviceID(c)
	if !ok {
		return
	}
	var req submitSkeletonsRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		controllers.RenderProblem(c, http.StatusUnprocessableEntity, "invalid-params", "invalid skeletons payload", nil)
		return
	}
	accepted, dropped, err := ctrl.svc.SubmitSkeletons(c.Request.Context(), devID, req.Items)
	if err != nil {
		switch {
		case errors.Is(err, catalog.ErrValidation):
			controllers.RenderProblem(c, http.StatusUnprocessableEntity, "invalid-params", err.Error(), nil)
		case errors.Is(err, catalog.ErrRateLimited):
			c.Header("Retry-After", "86400")
			controllers.RenderProblem(c, http.StatusTooManyRequests, "rate-limited", err.Error(), nil)
		case errors.Is(err, catalog.ErrAIUnavailable):
			controllers.RenderProblem(c, http.StatusServiceUnavailable, "service-unavailable", err.Error(), nil)
		default:
			controllers.RenderProblem(c, http.StatusInternalServerError, "internal-error", "skeleton submission failed", nil)
		}
		return
	}
	c.JSON(http.StatusAccepted, gin.H{
		"accepted": accepted,
		"dropped":  dropped,
	})
}

type submitParseStatsRequest struct {
	Day           string                  `json:"day" binding:"required"`
	BundleVersion int                     `json:"bundle_version" binding:"required"`
	Stats         []catalog.ParseStatItem `json:"stats" binding:"required"`
}

func (ctrl *CatalogTelemetryController) SubmitParseStats(c *gin.Context) {
	devID, ok := currentDeviceID(c)
	if !ok {
		return
	}
	var req submitParseStatsRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		controllers.RenderProblem(c, http.StatusUnprocessableEntity, "invalid-params", "invalid parse stats payload", nil)
		return
	}
	day, err := time.Parse("2006-01-02", req.Day)
	if err != nil {
		controllers.RenderProblem(c, http.StatusUnprocessableEntity, "invalid-params", "day must be YYYY-MM-DD", nil)
		return
	}
	if err := ctrl.svc.SubmitParseStats(c.Request.Context(), devID, day, req.BundleVersion, req.Stats); err != nil {
		switch {
		case errors.Is(err, catalog.ErrValidation):
			controllers.RenderProblem(c, http.StatusUnprocessableEntity, "invalid-params", err.Error(), nil)
		case errors.Is(err, catalog.ErrConflict):
			controllers.RenderProblem(c, http.StatusConflict, "conflict", err.Error(), nil)
		default:
			controllers.RenderProblem(c, http.StatusInternalServerError, "internal-error", "parse stats submission failed", nil)
		}
		return
	}
	c.Status(http.StatusAccepted)
}

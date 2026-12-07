package v1

import (
	"context"
	"net/http"

	"github.com/gin-gonic/gin"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/usecase/admin"
)

// AdminStatsProvider is the use case behind GET /admin/v1/stats.
type AdminStatsProvider interface {
	GetStats(ctx context.Context) (*admin.AdminStats, error)
}

// AdminStatsController serves GET /admin/v1/stats (005/T021, INV-9).
type AdminStatsController struct {
	svc AdminStatsProvider
}

// NewAdminStatsController creates an AdminStatsController.
func NewAdminStatsController(svc AdminStatsProvider) *AdminStatsController {
	return &AdminStatsController{svc: svc}
}

// GetStats handles GET /admin/v1/stats.
func (ctrl *AdminStatsController) GetStats(c *gin.Context) {
	stats, err := ctrl.svc.GetStats(c.Request.Context())
	if err != nil {
		panic(err)
	}
	c.JSON(http.StatusOK, stats)
}

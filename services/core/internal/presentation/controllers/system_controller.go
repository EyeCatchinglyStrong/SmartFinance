package controllers

import (
	"net/http"

	"github.com/gin-gonic/gin"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/health"
)

// SystemController handles health and readiness endpoints.
type SystemController struct {
	checker *health.Checker
}

// NewSystemController creates a new SystemController.
func NewSystemController(checker *health.Checker) *SystemController {
	return &SystemController{checker: checker}
}

// Live handles GET /live and /healthz (liveness check with no IO).
func (ctrl *SystemController) Live(c *gin.Context) {
	c.JSON(http.StatusOK, gin.H{"status": "alive"})
}

// Ready handles GET /ready, /readyz, and /health (readiness check with 1s timeout).
func (ctrl *SystemController) Ready(c *gin.Context) {
	if ctrl.checker == nil {
		c.JSON(http.StatusOK, gin.H{"status": "ok"})
		return
	}

	status, checks := ctrl.checker.CheckReadiness(c.Request.Context())
	res := gin.H{
		"status": status,
		"checks": checks,
	}

	if status == "not_ready" {
		c.JSON(http.StatusServiceUnavailable, res)
		return
	}

	c.JSON(http.StatusOK, res)
}

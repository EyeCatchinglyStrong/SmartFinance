package v1

import (
	"context"
	"net/http"
	"strconv"
	"strings"

	"github.com/gin-gonic/gin"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/uuidv7"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/controllers"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/usecase/account"
)

// AccountDeleter abstracts account & device deletion use cases for AccountController.
type AccountDeleter interface {
	ByUserID(ctx context.Context, userID uuidv7.UUID) (*account.DeleteResult, error)
	RevokeDevice(ctx context.Context, deviceID uuidv7.UUID, deleteLinkedUser bool, callerUserID *uuidv7.UUID) error
}

// AccountRateLimiter enforces the 5/hour/device deletion rate limit (017 FR-040).
type AccountRateLimiter interface {
	Allow(ctx context.Context, deviceID string) (bool, error)
}

// AccountController handles DELETE /v1/me and DELETE /v1/devices/me.
type AccountController struct {
	deleter AccountDeleter
	limiter AccountRateLimiter
}

// NewAccountController constructs an AccountController.
func NewAccountController(deleter AccountDeleter, limiter AccountRateLimiter) *AccountController {
	return &AccountController{deleter: deleter, limiter: limiter}
}

// DeleteMe handles DELETE /v1/me (idempotent 204 No Content).
func (ctrl *AccountController) DeleteMe(c *gin.Context) {
	if ctrl.deleter == nil {
		controllers.RenderProblem(c, http.StatusServiceUnavailable, "service-unavailable", "account deletion unavailable", nil)
		return
	}

	rawUID := strings.TrimSpace(c.GetString("user_id"))
	if rawUID == "" {
		controllers.RenderProblem(c, http.StatusUnauthorized, "unauthorized", "authenticated user required", nil)
		return
	}
	uid, err := uuidv7.Parse(rawUID)
	if err != nil {
		controllers.RenderProblem(c, http.StatusUnauthorized, "unauthorized", "invalid user identity", nil)
		return
	}

	if !ctrl.checkRateLimit(c, strings.TrimSpace(c.GetString("device_id"))) {
		return
	}

	if _, err := ctrl.deleter.ByUserID(c.Request.Context(), uid); err != nil {
		controllers.RenderError(c, err)
		return
	}
	c.Status(http.StatusNoContent)
}

// DeleteMyDevice handles DELETE /v1/devices/me?delete_linked_user=true|false (204 No Content).
func (ctrl *AccountController) DeleteMyDevice(c *gin.Context) {
	if ctrl.deleter == nil {
		controllers.RenderProblem(c, http.StatusServiceUnavailable, "service-unavailable", "device revocation unavailable", nil)
		return
	}

	rawDID := strings.TrimSpace(c.GetString("device_id"))
	if rawDID == "" {
		controllers.RenderProblem(c, http.StatusUnauthorized, "unauthorized", "authenticated device required", nil)
		return
	}
	did, err := uuidv7.Parse(rawDID)
	if err != nil {
		controllers.RenderProblem(c, http.StatusUnauthorized, "unauthorized", "invalid device identity", nil)
		return
	}

	deleteLinked := false
	if q := strings.TrimSpace(c.Query("delete_linked_user")); q != "" {
		parsed, err := strconv.ParseBool(q)
		if err != nil {
			controllers.RenderProblem(c, http.StatusUnprocessableEntity, "validation-failed", "delete_linked_user must be boolean", nil)
			return
		}
		deleteLinked = parsed
	}

	var callerUID *uuidv7.UUID
	if rawUID := strings.TrimSpace(c.GetString("user_id")); rawUID != "" {
		parsedUID, err := uuidv7.Parse(rawUID)
		if err != nil {
			controllers.RenderProblem(c, http.StatusUnauthorized, "unauthorized", "invalid user identity", nil)
			return
		}
		callerUID = &parsedUID
	}

	if !ctrl.checkRateLimit(c, rawDID) {
		return
	}

	if err := ctrl.deleter.RevokeDevice(c.Request.Context(), did, deleteLinked, callerUID); err != nil {
		controllers.RenderError(c, err)
		return
	}
	c.Status(http.StatusNoContent)
}

func (ctrl *AccountController) checkRateLimit(c *gin.Context, key string) bool {
	if ctrl.limiter == nil || key == "" {
		return true
	}
	allowed, err := ctrl.limiter.Allow(c.Request.Context(), key)
	if err != nil {
		controllers.RenderProblem(c, http.StatusServiceUnavailable, "service-unavailable", "rate limiter unavailable", nil)
		return false
	}
	if !allowed {
		c.Header("Retry-After", "3600")
		controllers.RenderProblem(c, http.StatusTooManyRequests, "rate-limited", "too many deletion requests", nil)
		return false
	}
	return true
}

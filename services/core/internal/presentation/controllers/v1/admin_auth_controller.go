package v1

import (
	"errors"
	"net/http"

	"github.com/gin-gonic/gin"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/controllers"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/middleware"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/usecase/admin"
)

// AdminAuthController exposes /admin/v1/auth/* endpoints.
type AdminAuthController struct {
	svc *admin.AuthService
}

func NewAdminAuthController(svc *admin.AuthService) *AdminAuthController {
	return &AdminAuthController{svc: svc}
}

type adminLoginRequest struct {
	Email    string `json:"email" binding:"required,email"`
	Password string `json:"password" binding:"required"`
	TOTPCode string `json:"totp_code" binding:"required"`
}

type adminRefreshRequest struct {
	RefreshToken string `json:"refresh_token"`
}

type adminChangePasswordRequest struct {
	CurrentPassword string `json:"current_password" binding:"required"`
	NewPassword     string `json:"new_password" binding:"required"`
}

func mapAdminErr(c *gin.Context, err error) {
	switch {
	case errors.Is(err, admin.ErrRateLimited):
		c.Header("Retry-After", "3600")
		controllers.RenderProblem(c, http.StatusTooManyRequests, "rate-limited", err.Error(), nil)
	case errors.Is(err, admin.ErrAccountLocked):
		controllers.RenderProblem(c, http.StatusLocked, "account-locked", err.Error(), nil)
	case errors.Is(err, admin.ErrUnauthorized):
		controllers.RenderProblem(c, http.StatusUnauthorized, "unauthorized", err.Error(), nil)
	case errors.Is(err, admin.ErrForbidden):
		controllers.RenderProblem(c, http.StatusForbidden, "forbidden", err.Error(), nil)
	case errors.Is(err, admin.ErrWeakPassword), errors.Is(err, admin.ErrDraftTooLarge), errors.Is(err, admin.ErrDraftValidation), errors.Is(err, admin.ErrInvalidDraftPayload):
		controllers.RenderProblem(c, http.StatusUnprocessableEntity, "invalid-params", err.Error(), nil)
	case errors.Is(err, admin.ErrConflict):
		controllers.RenderProblem(c, http.StatusConflict, "conflict", err.Error(), nil)
	case errors.Is(err, admin.ErrSignerUnavailable), errors.Is(err, admin.ErrAIUnavailable):
		controllers.RenderProblem(c, http.StatusServiceUnavailable, "service-unavailable", err.Error(), nil)
	default:
		controllers.RenderProblem(c, http.StatusInternalServerError, "internal-error", "admin operation failed", nil)
	}
}

func (ctrl *AdminAuthController) Login(c *gin.Context) {
	var req adminLoginRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		controllers.RenderProblem(c, http.StatusUnprocessableEntity, "invalid-params", "invalid login payload", nil)
		return
	}
	res, err := ctrl.svc.Login(c.Request.Context(), req.Email, req.Password, req.TOTPCode, c.ClientIP())
	if err != nil {
		mapAdminErr(c, err)
		return
	}
	c.SetSameSite(http.SameSiteStrictMode)
	c.SetCookie(middleware.AdminRefreshCookie, res.RefreshToken, int(admin.RefreshTokenTTL.Seconds()), "/admin/v1/auth", "", true, true)
	c.JSON(http.StatusOK, gin.H{
		"access_token":         res.AccessToken,
		"refresh_token":        res.RefreshToken,
		"expires_in":           res.ExpiresInSeconds,
		"must_change_password": res.MustChangePassword,
		"permissions":          res.Permissions,
	})
}

func (ctrl *AdminAuthController) Refresh(c *gin.Context) {
	var req adminRefreshRequest
	_ = c.ShouldBindJSON(&req)
	tok := req.RefreshToken
	if tok == "" {
		if ck, err := c.Cookie(middleware.AdminRefreshCookie); err == nil {
			tok = ck
		}
	}
	if tok == "" {
		controllers.RenderProblem(c, http.StatusUnauthorized, "unauthorized", "refresh token required", nil)
		return
	}
	res, err := ctrl.svc.Refresh(c.Request.Context(), tok)
	if err != nil {
		mapAdminErr(c, err)
		return
	}
	c.SetSameSite(http.SameSiteStrictMode)
	c.SetCookie(middleware.AdminRefreshCookie, res.RefreshToken, int(admin.RefreshTokenTTL.Seconds()), "/admin/v1/auth", "", true, true)
	c.JSON(http.StatusOK, gin.H{
		"access_token":         res.AccessToken,
		"refresh_token":        res.RefreshToken,
		"expires_in":           res.ExpiresInSeconds,
		"must_change_password": res.MustChangePassword,
		"permissions":          res.Permissions,
	})
}

func (ctrl *AdminAuthController) Logout(c *gin.Context) {
	var req adminRefreshRequest
	_ = c.ShouldBindJSON(&req)
	tok := req.RefreshToken
	if tok == "" {
		if ck, err := c.Cookie(middleware.AdminRefreshCookie); err == nil {
			tok = ck
		}
	}
	_ = ctrl.svc.Logout(c.Request.Context(), tok)
	c.SetSameSite(http.SameSiteStrictMode)
	c.SetCookie(middleware.AdminRefreshCookie, "", -1, "/admin/v1/auth", "", true, true)
	c.Status(http.StatusNoContent)
}

func (ctrl *AdminAuthController) ChangePassword(c *gin.Context) {
	uid, ok := currentUserID(c)
	if !ok {
		return
	}
	var req adminChangePasswordRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		controllers.RenderProblem(c, http.StatusUnprocessableEntity, "invalid-params", "invalid password payload", nil)
		return
	}
	if err := ctrl.svc.ChangePassword(c.Request.Context(), uid, req.CurrentPassword, req.NewPassword); err != nil {
		mapAdminErr(c, err)
		return
	}
	c.Status(http.StatusNoContent)
}

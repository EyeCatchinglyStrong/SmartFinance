package middleware

import (
	"net/http"
	"strings"

	"github.com/gin-gonic/gin"
)

const (
	contextKeyAdminPerms  = "admin_permissions"
	contextKeyMustChange  = "admin_must_change_password"
	AdminRefreshCookie    = "sf_admin_refresh"
	AdminAccessCookieName = "sf_admin_access"
)

// AdminVerifiedClaims holds verified claims extracted by an AdminTokenVerifier.
type AdminVerifiedClaims struct {
	UserID             string
	Aud                string
	Role               string
	Permissions        []string
	MustChangePassword bool
}

// AdminTokenVerifier verifies an admin bearer token.
type AdminTokenVerifier interface {
	VerifyAdminToken(token string) (*AdminVerifiedClaims, error)
}

// AdminAuthMiddleware enforces admin authentication, aud=admin, role=admin, and must_change_password gating.
func AdminAuthMiddleware(verifier AdminTokenVerifier) gin.HandlerFunc {
	return func(c *gin.Context) {
		token := extractBearer(c.GetHeader("Authorization"))
		if token == "" {
			if ck, err := c.Cookie(AdminAccessCookieName); err == nil {
				token = strings.TrimSpace(ck)
			}
		}
		if token == "" || verifier == nil {
			writeProblem(c, http.StatusUnauthorized, "unauthorized", "admin bearer token required")
			return
		}
		claims, err := verifier.VerifyAdminToken(token)
		if err != nil || claims == nil {
			writeProblem(c, http.StatusUnauthorized, "unauthorized", "invalid or expired admin token")
			return
		}
		if claims.Aud != "admin" || claims.Role != "admin" {
			writeProblem(c, http.StatusForbidden, "forbidden", "admin audience and role required")
			return
		}
		if claims.MustChangePassword {
			p := c.Request.URL.Path
			if p != "/admin/v1/auth/password" && p != "/admin/v1/auth/logout" {
				writeProblem(c, http.StatusForbidden, "must-change-password", "password change required before accessing admin resources")
				return
			}
		}
		c.Set("user_id", claims.UserID)
		c.Set(contextKeyAdminPerms, claims.Permissions)
		c.Set(contextKeyMustChange, claims.MustChangePassword)
		c.Next()
	}
}

// RequireAdminPermission enforces that the authenticated admin holds perm (or "*").
func RequireAdminPermission(perm string) gin.HandlerFunc {
	return func(c *gin.Context) {
		raw, exists := c.Get(contextKeyAdminPerms)
		if !exists {
			writeProblem(c, http.StatusForbidden, "forbidden", "missing admin permissions")
			return
		}
		perms, ok := raw.([]string)
		if !ok {
			writeProblem(c, http.StatusForbidden, "forbidden", "invalid admin permissions")
			return
		}
		for _, p := range perms {
			if p == perm || p == "*" {
				c.Next()
				return
			}
		}
		writeProblem(c, http.StatusForbidden, "forbidden", "missing required permission: "+perm)
	}
}

func extractBearer(header string) string {
	h := strings.TrimSpace(header)
	if len(h) < 8 {
		return ""
	}
	if !strings.EqualFold(h[:7], "Bearer ") {
		return ""
	}
	return strings.TrimSpace(h[7:])
}

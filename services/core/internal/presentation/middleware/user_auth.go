package middleware

import (
	"net/http"

	"github.com/gin-gonic/gin"
)

// UserVerifiedClaims holds verified claims extracted from a user or guest device JWT.
type UserVerifiedClaims struct {
	DeviceID string
	UserID   string
	Role     string
	IsGuest  bool
}

// UserTokenVerifier verifies a bearer access token for /v1/* endpoints.
type UserTokenVerifier interface {
	VerifyUserToken(token string) (*UserVerifiedClaims, error)
}

// UserAuthMiddleware enforces a valid EdDSA bearer token on /v1/* routes and
// populates device_id, user_id, role, and is_guest on the Gin context (#856).
func UserAuthMiddleware(verifier UserTokenVerifier) gin.HandlerFunc {
	return func(c *gin.Context) {
		token := extractBearer(c.GetHeader("Authorization"))
		if token == "" || verifier == nil {
			writeProblem(c, http.StatusUnauthorized, "unauthorized", "bearer token required")
			return
		}
		claims, err := verifier.VerifyUserToken(token)
		if err != nil || claims == nil || claims.DeviceID == "" {
			writeProblem(c, http.StatusUnauthorized, "unauthorized", "invalid or expired bearer token")
			return
		}
		c.Set("device_id", claims.DeviceID)
		if claims.UserID != "" {
			c.Set("user_id", claims.UserID)
		}
		c.Set("role", claims.Role)
		c.Set("is_guest", claims.IsGuest)
		c.Next()
	}
}

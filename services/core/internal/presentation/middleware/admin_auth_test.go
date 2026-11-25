package middleware

import (
	"errors"
	"net/http"
	"net/http/httptest"
	"testing"

	"github.com/gin-gonic/gin"
	"github.com/stretchr/testify/require"
)

type stubAdminVerifier struct {
	claims *AdminVerifiedClaims
	err    error
}

func (s stubAdminVerifier) VerifyAdminToken(string) (*AdminVerifiedClaims, error) {
	return s.claims, s.err
}

func TestAdminAuthMiddlewareAndRequirePermission(t *testing.T) {
	gin.SetMode(gin.TestMode)

	buildRouter := func(v AdminTokenVerifier) *gin.Engine {
		r := gin.New()
		adm := r.Group("/admin/v1", AdminAuthMiddleware(v))
		adm.GET("/templates", func(c *gin.Context) { c.Status(http.StatusOK) })
		adm.POST("/auth/password", func(c *gin.Context) { c.Status(http.StatusNoContent) })
		adm.POST("/bundles:publish", RequireAdminPermission("catalog_publisher"), func(c *gin.Context) { c.Status(http.StatusCreated) })
		return r
	}

	// Missing token -> 401
	r := buildRouter(stubAdminVerifier{})
	w := httptest.NewRecorder()
	r.ServeHTTP(w, httptest.NewRequest(http.MethodGet, "/admin/v1/templates", nil))
	require.Equal(t, http.StatusUnauthorized, w.Code)

	// Invalid token -> 401
	r = buildRouter(stubAdminVerifier{err: errors.New("bad")})
	req := httptest.NewRequest(http.MethodGet, "/admin/v1/templates", nil)
	req.Header.Set("Authorization", "Bearer badtok")
	w = httptest.NewRecorder()
	r.ServeHTTP(w, req)
	require.Equal(t, http.StatusUnauthorized, w.Code)

	// Wrong audience / role -> 403
	r = buildRouter(stubAdminVerifier{claims: &AdminVerifiedClaims{UserID: "u1", Aud: "app", Role: "user"}})
	req = httptest.NewRequest(http.MethodGet, "/admin/v1/templates", nil)
	req.Header.Set("Authorization", "Bearer tok")
	w = httptest.NewRecorder()
	r.ServeHTTP(w, req)
	require.Equal(t, http.StatusForbidden, w.Code)

	// must_change_password=true blocks /templates (403) but allows /auth/password (204)
	r = buildRouter(stubAdminVerifier{claims: &AdminVerifiedClaims{UserID: "u1", Aud: "admin", Role: "admin", MustChangePassword: true}})
	req = httptest.NewRequest(http.MethodGet, "/admin/v1/templates", nil)
	req.AddCookie(&http.Cookie{Name: AdminAccessCookieName, Value: "tok"})
	w = httptest.NewRecorder()
	r.ServeHTTP(w, req)
	require.Equal(t, http.StatusForbidden, w.Code)

	req = httptest.NewRequest(http.MethodPost, "/admin/v1/auth/password", nil)
	req.Header.Set("Authorization", "Bearer tok")
	w = httptest.NewRecorder()
	r.ServeHTTP(w, req)
	require.Equal(t, http.StatusNoContent, w.Code)

	// Missing permission -> 403; matching permission -> 201
	r = buildRouter(stubAdminVerifier{claims: &AdminVerifiedClaims{UserID: "u1", Aud: "admin", Role: "admin", Permissions: []string{"viewer"}}})
	req = httptest.NewRequest(http.MethodPost, "/admin/v1/bundles:publish", nil)
	req.Header.Set("Authorization", "Bearer tok")
	w = httptest.NewRecorder()
	r.ServeHTTP(w, req)
	require.Equal(t, http.StatusForbidden, w.Code)

	r = buildRouter(stubAdminVerifier{claims: &AdminVerifiedClaims{UserID: "u1", Aud: "admin", Role: "admin", Permissions: []string{"catalog_publisher"}}})
	req = httptest.NewRequest(http.MethodPost, "/admin/v1/bundles:publish", nil)
	req.Header.Set("Authorization", "Bearer tok")
	w = httptest.NewRecorder()
	r.ServeHTTP(w, req)
	require.Equal(t, http.StatusCreated, w.Code)
}

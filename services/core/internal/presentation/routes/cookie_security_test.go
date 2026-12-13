package routes_test

import (
	"net/http"
	"net/http/httptest"
	"testing"

	"github.com/gin-gonic/gin"
	"github.com/stretchr/testify/require"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/routes"
)

func TestSetupRouterEnforcesSecureCookies(t *testing.T) {
	t.Run("X-Forwarded-Proto https enforces Secure on any cookie", func(t *testing.T) {
		r := routes.SetupRouter(routes.RouterConfig{Env: "staging"})
		r.GET("/test-cookie", func(c *gin.Context) {
			c.SetCookie("sf_future_cookie", "abc", 60, "/", "", false, true)
			c.Status(http.StatusOK)
		})

		req := httptest.NewRequest(http.MethodGet, "/test-cookie", nil)
		req.Header.Set("X-Forwarded-Proto", "https")
		w := httptest.NewRecorder()
		r.ServeHTTP(w, req)

		require.Equal(t, http.StatusOK, w.Code)
		cookies := w.Result().Cookies()
		require.Len(t, cookies, 1)
		require.True(t, cookies[0].Secure)
		require.True(t, cookies[0].HttpOnly)
	})

	t.Run("APP_ENV production enforces Secure even without X-Forwarded-Proto", func(t *testing.T) {
		r := routes.SetupRouter(routes.RouterConfig{Env: "production"})
		r.GET("/test-cookie", func(c *gin.Context) {
			c.SetCookie("sf_future_cookie", "abc", 60, "/", "", false, true)
			c.Status(http.StatusOK)
		})

		req := httptest.NewRequest(http.MethodGet, "/test-cookie", nil)
		w := httptest.NewRecorder()
		r.ServeHTTP(w, req)

		require.Equal(t, http.StatusOK, w.Code)
		cookies := w.Result().Cookies()
		require.Len(t, cookies, 1)
		require.True(t, cookies[0].Secure)
	})
}

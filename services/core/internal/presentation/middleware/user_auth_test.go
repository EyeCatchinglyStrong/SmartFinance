package middleware_test

import (
	"errors"
	"net/http"
	"net/http/httptest"
	"testing"

	"github.com/gin-gonic/gin"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/middleware"
)

type fakeUserVerifier struct {
	claims *middleware.UserVerifiedClaims
	err    error
}

func (f fakeUserVerifier) VerifyUserToken(string) (*middleware.UserVerifiedClaims, error) {
	return f.claims, f.err
}

func TestUserAuthMiddleware(t *testing.T) {
	gin.SetMode(gin.TestMode)

	t.Run("missing bearer returns 401", func(t *testing.T) {
		r := gin.New()
		r.GET("/v1/test", middleware.UserAuthMiddleware(fakeUserVerifier{}), func(c *gin.Context) {
			c.Status(http.StatusOK)
		})
		req := httptest.NewRequest(http.MethodGet, "/v1/test", nil)
		w := httptest.NewRecorder()
		r.ServeHTTP(w, req)
		if w.Code != http.StatusUnauthorized {
			t.Fatalf("expected 401, got %d", w.Code)
		}
	})

	t.Run("invalid token returns 401", func(t *testing.T) {
		r := gin.New()
		r.GET("/v1/test", middleware.UserAuthMiddleware(fakeUserVerifier{err: errors.New("bad")}), func(c *gin.Context) {
			c.Status(http.StatusOK)
		})
		req := httptest.NewRequest(http.MethodGet, "/v1/test", nil)
		req.Header.Set("Authorization", "Bearer bad-tok")
		w := httptest.NewRecorder()
		r.ServeHTTP(w, req)
		if w.Code != http.StatusUnauthorized {
			t.Fatalf("expected 401, got %d", w.Code)
		}
	})

	t.Run("valid guest token sets context keys", func(t *testing.T) {
		r := gin.New()
		v := fakeUserVerifier{claims: &middleware.UserVerifiedClaims{DeviceID: "dev-1", Role: "guest", IsGuest: true}}
		var gotDev, gotRole string
		var gotGuest bool
		r.GET("/v1/test", middleware.UserAuthMiddleware(v), func(c *gin.Context) {
			gotDev = c.GetString("device_id")
			gotRole = c.GetString("role")
			gotGuest = c.GetBool("is_guest")
			c.Status(http.StatusOK)
		})
		req := httptest.NewRequest(http.MethodGet, "/v1/test", nil)
		req.Header.Set("Authorization", "Bearer good-tok")
		w := httptest.NewRecorder()
		r.ServeHTTP(w, req)
		if w.Code != http.StatusOK || gotDev != "dev-1" || gotRole != "guest" || !gotGuest {
			t.Fatalf("unexpected: code=%d dev=%q role=%q guest=%v", w.Code, gotDev, gotRole, gotGuest)
		}
	})
}

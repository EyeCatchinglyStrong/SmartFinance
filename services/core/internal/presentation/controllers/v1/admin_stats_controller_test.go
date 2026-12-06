package v1_test

import (
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"testing"

	"github.com/gin-gonic/gin"

	v1 "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/controllers/v1"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/middleware"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/usecase/admin"
)

type stubAdminVerifier struct {
	claims *middleware.AdminVerifiedClaims
	err    error
}

func (s stubAdminVerifier) VerifyAdminToken(string) (*middleware.AdminVerifiedClaims, error) {
	return s.claims, s.err
}

func TestAdminStatsController_AuthAndAggregates(t *testing.T) {
	gin.SetMode(gin.TestMode)
	ctrl := v1.NewAdminStatsController(admin.NewStatsService(nil))

	// Non-admin role -> 403
	rUser := gin.New()
	rUser.GET("/admin/v1/stats", middleware.AdminAuthMiddleware(stubAdminVerifier{
		claims: &middleware.AdminVerifiedClaims{UserID: "u1", Aud: "api", Role: "user"},
	}), ctrl.GetStats)
	w := httptest.NewRecorder()
	req := httptest.NewRequest(http.MethodGet, "/admin/v1/stats", nil)
	req.Header.Set("Authorization", "Bearer user-tok")
	rUser.ServeHTTP(w, req)
	if w.Code != http.StatusForbidden {
		t.Fatalf("expected 403 for non-admin, got %d", w.Code)
	}

	// Admin role -> 200 AdminStats
	rAdmin := gin.New()
	rAdmin.GET("/admin/v1/stats", middleware.AdminAuthMiddleware(stubAdminVerifier{
		claims: &middleware.AdminVerifiedClaims{UserID: "a1", Aud: "admin", Role: "admin"},
	}), ctrl.GetStats)
	w = httptest.NewRecorder()
	req = httptest.NewRequest(http.MethodGet, "/admin/v1/stats", nil)
	req.Header.Set("Authorization", "Bearer admin-tok")
	rAdmin.ServeHTTP(w, req)
	if w.Code != http.StatusOK {
		t.Fatalf("expected 200 for admin, got %d body=%s", w.Code, w.Body.String())
	}
	var stats admin.AdminStats
	if err := json.Unmarshal(w.Body.Bytes(), &stats); err != nil || stats.GeneratedAt.IsZero() {
		t.Fatalf("invalid AdminStats JSON: %v %+v", err, stats)
	}
}

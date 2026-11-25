package v1_test

import (
	"context"
	"net/http"
	"net/http/httptest"
	"testing"

	"github.com/gin-gonic/gin"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/exceptions"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/uuidv7"
	v1 "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/controllers/v1"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/middleware"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/usecase/account"
)

type fakeAccountDeleter struct {
	deletedUsers   []uuidv7.UUID
	revokedDevices []uuidv7.UUID
	revokeErr      error
}

func (f *fakeAccountDeleter) ByUserID(_ context.Context, userID uuidv7.UUID) (*account.DeleteResult, error) {
	f.deletedUsers = append(f.deletedUsers, userID)
	return &account.DeleteResult{UserID: userID.String()}, nil
}

func (f *fakeAccountDeleter) RevokeDevice(_ context.Context, deviceID uuidv7.UUID, _ bool, _ *uuidv7.UUID) error {
	if f.revokeErr != nil {
		return f.revokeErr
	}
	f.revokedDevices = append(f.revokedDevices, deviceID)
	return nil
}

type fakeAccountLimiter struct {
	allow bool
}

func (l fakeAccountLimiter) Allow(context.Context, string) (bool, error) { return l.allow, nil }

func setupAccountTestRouter(ctrl *v1.AccountController, userID, deviceID string) *gin.Engine {
	gin.SetMode(gin.TestMode)
	r := gin.New()
	r.Use(middleware.Recovery())
	r.Use(func(c *gin.Context) {
		if userID != "" {
			c.Set("user_id", userID)
		}
		if deviceID != "" {
			c.Set("device_id", deviceID)
		}
		c.Next()
	})
	r.DELETE("/v1/me", ctrl.DeleteMe)
	r.DELETE("/v1/devices/me", ctrl.DeleteMyDevice)
	return r
}

func TestAccountController_Matrix(t *testing.T) {
	uid := uuidv7.New().String()
	did := uuidv7.New().String()

	t.Run("DELETE /v1/me 204 idempotent", func(t *testing.T) {
		del := &fakeAccountDeleter{}
		r := setupAccountTestRouter(v1.NewAccountController(del, fakeAccountLimiter{allow: true}), uid, did)
		for i := 0; i < 2; i++ {
			w := httptest.NewRecorder()
			r.ServeHTTP(w, httptest.NewRequest(http.MethodDelete, "/v1/me", nil))
			if w.Code != http.StatusNoContent {
				t.Fatalf("call %d: expected 204, got %d (%s)", i+1, w.Code, w.Body.String())
			}
		}
		if len(del.deletedUsers) != 2 {
			t.Fatalf("expected 2 ByUserID calls, got %d", len(del.deletedUsers))
		}
	})

	t.Run("DELETE /v1/me 401 when unauthenticated", func(t *testing.T) {
		r := setupAccountTestRouter(v1.NewAccountController(&fakeAccountDeleter{}, nil), "", did)
		w := httptest.NewRecorder()
		r.ServeHTTP(w, httptest.NewRequest(http.MethodDelete, "/v1/me", nil))
		if w.Code != http.StatusUnauthorized {
			t.Fatalf("expected 401, got %d", w.Code)
		}
	})

	t.Run("DELETE /v1/devices/me 403 when device not owned by caller", func(t *testing.T) {
		del := &fakeAccountDeleter{revokeErr: exceptions.NewForbiddenError("device mismatch")}
		r := setupAccountTestRouter(v1.NewAccountController(del, nil), uid, did)
		w := httptest.NewRecorder()
		r.ServeHTTP(w, httptest.NewRequest(http.MethodDelete, "/v1/devices/me?delete_linked_user=true", nil))
		if w.Code != http.StatusForbidden {
			t.Fatalf("expected 403, got %d", w.Code)
		}
	})

	t.Run("DELETE /v1/devices/me 429 when rate limited", func(t *testing.T) {
		r := setupAccountTestRouter(v1.NewAccountController(&fakeAccountDeleter{}, fakeAccountLimiter{allow: false}), uid, did)
		w := httptest.NewRecorder()
		r.ServeHTTP(w, httptest.NewRequest(http.MethodDelete, "/v1/devices/me", nil))
		if w.Code != http.StatusTooManyRequests {
			t.Fatalf("expected 429, got %d", w.Code)
		}
		if w.Header().Get("Retry-After") == "" {
			t.Fatal("expected Retry-After header on 429")
		}
	})

	t.Run("DELETE /v1/devices/me 204 guest revoke", func(t *testing.T) {
		del := &fakeAccountDeleter{}
		r := setupAccountTestRouter(v1.NewAccountController(del, fakeAccountLimiter{allow: true}), "", did)
		w := httptest.NewRecorder()
		r.ServeHTTP(w, httptest.NewRequest(http.MethodDelete, "/v1/devices/me", nil))
		if w.Code != http.StatusNoContent {
			t.Fatalf("expected 204, got %d", w.Code)
		}
		if len(del.revokedDevices) != 1 {
			t.Fatalf("expected 1 RevokeDevice call, got %d", len(del.revokedDevices))
		}
	})
}

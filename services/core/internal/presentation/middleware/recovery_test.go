package middleware_test

import (
	"encoding/json"
	"fmt"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"

	"github.com/gin-gonic/gin"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/exceptions"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/controllers"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/middleware"
)

func setupTestRouter() *gin.Engine {
	gin.SetMode(gin.TestMode)
	r := gin.New()
	r.Use(middleware.RequestID())
	r.Use(middleware.Localization())
	r.Use(middleware.Recovery())
	return r
}

func TestRecoveryMiddleware(t *testing.T) {
	r := setupTestRouter()

	r.GET("/panic-validation", func(c *gin.Context) {
		panic(exceptions.NewValidationError("invalid fields",
			exceptions.InvalidParam{Name: "total.amount_minor", Reason: "must be positive"},
		))
	})

	r.GET("/panic-not-found", func(c *gin.Context) {
		panic(exceptions.NewNotFoundError("user", "user 123 does not exist"))
	})

	r.GET("/panic-conflict", func(c *gin.Context) {
		panic(exceptions.NewConflictError("email already registered"))
	})

	r.GET("/panic-unauthorized", func(c *gin.Context) {
		panic(exceptions.NewUnauthorizedError("missing token"))
	})

	r.GET("/panic-forbidden", func(c *gin.Context) {
		panic(exceptions.NewForbiddenError("requires admin role"))
	})

	r.GET("/panic-raw", func(c *gin.Context) {
		panic("nil pointer dereference inside secretHandler()")
	})

	t.Run("ValidationError maps to 422 problem document", func(t *testing.T) {
		req := httptest.NewRequest(http.MethodGet, "/panic-validation", nil)
		req.Header.Set("X-Request-Id", "req-test-12345678")
		w := httptest.NewRecorder()
		r.ServeHTTP(w, req)

		if w.Code != http.StatusUnprocessableEntity {
			t.Fatalf("expected 422, got %d", w.Code)
		}
		if ct := w.Header().Get("Content-Type"); !strings.Contains(ct, "application/problem+json") {
			t.Errorf("expected Content-Type application/problem+json, got %q", ct)
		}

		var doc controllers.ProblemDocument
		if err := json.Unmarshal(w.Body.Bytes(), &doc); err != nil {
			t.Fatalf("failed to parse problem document: %v", err)
		}

		if doc.Type != "https://smartfinance.ir/problems/validation-failed" {
			t.Errorf("unexpected type: %s", doc.Type)
		}
		if doc.Status != 422 {
			t.Errorf("unexpected status: %d", doc.Status)
		}
		if doc.RequestID != "req-test-12345678" {
			t.Errorf("unexpected request_id: %s", doc.RequestID)
		}
		if len(doc.InvalidParams) != 1 || doc.InvalidParams[0].Name != "total.amount_minor" {
			t.Errorf("unexpected invalid_params: %+v", doc.InvalidParams)
		}
	})

	t.Run("NotFoundError maps to 404", func(t *testing.T) {
		req := httptest.NewRequest(http.MethodGet, "/panic-not-found", nil)
		w := httptest.NewRecorder()
		r.ServeHTTP(w, req)

		if w.Code != http.StatusNotFound {
			t.Fatalf("expected 404, got %d", w.Code)
		}
		var doc controllers.ProblemDocument
		_ = json.Unmarshal(w.Body.Bytes(), &doc)
		if doc.Type != "https://smartfinance.ir/problems/not-found" {
			t.Errorf("unexpected type: %s", doc.Type)
		}
	})

	t.Run("ConflictError maps to 409", func(t *testing.T) {
		req := httptest.NewRequest(http.MethodGet, "/panic-conflict", nil)
		w := httptest.NewRecorder()
		r.ServeHTTP(w, req)

		if w.Code != http.StatusConflict {
			t.Fatalf("expected 409, got %d", w.Code)
		}
		var doc controllers.ProblemDocument
		_ = json.Unmarshal(w.Body.Bytes(), &doc)
		if doc.Type != "https://smartfinance.ir/problems/conflict" {
			t.Errorf("unexpected type: %s", doc.Type)
		}
	})

	t.Run("UnauthorizedError maps to 401", func(t *testing.T) {
		req := httptest.NewRequest(http.MethodGet, "/panic-unauthorized", nil)
		w := httptest.NewRecorder()
		r.ServeHTTP(w, req)

		if w.Code != http.StatusUnauthorized {
			t.Fatalf("expected 401, got %d", w.Code)
		}
		var doc controllers.ProblemDocument
		_ = json.Unmarshal(w.Body.Bytes(), &doc)
		if doc.Type != "https://smartfinance.ir/problems/unauthorized" {
			t.Errorf("unexpected type: %s", doc.Type)
		}
	})

	t.Run("ForbiddenError maps to 403", func(t *testing.T) {
		req := httptest.NewRequest(http.MethodGet, "/panic-forbidden", nil)
		w := httptest.NewRecorder()
		r.ServeHTTP(w, req)

		if w.Code != http.StatusForbidden {
			t.Fatalf("expected 403, got %d", w.Code)
		}
		var doc controllers.ProblemDocument
		_ = json.Unmarshal(w.Body.Bytes(), &doc)
		if doc.Type != "https://smartfinance.ir/problems/forbidden" {
			t.Errorf("unexpected type: %s", doc.Type)
		}
	})

	t.Run("Raw panic maps to 500 without leaking stack text", func(t *testing.T) {
		req := httptest.NewRequest(http.MethodGet, "/panic-raw", nil)
		w := httptest.NewRecorder()
		r.ServeHTTP(w, req)

		if w.Code != http.StatusInternalServerError {
			t.Fatalf("expected 500, got %d", w.Code)
		}
		bodyStr := w.Body.String()
		if strings.Contains(bodyStr, "secretHandler") || strings.Contains(bodyStr, "pointer dereference") {
			t.Errorf("response leaked stack text: %s", bodyStr)
		}

		var doc controllers.ProblemDocument
		if err := json.Unmarshal(w.Body.Bytes(), &doc); err != nil {
			t.Fatalf("failed to parse problem document: %v", err)
		}
		if doc.Type != "https://smartfinance.ir/problems/internal-error" {
			t.Errorf("unexpected type: %s", doc.Type)
		}
	})
}

func TestRecoveryReportsOnlyUnhandledPanics(t *testing.T) {
	type call struct {
		rec          any
		reqID, route string
	}
	var calls []call
	middleware.SetPanicReporter(func(rec any, reqID, route string) {
		calls = append(calls, call{rec, reqID, route})
	})
	t.Cleanup(func() { middleware.SetPanicReporter(nil) })

	r := setupTestRouter()
	r.GET("/items/:id", func(c *gin.Context) { panic("boom") })
	r.GET("/typed", func(c *gin.Context) { panic(exceptions.NewNotFoundError("user", "missing")) })

	for _, path := range []string{"/items/42", "/typed"} {
		req := httptest.NewRequest(http.MethodGet, path, nil)
		req.Header.Set("X-Request-Id", "req-test-12345678")
		r.ServeHTTP(httptest.NewRecorder(), req)
	}

	if len(calls) != 1 {
		t.Fatalf("expected 1 report (the 500 only), got %d", len(calls))
	}
	if calls[0].route != "/items/:id" {
		t.Errorf("route should be the template, got %q", calls[0].route)
	}
	if calls[0].reqID == "" {
		t.Error("request id should be passed to the reporter")
	}
}

func TestRecoveryWithoutReporter(t *testing.T) {
	middleware.SetPanicReporter(nil)
	r := setupTestRouter()
	r.GET("/p", func(c *gin.Context) { panic("boom") })
	w := httptest.NewRecorder()
	r.ServeHTTP(w, httptest.NewRequest(http.MethodGet, "/p", nil))
	if w.Code != http.StatusInternalServerError {
		t.Fatalf("status = %d", w.Code)
	}
}

func TestRecoveryAndRenderError_WrappedDomainErrorsAndMaxBytes(t *testing.T) {
	r := setupTestRouter()
	r.GET("/wrapped-not-found", func(c *gin.Context) {
		panic(fmt.Errorf("repo: %w", exceptions.NewNotFoundError("tx", "1")))
	})
	r.GET("/max-bytes", func(c *gin.Context) {
		panic(&http.MaxBytesError{Limit: 1 << 20})
	})
	r.GET("/render-wrapped", func(c *gin.Context) {
		controllers.RenderError(c, fmt.Errorf("svc: %w", exceptions.NewForbiddenError("denied")))
	})

	t.Run("Recovery unwraps wrapped NotFoundError", func(t *testing.T) {
		w := httptest.NewRecorder()
		r.ServeHTTP(w, httptest.NewRequest(http.MethodGet, "/wrapped-not-found", nil))
		if w.Code != http.StatusNotFound {
			t.Fatalf("expected 404, got %d", w.Code)
		}
	})

	t.Run("Recovery maps MaxBytesError to 413", func(t *testing.T) {
		w := httptest.NewRecorder()
		r.ServeHTTP(w, httptest.NewRequest(http.MethodGet, "/max-bytes", nil))
		if w.Code != http.StatusRequestEntityTooLarge {
			t.Fatalf("expected 413, got %d", w.Code)
		}
	})

	t.Run("RenderError unwraps wrapped ForbiddenError", func(t *testing.T) {
		w := httptest.NewRecorder()
		r.ServeHTTP(w, httptest.NewRequest(http.MethodGet, "/render-wrapped", nil))
		if w.Code != http.StatusForbidden {
			t.Fatalf("expected 403, got %d", w.Code)
		}
	})
}

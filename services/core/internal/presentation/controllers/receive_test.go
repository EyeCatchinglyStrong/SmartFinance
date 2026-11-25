package controllers_test

import (
	"bytes"
	"net/http"
	"net/http/httptest"
	"testing"

	"github.com/gin-gonic/gin"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/exceptions"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/controllers"
)

type NestedAmount struct {
	AmountMinor int64  `json:"amount_minor" validate:"required,gt=0"`
	Currency    string `json:"currency" validate:"required,oneof=IRR USD"`
}

type TestRequestDTO struct {
	ID     string       `uri:"id" validate:"required"`
	Filter string       `form:"filter" validate:"omitempty,min=3"`
	Total  NestedAmount `json:"total" validate:"required"`
}

func TestReceiveBindingAndValidation(t *testing.T) {
	gin.SetMode(gin.TestMode)

	t.Run("Valid JSON + URI + Query binding", func(t *testing.T) {
		r := gin.New()
		var received TestRequestDTO

		r.POST("/items/:id", func(c *gin.Context) {
			received = controllers.Receive[TestRequestDTO](c)
			controllers.RespondOK(c, gin.H{"status": "ok"})
		})

		body := `{"total":{"amount_minor":1000,"currency":"IRR"}}`
		req := httptest.NewRequest(http.MethodPost, "/items/item-123?filter=active", bytes.NewBufferString(body))
		req.Header.Set("Content-Type", "application/json")
		w := httptest.NewRecorder()
		r.ServeHTTP(w, req)

		if w.Code != http.StatusOK {
			t.Fatalf("expected 200, got %d: %s", w.Code, w.Body.String())
		}
		if received.ID != "item-123" {
			t.Errorf("expected ID 'item-123', got %q", received.ID)
		}
		if received.Filter != "active" {
			t.Errorf("expected Filter 'active', got %q", received.Filter)
		}
		if received.Total.AmountMinor != 1000 || received.Total.Currency != "IRR" {
			t.Errorf("unexpected total: %+v", received.Total)
		}
	})

	t.Run("Unknown JSON field rejected", func(t *testing.T) {
		r := gin.New()
		var caughtErr *exceptions.ValidationError

		r.POST("/items/:id", func(c *gin.Context) {
			defer func() {
				if rec := recover(); rec != nil {
					if vErr, ok := rec.(*exceptions.ValidationError); ok {
						caughtErr = vErr
						c.AbortWithStatus(http.StatusUnprocessableEntity)
					}
				}
			}()
			_ = controllers.Receive[TestRequestDTO](c)
		})

		body := `{"total":{"amount_minor":1000,"currency":"IRR"},"unknown_extra_field":"danger"}`
		req := httptest.NewRequest(http.MethodPost, "/items/item-123", bytes.NewBufferString(body))
		req.Header.Set("Content-Type", "application/json")
		w := httptest.NewRecorder()
		r.ServeHTTP(w, req)

		if w.Code != http.StatusUnprocessableEntity {
			t.Fatalf("expected 422 for unknown field, got %d", w.Code)
		}
		if caughtErr == nil {
			t.Fatalf("expected caught ValidationError, got nil")
		}
		if len(caughtErr.InvalidParams) == 0 {
			t.Fatalf("expected invalid_params, got empty")
		}
		found := false
		for _, p := range caughtErr.InvalidParams {
			if p.Name == "unknown_extra_field" {
				found = true
				break
			}
		}
		if !found {
			t.Errorf("expected invalid param 'unknown_extra_field', got %+v", caughtErr.InvalidParams)
		}
	})

	t.Run("Validation tag errors mapped to JSON paths", func(t *testing.T) {
		r := gin.New()
		var caughtErr *exceptions.ValidationError

		r.POST("/items/:id", func(c *gin.Context) {
			defer func() {
				if rec := recover(); rec != nil {
					if vErr, ok := rec.(*exceptions.ValidationError); ok {
						caughtErr = vErr
						c.AbortWithStatus(http.StatusUnprocessableEntity)
					}
				}
			}()
			_ = controllers.Receive[TestRequestDTO](c)
		})

		// amount_minor is 0 (violates gt=0), currency is invalid
		body := `{"total":{"amount_minor":0,"currency":"INVALID"}}`
		req := httptest.NewRequest(http.MethodPost, "/items/item-123", bytes.NewBufferString(body))
		req.Header.Set("Content-Type", "application/json")
		w := httptest.NewRecorder()
		r.ServeHTTP(w, req)

		if w.Code != http.StatusUnprocessableEntity {
			t.Fatalf("expected 422, got %d", w.Code)
		}
		if caughtErr == nil {
			t.Fatalf("expected ValidationError, got nil")
		}

		paths := make(map[string]bool)
		for _, p := range caughtErr.InvalidParams {
			paths[p.Name] = true
		}

		if !paths["total.amountminor"] && !paths["total.amount_minor"] {
			t.Errorf("expected total.amount_minor in invalid params, got %+v", caughtErr.InvalidParams)
		}
	})

	t.Run("Rejects trailing garbage after JSON", func(t *testing.T) {
		r := gin.New()
		var caughtErr *exceptions.ValidationError

		r.POST("/items/:id", func(c *gin.Context) {
			defer func() {
				if rec := recover(); rec != nil {
					if vErr, ok := rec.(*exceptions.ValidationError); ok {
						caughtErr = vErr
						c.AbortWithStatus(http.StatusUnprocessableEntity)
					}
				}
			}()
			_ = controllers.Receive[TestRequestDTO](c)
		})

		body := `{"total":{"amount_minor":1000,"currency":"IRR"}} GARBAGE_TRAILING`
		req := httptest.NewRequest(http.MethodPost, "/items/item-123", bytes.NewBufferString(body))
		req.Header.Set("Content-Type", "application/json")
		w := httptest.NewRecorder()
		r.ServeHTTP(w, req)

		if w.Code != http.StatusUnprocessableEntity || caughtErr == nil {
			t.Fatalf("expected 422 ValidationError for trailing JSON garbage, got status=%d err=%v", w.Code, caughtErr)
		}
	})
}

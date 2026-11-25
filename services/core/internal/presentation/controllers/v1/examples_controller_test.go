package v1_test

import (
	"bytes"
	"context"
	"net/http"
	"net/http/httptest"
	"os"
	"path/filepath"
	"testing"

	"github.com/getkin/kin-openapi/openapi3"
	"github.com/getkin/kin-openapi/openapi3filter"
	"github.com/getkin/kin-openapi/routers/gorillamux"
	"github.com/gin-gonic/gin"

	v1 "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/controllers/v1"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/middleware"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/usecase/examples"
)

func findOpenAPIFile(t *testing.T) string {
	t.Helper()
	candidates := []string{
		"../../../../api/openapi.yaml",
		"../../../api/openapi.yaml",
		"../../api/openapi.yaml",
		"api/openapi.yaml",
	}
	for _, rel := range candidates {
		abs, err := filepath.Abs(rel)
		if err == nil {
			if _, err := os.Stat(abs); err == nil {
				return abs
			}
		}
	}
	dir, err := os.Getwd()
	if err == nil {
		for i := 0; i < 6; i++ {
			candidate := filepath.Join(dir, "services", "core", "api", "openapi.yaml")
			if _, err := os.Stat(candidate); err == nil {
				return candidate
			}
			candidate2 := filepath.Join(dir, "api", "openapi.yaml")
			if _, err := os.Stat(candidate2); err == nil {
				return candidate2
			}
			parent := filepath.Dir(dir)
			if parent == dir {
				break
			}
			dir = parent
		}
	}
	t.Fatalf("could not find api/openapi.yaml")
	return ""
}

func TestExamplesController_AllocateMoney_OpenAPI(t *testing.T) {
	gin.SetMode(gin.TestMode)

	// Load OpenAPI document
	openAPIPath := findOpenAPIFile(t)
	loader := openapi3.NewLoader()
	loader.IsExternalRefsAllowed = true
	doc, err := loader.LoadFromFile(openAPIPath)
	if err != nil {
		t.Fatalf("failed to load openapi.yaml: %v", err)
	}
	if err := doc.Validate(loader.Context); err != nil {
		t.Fatalf("openapi.yaml validation failed: %v", err)
	}

	openAPIRouter, err := gorillamux.NewRouter(doc)
	if err != nil {
		t.Fatalf("failed to create openapi router: %v", err)
	}

	// Setup Gin router with controller
	uc := examples.NewAllocateUseCase()
	ctrl := v1.NewExamplesController(uc)

	r := gin.New()
	r.Use(middleware.RequestID())
	r.Use(middleware.Localization())
	r.Use(middleware.Recovery())

	r.POST("/v1/_examples/money:allocate", ctrl.AllocateMoney)

	t.Run("Valid request conforms to OpenAPI response schema", func(t *testing.T) {
		body := `{"total":{"amount_minor":"1000","currency":"IRR"},"ratios":[1,1,1]}`
		req := httptest.NewRequest(http.MethodPost, "http://localhost:8080/v1/_examples/money:allocate", bytes.NewBufferString(body))
		req.Header.Set("Content-Type", "application/json")
		req.Header.Set("X-Request-Id", "0193a1b2-c3d4-7e5f-8a9b-0c1d2e3f4a5b")

		w := httptest.NewRecorder()
		r.ServeHTTP(w, req)

		if w.Code != http.StatusOK {
			t.Fatalf("expected 200, got %d: %s", w.Code, w.Body.String())
		}

		// Validate response using kin-openapi filter
		route, pathParams, err := openAPIRouter.FindRoute(req)
		if err != nil {
			t.Fatalf("route not found in openapi spec: %v", err)
		}

		responseValidationInput := &openapi3filter.ResponseValidationInput{
			RequestValidationInput: &openapi3filter.RequestValidationInput{
				Request:    req,
				PathParams: pathParams,
				Route:      route,
			},
			Status: w.Code,
			Header: w.Header(),
			Body:   ioNopCloser(w.Body.Bytes()),
		}

		ctx := context.Background()
		if err := openapi3filter.ValidateResponse(ctx, responseValidationInput); err != nil {
			t.Errorf("response does not conform to openapi schema: %v", err)
		}
	})

	t.Run("Invalid request conforms to OpenAPI 422 Problem schema", func(t *testing.T) {
		// Zero ratios -> 422
		body := `{"total":{"amount_minor":"1000","currency":"IRR"},"ratios":[0,0]}`
		req := httptest.NewRequest(http.MethodPost, "http://localhost:8080/v1/_examples/money:allocate", bytes.NewBufferString(body))
		req.Header.Set("Content-Type", "application/json")
		req.Header.Set("X-Request-Id", "0193a1b2-c3d4-7e5f-8a9b-0c1d2e3f4a5b")

		w := httptest.NewRecorder()
		r.ServeHTTP(w, req)

		if w.Code != http.StatusUnprocessableEntity {
			t.Fatalf("expected 422, got %d: %s", w.Code, w.Body.String())
		}

		route, pathParams, err := openAPIRouter.FindRoute(req)
		if err != nil {
			t.Fatalf("route not found in openapi spec: %v", err)
		}

		responseValidationInput := &openapi3filter.ResponseValidationInput{
			RequestValidationInput: &openapi3filter.RequestValidationInput{
				Request:    req,
				PathParams: pathParams,
				Route:      route,
			},
			Status: w.Code,
			Header: w.Header(),
			Body:   ioNopCloser(w.Body.Bytes()),
		}

		ctx := context.Background()
		if err := openapi3filter.ValidateResponse(ctx, responseValidationInput); err != nil {
			t.Errorf("422 response does not conform to openapi schema: %v", err)
		}
	})
}

func ioNopCloser(b []byte) *nopCloser {
	return &nopCloser{bytes.NewReader(b)}
}

type nopCloser struct {
	*bytes.Reader
}

func (nopCloser) Close() error { return nil }

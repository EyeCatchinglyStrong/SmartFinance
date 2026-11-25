package middleware_test

import (
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"testing"

	"github.com/gin-gonic/gin"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/exceptions"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/controllers"
)

func TestLocalizationMiddleware(t *testing.T) {
	r := setupTestRouter()

	r.GET("/test-lang", func(c *gin.Context) {
		panic(exceptions.NewValidationError("validation failed"))
	})

	tests := []struct {
		name          string
		acceptLang    string
		expectedTitle string
	}{
		{
			name:          "Accept-Language: fa-IR returns Persian title",
			acceptLang:    "fa-IR,fa;q=0.9",
			expectedTitle: "خطای اعتبارسنجی مقادیر ورودی",
		},
		{
			name:          "Accept-Language: en returns English title",
			acceptLang:    "en-US,en;q=0.9",
			expectedTitle: "Input Validation Failed",
		},
		{
			name:          "Missing Accept-Language defaults to Persian",
			acceptLang:    "",
			expectedTitle: "خطای اعتبارسنجی مقادیر ورودی",
		},
		{
			name:          "Unsupported Accept-Language (de) falls back to Persian",
			acceptLang:    "de-DE,de;q=0.9",
			expectedTitle: "خطای اعتبارسنجی مقادیر ورودی",
		},
		{
			name:          "Malformed Accept-Language falls back to Persian",
			acceptLang:    ";;;invalid-header",
			expectedTitle: "خطای اعتبارسنجی مقادیر ورودی",
		},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			req := httptest.NewRequest(http.MethodGet, "/test-lang", nil)
			if tt.acceptLang != "" {
				req.Header.Set("Accept-Language", tt.acceptLang)
			}
			w := httptest.NewRecorder()
			r.ServeHTTP(w, req)

			var doc controllers.ProblemDocument
			if err := json.Unmarshal(w.Body.Bytes(), &doc); err != nil {
				t.Fatalf("failed to parse problem document: %v", err)
			}

			if doc.Title != tt.expectedTitle {
				t.Errorf("expected title %q, got %q", tt.expectedTitle, doc.Title)
			}
		})
	}
}

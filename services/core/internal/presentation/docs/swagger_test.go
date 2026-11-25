package docs_test

import (
	"net/http"
	"net/http/httptest"
	"testing"

	"github.com/gin-gonic/gin"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/docs"
)

func TestRegisterDocs(t *testing.T) {
	gin.SetMode(gin.TestMode)
	r := gin.New()

	docs.RegisterDocs(r, "local")

	// /docs
	w := httptest.NewRecorder()
	req, _ := http.NewRequest(http.MethodGet, "/docs", nil)
	r.ServeHTTP(w, req)
	if w.Code != http.StatusOK {
		t.Errorf("expected 200 for /docs, got %d", w.Code)
	}

	// /docs/index.html
	w2 := httptest.NewRecorder()
	req2, _ := http.NewRequest(http.MethodGet, "/docs/index.html", nil)
	r.ServeHTTP(w2, req2)
	if w2.Code != http.StatusOK {
		t.Errorf("expected 200 for /docs/index.html, got %d", w2.Code)
	}

	// /docs/openapi.yaml
	w3 := httptest.NewRecorder()
	req3, _ := http.NewRequest(http.MethodGet, "/docs/openapi.yaml", nil)
	r.ServeHTTP(w3, req3)
	if w3.Code != http.StatusOK {
		t.Errorf("expected 200 for /docs/openapi.yaml, got %d", w3.Code)
	}

	// /docs/swagger-ui.css
	w4 := httptest.NewRecorder()
	req4, _ := http.NewRequest(http.MethodGet, "/docs/swagger-ui.css", nil)
	r.ServeHTTP(w4, req4)
	if w4.Code != http.StatusOK {
		t.Errorf("expected 200 for /docs/swagger-ui.css, got %d", w4.Code)
	}
}

func TestIsDocsAllowed(t *testing.T) {
	if !docs.IsDocsAllowed("local") {
		t.Error("expected local to allow docs")
	}
	if !docs.IsDocsAllowed("ci") {
		t.Error("expected ci to allow docs")
	}
	if !docs.IsDocsAllowed("staging") {
		t.Error("expected staging to allow docs")
	}
	if docs.IsDocsAllowed("production") {
		t.Error("expected production to disallow docs")
	}
	if docs.IsDocsAllowed("prod") {
		t.Error("expected prod to disallow docs")
	}
}

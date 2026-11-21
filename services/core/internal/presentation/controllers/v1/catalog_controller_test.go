package v1_test

import (
	"context"
	"fmt"
	"net/http"
	"net/http/httptest"
	"testing"
	"time"

	"github.com/getkin/kin-openapi/openapi3"
	"github.com/getkin/kin-openapi/openapi3filter"
	"github.com/getkin/kin-openapi/routers"
	"github.com/getkin/kin-openapi/routers/gorillamux"
	"github.com/gin-gonic/gin"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/entities"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/enums"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports/postgres"
	v1 "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/controllers/v1"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/middleware"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/usecase/catalog"
)

type stubTaxonomy struct{ empty bool }

func (s stubTaxonomy) GetLatestVersion(context.Context) (*entities.TaxonomyVersion, error) {
	if s.empty {
		return nil, fmt.Errorf("%w: none", postgres.ErrNotFound)
	}
	return &entities.TaxonomyVersion{Version: 1}, nil
}

func (stubTaxonomy) GetCategoriesByVersion(context.Context, int) ([]*entities.TaxonomyCategory, error) {
	parent := "food"
	return []*entities.TaxonomyCategory{
		{ID: "food", Icon: "shopping_basket", LabelFA: "روزمره", LabelEN: "Daily", ColorToken: "stamp-green", Kind: enums.CategoryKind("expense"), IsActive: 1},
		{ID: "food.groceries", ParentID: &parent, Icon: "cart", LabelFA: "خوراک", LabelEN: "Groceries", ColorToken: "stamp-green", Kind: enums.CategoryKind("expense"), SortOrder: 1, IsActive: 1},
	}, nil
}

type stubBundles struct{}

func (stubBundles) GetLatest(context.Context) (*entities.TemplateBundle, error) {
	return &entities.TemplateBundle{
		Version: 2, TaxonomyVersion: 1, KeyID: "catalog-2026-a",
		Bundle: []byte(`{"bundle_version":2}`), Signature: []byte("synthetic-signature"),
		PublishedAt: time.Date(2026, 11, 20, 8, 0, 0, 0, time.UTC),
	}, nil
}

func newCatalogRouter(t *testing.T, tax stubTaxonomy) (*gin.Engine, routers.Router) {
	t.Helper()
	gin.SetMode(gin.TestMode)

	loader := openapi3.NewLoader()
	loader.IsExternalRefsAllowed = true
	doc, err := loader.LoadFromFile(findOpenAPIFile(t))
	if err != nil {
		t.Fatalf("load openapi: %v", err)
	}
	spec, err := gorillamux.NewRouter(doc)
	if err != nil {
		t.Fatalf("openapi router: %v", err)
	}

	ctrl := v1.NewCatalogController(catalog.NewGetTaxonomyUseCase(tax), catalog.NewGetBundleUseCase(stubBundles{}))
	r := gin.New()
	r.Use(middleware.RequestID())
	r.Use(middleware.Localization())
	r.Use(middleware.Recovery())
	r.GET("/v1/catalog/taxonomy", ctrl.GetTaxonomy)
	r.GET("/v1/catalog/templates", ctrl.GetTemplates)
	return r, spec
}

func serve(r *gin.Engine, target string, headers map[string]string) (*http.Request, *httptest.ResponseRecorder) {
	req := httptest.NewRequest(http.MethodGet, "http://localhost:8080"+target, nil)
	req.Header.Set("X-Request-Id", "0193a1b2-c3d4-7e5f-8a9b-0c1d2e3f4a5b")
	for k, v := range headers {
		req.Header.Set(k, v)
	}
	w := httptest.NewRecorder()
	r.ServeHTTP(w, req)
	return req, w
}

// conforms checks the recorded response against the OpenAPI document.
func conforms(t *testing.T, spec routers.Router, req *http.Request, w *httptest.ResponseRecorder) {
	t.Helper()
	route, pathParams, err := spec.FindRoute(req)
	if err != nil {
		t.Fatalf("route not in openapi: %v", err)
	}
	err = openapi3filter.ValidateResponse(context.Background(), &openapi3filter.ResponseValidationInput{
		RequestValidationInput: &openapi3filter.RequestValidationInput{
			Request: req, PathParams: pathParams, Route: route,
		},
		Status: w.Code,
		Header: w.Header(),
		Body:   ioNopCloser(w.Body.Bytes()),
	})
	if err != nil {
		t.Errorf("response (status %d) does not conform to openapi: %v", w.Code, err)
	}
}

func TestCatalogController_Taxonomy200ThenConditional304(t *testing.T) {
	r, spec := newCatalogRouter(t, stubTaxonomy{})

	req, w := serve(r, "/v1/catalog/taxonomy", nil)
	if w.Code != http.StatusOK {
		t.Fatalf("status %d: %s", w.Code, w.Body.String())
	}
	etag := w.Header().Get("ETag")
	if etag == "" {
		t.Fatal("missing ETag")
	}
	conforms(t, spec, req, w)

	req2, w2 := serve(r, "/v1/catalog/taxonomy", map[string]string{"If-None-Match": etag})
	if w2.Code != http.StatusNotModified || w2.Body.Len() != 0 {
		t.Fatalf("status %d body %q, want empty 304", w2.Code, w2.Body.String())
	}
	if w2.Header().Get("ETag") != etag {
		t.Errorf("304 ETag = %q, want %q", w2.Header().Get("ETag"), etag)
	}
	conforms(t, spec, req2, w2)
}

func TestCatalogController_TaxonomyMissingIs404Problem(t *testing.T) {
	r, _ := newCatalogRouter(t, stubTaxonomy{empty: true})
	_, w := serve(r, "/v1/catalog/taxonomy", nil)
	if w.Code != http.StatusNotFound {
		t.Fatalf("status %d: %s", w.Code, w.Body.String())
	}
}

func TestCatalogController_TemplatesSince(t *testing.T) {
	r, spec := newCatalogRouter(t, stubTaxonomy{})

	req, w := serve(r, "/v1/catalog/templates?since=1", nil)
	if w.Code != http.StatusOK || w.Header().Get("ETag") == "" {
		t.Fatalf("since=1: status %d etag %q", w.Code, w.Header().Get("ETag"))
	}
	conforms(t, spec, req, w)

	req2, w2 := serve(r, "/v1/catalog/templates?since=2", nil)
	if w2.Code != http.StatusNotModified || w2.Body.Len() != 0 {
		t.Fatalf("since=2: status %d body %q", w2.Code, w2.Body.String())
	}
	conforms(t, spec, req2, w2)

	if _, w3 := serve(r, "/v1/catalog/templates", nil); w3.Code != http.StatusOK {
		t.Errorf("no since: status %d", w3.Code)
	}
	etag := w.Header().Get("ETag")
	if _, w4 := serve(r, "/v1/catalog/templates", map[string]string{"If-None-Match": etag}); w4.Code != http.StatusNotModified {
		t.Errorf("If-None-Match: status %d", w4.Code)
	}
}

func TestCatalogController_TemplatesRejectsBadSince(t *testing.T) {
	r, spec := newCatalogRouter(t, stubTaxonomy{})
	for _, target := range []string{"/v1/catalog/templates?since=-1", "/v1/catalog/templates?since=abc"} {
		req, w := serve(r, target, nil)
		if w.Code != http.StatusUnprocessableEntity {
			t.Errorf("%s: status %d, want 422 (%s)", target, w.Code, w.Body.String())
			continue
		}
		conforms(t, spec, req, w)
	}
}

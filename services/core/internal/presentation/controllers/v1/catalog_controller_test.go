package v1_test

import (
	"bytes"
	"context"
	"net/http"
	"net/http/httptest"
	"testing"
	"time"

	"github.com/getkin/kin-openapi/openapi3"
	"github.com/getkin/kin-openapi/openapi3filter"
	"github.com/getkin/kin-openapi/routers/gorillamux"
	"github.com/gin-gonic/gin"

	v1 "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/controllers/v1"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/middleware"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/usecase/catalog"
)

type fakeTaxonomyReader struct {
	inm string
	res *catalog.Payload
	err error
}

func (f *fakeTaxonomyReader) Run(_ context.Context, inm string) (*catalog.Payload, error) {
	f.inm = inm
	return f.res, f.err
}

type fakeBundleReader struct {
	since int
	inm   string
	res   *catalog.Payload
	err   error
}

func (f *fakeBundleReader) Run(_ context.Context, since int, inm string) (*catalog.Payload, error) {
	f.since, f.inm = since, inm
	return f.res, f.err
}

type fakeLimiter struct {
	allow bool
	retry time.Duration
	last  string
}

func (f *fakeLimiter) Allow(id string) (bool, time.Duration) {
	f.last = id
	return f.allow, f.retry
}

const taxBody = `{"taxonomy_version":1,"id_mapping":[],"categories":[{"id":"food","parent_id":null,"label_fa":"خوراک","label_en":"Food","description_fa":null,"icon":"restaurant","color_token":"stamp-green","kind":"expense","sort_order":0}]}`
const bundleBody = `{"bundle_version":2,"taxonomy_version":1,"key_id":"catalog-2026-a","signature":"c3ludGhldGljLWVkMjU1MTktc2lnbmF0dXJl","published_at":"2026-11-20T08:00:00Z","bundle":"eyJidW5kbGVfdmVyc2lvbiI6Mn0"}`

type catalogRig struct {
	tax *fakeTaxonomyReader
	bun *fakeBundleReader
	lim *fakeLimiter
}

func newCatalogRig() *catalogRig {
	return &catalogRig{
		tax: &fakeTaxonomyReader{res: &catalog.Payload{Body: []byte(taxBody), ETag: `"t1"`}},
		bun: &fakeBundleReader{res: &catalog.Payload{Body: []byte(bundleBody), ETag: `"b2"`}},
		lim: &fakeLimiter{allow: true},
	}
}

func (r *catalogRig) router(deviceID string) *gin.Engine {
	gin.SetMode(gin.TestMode)
	e := gin.New()
	e.Use(middleware.RequestID(), middleware.Localization(), middleware.Recovery())
	e.Use(func(c *gin.Context) {
		if deviceID != "" {
			c.Set("device_id", deviceID)
		}
		c.Next()
	})
	ctrl := v1.NewCatalogController(r.tax, r.bun, r.lim)
	e.GET("/v1/catalog/taxonomy", ctrl.Taxonomy)
	e.GET("/v1/catalog/templates", ctrl.Templates)
	return e
}

func doGet(e *gin.Engine, path, inm string) *httptest.ResponseRecorder {
	req := httptest.NewRequest(http.MethodGet, "http://localhost:8080"+path, nil)
	req.Header.Set("X-Request-Id", "0193a1b2-c3d4-7e5f-8a9b-0c1d2e3f4a5b")
	if inm != "" {
		req.Header.Set("If-None-Match", inm)
	}
	w := httptest.NewRecorder()
	e.ServeHTTP(w, req)
	return w
}

func TestCatalogController_TaxonomyOKThen304(t *testing.T) {
	r := newCatalogRig()
	w := doGet(r.router("dev-1"), "/v1/catalog/taxonomy", "")
	if w.Code != http.StatusOK || w.Header().Get("ETag") != `"t1"` || w.Body.String() != taxBody {
		t.Fatalf("status = %d, etag = %q, body = %s", w.Code, w.Header().Get("ETag"), w.Body.String())
	}
	r.tax.res = &catalog.Payload{ETag: `"t1"`, NotModified: true}
	w = doGet(r.router("dev-1"), "/v1/catalog/taxonomy", `"t1"`)
	if w.Code != http.StatusNotModified || w.Body.Len() != 0 || w.Header().Get("ETag") != `"t1"` || r.tax.inm != `"t1"` {
		t.Fatalf("status = %d, body = %q, etag = %q, inm = %q", w.Code, w.Body.String(), w.Header().Get("ETag"), r.tax.inm)
	}
}

func TestCatalogController_TemplatesPassesSince(t *testing.T) {
	r := newCatalogRig()
	w := doGet(r.router("dev-1"), "/v1/catalog/templates?since=1", "")
	if w.Code != http.StatusOK || r.bun.since != 1 || w.Header().Get("ETag") != `"b2"` {
		t.Fatalf("status = %d, since = %d, etag = %q", w.Code, r.bun.since, w.Header().Get("ETag"))
	}
	r.bun.res = &catalog.Payload{NotModified: true}
	if w := doGet(r.router("dev-1"), "/v1/catalog/templates?since=2", ""); w.Code != http.StatusNotModified {
		t.Errorf("status = %d, want 304", w.Code)
	}
	if doGet(r.router("dev-1"), "/v1/catalog/templates", ""); r.bun.since != 0 {
		t.Errorf("since without the parameter = %d, want 0", r.bun.since)
	}
}

func TestCatalogController_BadSinceIs422(t *testing.T) {
	r := newCatalogRig()
	for _, q := range []string{"?since=abc", "?since=-1"} {
		if w := doGet(r.router("dev-1"), "/v1/catalog/templates"+q, ""); w.Code != http.StatusUnprocessableEntity {
			t.Errorf("%s: status = %d, want 422", q, w.Code)
		}
	}
}

func TestCatalogController_NoDeviceIs401(t *testing.T) {
	r := newCatalogRig()
	for _, p := range []string{"/v1/catalog/taxonomy", "/v1/catalog/templates"} {
		if w := doGet(r.router(""), p, ""); w.Code != http.StatusUnauthorized {
			t.Errorf("%s: status = %d, want 401", p, w.Code)
		}
	}
}

func TestCatalogController_RateLimitedIs429WithRetryAfter(t *testing.T) {
	r := newCatalogRig()
	r.lim.allow, r.lim.retry = false, 90*time.Second
	w := doGet(r.router("dev-1"), "/v1/catalog/taxonomy", "")
	if w.Code != http.StatusTooManyRequests || w.Header().Get("Retry-After") != "90" || r.lim.last != "dev-1" {
		t.Fatalf("status = %d, retry-after = %q, limiter id = %q", w.Code, w.Header().Get("Retry-After"), r.lim.last)
	}
}

func TestCatalogController_NoCatalogIs404(t *testing.T) {
	r := newCatalogRig()
	r.tax.err = catalog.ErrNoCatalog
	if w := doGet(r.router("dev-1"), "/v1/catalog/taxonomy", ""); w.Code != http.StatusNotFound {
		t.Errorf("status = %d, want 404", w.Code)
	}
}

func TestCatalogController_UnexpectedErrorIs500(t *testing.T) {
	r := newCatalogRig()
	r.bun.err = context.DeadlineExceeded
	if w := doGet(r.router("dev-1"), "/v1/catalog/templates", ""); w.Code != http.StatusInternalServerError {
		t.Errorf("status = %d, want 500", w.Code)
	}
}

func TestCatalogController_ResponsesConformToOpenAPI(t *testing.T) {
	loader := openapi3.NewLoader()
	loader.IsExternalRefsAllowed = true
	doc, err := loader.LoadFromFile(findOpenAPIFile(t))
	if err != nil {
		t.Fatalf("load openapi: %v", err)
	}
	oa, err := gorillamux.NewRouter(doc)
	if err != nil {
		t.Fatalf("openapi router: %v", err)
	}
	for _, path := range []string{"/v1/catalog/taxonomy", "/v1/catalog/templates?since=1"} {
		t.Run(path, func(t *testing.T) {
			r := newCatalogRig()
			req := httptest.NewRequest(http.MethodGet, "http://localhost:8080"+path, nil)
			w := httptest.NewRecorder()
			r.router("dev-1").ServeHTTP(w, req)
			if w.Code != http.StatusOK {
				t.Fatalf("status = %d: %s", w.Code, w.Body.String())
			}
			route, pathParams, err := oa.FindRoute(req)
			if err != nil {
				t.Fatalf("route: %v", err)
			}
			in := &openapi3filter.ResponseValidationInput{
				RequestValidationInput: &openapi3filter.RequestValidationInput{Request: req, PathParams: pathParams, Route: route},
				Status:                 w.Code, Header: w.Header(), Body: ioNopCloser(bytes.Clone(w.Body.Bytes())),
			}
			if err := openapi3filter.ValidateResponse(context.Background(), in); err != nil {
				t.Errorf("response does not conform to openapi: %v", err)
			}
		})
	}
}

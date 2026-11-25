//go:build integration

// These tests run the catalog read endpoints against a real Postgres (feature
// 006 T008). They live in the shared integration package on purpose: the
// migration round-trip tests drop and recreate the schema, and Go runs
// separate packages in parallel, so a package of their own would race with them.
package integration

import (
	"context"
	"encoding/base64"
	"encoding/json"
	"errors"
	"net/http"
	"net/http/httptest"
	"os"
	"testing"
	"time"

	"github.com/gin-gonic/gin"
	"gorm.io/gorm"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/entities"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports/postgres"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/cache"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/persistence"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/ratelimit"
	v1 "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/controllers/v1"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/presentation/middleware"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/usecase/catalog"
)

// catalogTestTaxonomy is the taxonomy version the test bundles point at. The
// bundles cannot be deleted (core.template_bundles is append-only), so they must
// not reference the seeded version 1: the migration round-trip test deletes that
// row when it rolls the seed back and would fail on the foreign key. This is the
// same approach as the immutability test in core_constraints_test.go.
const catalogTestTaxonomy = 99998

type catalogRig struct {
	uow    ports.UnitOfWork
	db     *gorm.DB
	router *gin.Engine
}

func newCatalogRig(t *testing.T, limit int) *catalogRig {
	t.Helper()
	dsn := os.Getenv("CORE_DATABASE_URL")
	if dsn == "" {
		t.Skip("skipping catalog endpoint integration test: CORE_DATABASE_URL not set")
	}
	db, err := persistence.NewGORMDatabase(dsn)
	if err != nil {
		t.Fatalf("open database: %v", err)
	}
	uow := persistence.NewUnitOfWork(db)
	kv := cache.NewCatalogCache(cache.NewInMemoryKVStore(), time.Minute)
	ctrl := v1.NewCatalogController(
		catalog.NewGetTaxonomyUseCase(uow, kv),
		catalog.NewGetBundleUseCase(uow, kv),
		ratelimit.NewDeviceLimiter(limit, time.Hour),
	)

	gin.SetMode(gin.TestMode)
	r := gin.New()
	r.Use(middleware.RequestID(), middleware.Localization(), middleware.Recovery())
	r.Use(func(c *gin.Context) {
		if d := c.GetHeader("X-Test-Device"); d != "" {
			c.Set("device_id", d)
		}
		c.Next()
	})
	r.GET("/v1/catalog/taxonomy", ctrl.Taxonomy)
	r.GET("/v1/catalog/templates", ctrl.Templates)
	return &catalogRig{uow: uow, db: db, router: r}
}

func (r *catalogRig) get(path, device, inm string) *httptest.ResponseRecorder {
	req := httptest.NewRequest(http.MethodGet, path, nil)
	if device != "" {
		req.Header.Set("X-Test-Device", device)
	}
	if inm != "" {
		req.Header.Set("If-None-Match", inm)
	}
	w := httptest.NewRecorder()
	r.router.ServeHTTP(w, req)
	return w
}

// publish stores the next bundle version and returns it. Versions are
// immutable and never removed, so tests build on whatever is already there.
func (r *catalogRig) publish(t *testing.T) int {
	t.Helper()
	ctx := context.Background()
	latest := 0
	if cur, err := r.uow.Factory().TemplateBundles().GetLatest(ctx); err == nil {
		latest = cur.Version
	} else if !errors.Is(err, postgres.ErrNotFound) {
		t.Fatalf("read latest bundle: %v", err)
	}
	if err := r.db.Exec(`INSERT INTO core.taxonomy_versions (version, published_at, id_mapping)
		VALUES (?, now(), '[]'::jsonb) ON CONFLICT (version) DO NOTHING`, catalogTestTaxonomy).Error; err != nil {
		t.Fatalf("ensure taxonomy version: %v", err)
	}
	next := latest + 1
	body := []byte(`{"bundle_version":` + catalogItoa(next) + `}`)
	if err := r.uow.Factory().TemplateBundles().Create(ctx, &entities.TemplateBundle{
		Version: next, TaxonomyVersion: catalogTestTaxonomy, Bundle: body, Signature: []byte("synthetic-signature"),
		KeyID: "test-key", PublishedAt: time.Now().UTC(),
	}); err != nil {
		t.Fatalf("store bundle %d: %v", next, err)
	}
	return next
}

func catalogItoa(n int) string {
	b, _ := json.Marshal(n)
	return string(b)
}

func TestTaxonomyEndpointServesLatestVersionWithETag(t *testing.T) {
	r := newCatalogRig(t, 60)

	w := r.get("/v1/catalog/taxonomy", "dev-1", "")
	if w.Code != http.StatusOK {
		t.Fatalf("status = %d: %s", w.Code, w.Body.String())
	}
	etag := w.Header().Get("ETag")
	if etag == "" {
		t.Fatal("no ETag")
	}
	var body struct {
		TaxonomyVersion int `json:"taxonomy_version"`
		Categories      []struct {
			ID string `json:"id"`
		} `json:"categories"`
	}
	if err := json.Unmarshal(w.Body.Bytes(), &body); err != nil {
		t.Fatalf("decode: %v", err)
	}
	// Other tests in this package add taxonomy versions without categories, so
	// the latest version is not always the seeded one: check the shape only.
	if body.TaxonomyVersion < 1 || body.Categories == nil {
		t.Fatalf("taxonomy = %+v, want a version and a categories array", body)
	}

	w = r.get("/v1/catalog/taxonomy", "dev-1", etag)
	if w.Code != http.StatusNotModified || w.Body.Len() != 0 {
		t.Errorf("with If-None-Match: status = %d, body = %q, want 304 and no body", w.Code, w.Body.String())
	}
}

func TestEndpointsRequireADeviceToken(t *testing.T) {
	r := newCatalogRig(t, 60)
	for _, p := range []string{"/v1/catalog/taxonomy", "/v1/catalog/templates"} {
		if w := r.get(p, "", ""); w.Code != http.StatusUnauthorized {
			t.Errorf("%s without a token: status = %d, want 401", p, w.Code)
		}
	}
}

func TestTemplatesEndpointFollowsPublishedVersions(t *testing.T) {
	r := newCatalogRig(t, 60)
	base := r.publish(t)
	newer := r.publish(t)

	// A device on the older version gets the newest one.
	w := r.get("/v1/catalog/templates?since="+catalogItoa(base), "dev-1", "")
	if w.Code != http.StatusOK {
		t.Fatalf("since=%d: status = %d: %s", base, w.Code, w.Body.String())
	}
	var got struct {
		BundleVersion int    `json:"bundle_version"`
		Bundle        string `json:"bundle"`
	}
	if err := json.Unmarshal(w.Body.Bytes(), &got); err != nil {
		t.Fatalf("decode: %v", err)
	}
	decoded, err := base64.RawURLEncoding.DecodeString(got.Bundle)
	if got.BundleVersion != newer || err != nil || string(decoded) != `{"bundle_version":`+catalogItoa(newer)+`}` {
		t.Errorf("bundle_version = %d, bundle = %q (%v), want v%d", got.BundleVersion, decoded, err, newer)
	}
	etag := w.Header().Get("ETag")

	// A device that is current gets 304, with or without the tag.
	if w := r.get("/v1/catalog/templates?since="+catalogItoa(newer), "dev-1", ""); w.Code != http.StatusNotModified {
		t.Errorf("since=%d: status = %d, want 304", newer, w.Code)
	}
	if w := r.get("/v1/catalog/templates?since="+catalogItoa(base), "dev-1", etag); w.Code != http.StatusNotModified {
		t.Errorf("matching If-None-Match: status = %d, want 304", w.Code)
	}

	// Publishing another version is visible at once: the cache is keyed by version.
	third := r.publish(t)
	w = r.get("/v1/catalog/templates?since="+catalogItoa(newer), "dev-1", "")
	if w.Code != http.StatusOK {
		t.Fatalf("after publishing v%d: status = %d, want 200", third, w.Code)
	}
	_ = json.Unmarshal(w.Body.Bytes(), &got)
	if got.BundleVersion != third {
		t.Errorf("served v%d after publishing v%d: stale cache", got.BundleVersion, third)
	}
}

func TestEndpointsRateLimitPerDevice(t *testing.T) {
	r := newCatalogRig(t, 3)
	for i := 0; i < 3; i++ {
		if w := r.get("/v1/catalog/taxonomy", "dev-limited", ""); w.Code != http.StatusOK {
			t.Fatalf("request %d: status = %d", i+1, w.Code)
		}
	}
	w := r.get("/v1/catalog/taxonomy", "dev-limited", "")
	if w.Code != http.StatusTooManyRequests || w.Header().Get("Retry-After") == "" {
		t.Errorf("4th request: status = %d, retry-after = %q, want 429 with Retry-After", w.Code, w.Header().Get("Retry-After"))
	}
	if w := r.get("/v1/catalog/taxonomy", "dev-other", ""); w.Code != http.StatusOK {
		t.Errorf("another device: status = %d, want 200", w.Code)
	}
}

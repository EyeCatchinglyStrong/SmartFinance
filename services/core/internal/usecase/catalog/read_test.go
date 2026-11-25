package catalog

import (
	"context"
	"database/sql"
	"encoding/base64"
	"encoding/json"
	"errors"
	"testing"
	"time"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/entities"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/enums"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports/postgres"
)

// readFactory serves only the two repositories the read use cases need.
type readFactory struct {
	ports.RepositoryFactory
	tax     *fakeTaxonomy
	bundles *fakeBundles
}

func (f readFactory) Taxonomy() postgres.TaxonomyRepository              { return f.tax }
func (f readFactory) TemplateBundles() postgres.TemplateBundleRepository { return f.bundles }

type readUoW struct{ f readFactory }

func (u readUoW) Factory() ports.RepositoryFactory                             { return u.f }
func (u readUoW) WithTransaction(fn func(ports.RepositoryFactory) error) error { return fn(u.f) }
func (u readUoW) WithIsolation(sql.IsolationLevel) ports.UnitOfWork            { return u }

type fakeTaxonomy struct {
	postgres.TaxonomyRepository
	latest *entities.TaxonomyVersion
	cats   []*entities.TaxonomyCategory
	loads  int
}

func (f *fakeTaxonomy) GetLatestVersion(context.Context) (*entities.TaxonomyVersion, error) {
	if f.latest == nil {
		return nil, postgres.ErrNotFound
	}
	return f.latest, nil
}

func (f *fakeTaxonomy) GetCategoriesByVersion(context.Context, int) ([]*entities.TaxonomyCategory, error) {
	f.loads++
	return f.cats, nil
}

type fakeBundles struct {
	postgres.TemplateBundleRepository
	latest *entities.TemplateBundle
}

func (f *fakeBundles) GetLatest(context.Context) (*entities.TemplateBundle, error) {
	if f.latest == nil {
		return nil, postgres.ErrNotFound
	}
	return f.latest, nil
}

// memLoadCache is a Cache that remembers by (kind, version) and counts loads.
type memLoadCache struct {
	m     map[string][]byte
	loads int
}

func (c *memLoadCache) Load(ctx context.Context, kind string, version int, load func(context.Context) ([]byte, error)) ([]byte, string, error) {
	key := kind + string(rune('0'+version))
	if b, ok := c.m[key]; ok {
		return b, `"etag-` + string(b[:8]) + `"`, nil
	}
	b, err := load(ctx)
	if err != nil {
		return nil, "", err
	}
	c.loads++
	if c.m == nil {
		c.m = map[string][]byte{}
	}
	c.m[key] = b
	return b, `"etag-` + string(b[:8]) + `"`, nil
}

func parent(s string) *string { return &s }

func newTaxonomyRig() (*GetTaxonomyUseCase, *fakeTaxonomy, *memLoadCache) {
	tax := &fakeTaxonomy{
		latest: &entities.TaxonomyVersion{Version: 2, IDMapping: []byte(`[{"old_id":"food.old","new_id":"food.groceries"}]`)},
		cats: []*entities.TaxonomyCategory{
			{ID: "food", TaxonomyVersion: 2, LabelFA: "خوراک", LabelEN: "Food", Icon: "restaurant", ColorToken: "stamp-green", Kind: enums.CategoryKindExpense, SortOrder: 0, IsActive: 1},
			{ID: "food.groceries", ParentID: parent("food"), TaxonomyVersion: 2, LabelFA: "سوپرمارکت", LabelEN: "Groceries", Icon: "cart", ColorToken: "stamp-green", Kind: enums.CategoryKindExpense, SortOrder: 1, IsActive: 1},
			{ID: "food.retired", ParentID: parent("food"), TaxonomyVersion: 2, LabelFA: "قدیمی", LabelEN: "Retired", Icon: "x", ColorToken: "stamp-green", Kind: enums.CategoryKindExpense, IsActive: 0},
		},
	}
	cache := &memLoadCache{}
	return NewGetTaxonomyUseCase(readUoW{readFactory{tax: tax}}, cache), tax, cache
}

func TestGetTaxonomyBuildsOpenAPIShape(t *testing.T) {
	uc, _, _ := newTaxonomyRig()
	res, err := uc.Run(context.Background(), "")
	if err != nil {
		t.Fatalf("Run: %v", err)
	}
	var got struct {
		TaxonomyVersion int                 `json:"taxonomy_version"`
		IDMapping       []map[string]string `json:"id_mapping"`
		Categories      []map[string]any    `json:"categories"`
	}
	if err := json.Unmarshal(res.Body, &got); err != nil {
		t.Fatalf("decode %s: %v", res.Body, err)
	}
	if got.TaxonomyVersion != 2 || len(got.IDMapping) != 1 || got.IDMapping[0]["new_id"] != "food.groceries" {
		t.Errorf("version/mapping = %d %v", got.TaxonomyVersion, got.IDMapping)
	}
	if len(got.Categories) != 2 {
		t.Fatalf("categories = %d, want 2 (the inactive one is not served)", len(got.Categories))
	}
	c := got.Categories[1]
	if c["id"] != "food.groceries" || c["parent_id"] != "food" || c["label_fa"] != "سوپرمارکت" || c["kind"] != "expense" || c["sort_order"] != float64(1) {
		t.Errorf("category = %v", c)
	}
	if got.Categories[0]["parent_id"] != nil {
		t.Errorf("root parent_id = %v, want null", got.Categories[0]["parent_id"])
	}
	if res.ETag == "" || res.NotModified {
		t.Errorf("etag = %q, notModified = %v", res.ETag, res.NotModified)
	}
}

func TestGetTaxonomyNotModifiedOnMatchingETag(t *testing.T) {
	uc, _, _ := newTaxonomyRig()
	first, _ := uc.Run(context.Background(), "")
	again, err := uc.Run(context.Background(), first.ETag)
	if err != nil || !again.NotModified || again.ETag != first.ETag || len(again.Body) != 0 {
		t.Fatalf("res = %+v, err = %v", again, err)
	}
	if other, _ := uc.Run(context.Background(), `"other"`); other.NotModified {
		t.Error("a different tag must not match")
	}
}

func TestGetTaxonomyLoadsOncePerVersionThroughTheCache(t *testing.T) {
	uc, tax, cache := newTaxonomyRig()
	for i := 0; i < 3; i++ {
		if _, err := uc.Run(context.Background(), ""); err != nil {
			t.Fatalf("Run: %v", err)
		}
	}
	if tax.loads != 1 || cache.loads != 1 {
		t.Errorf("db loads = %d, cache loads = %d, want 1", tax.loads, cache.loads)
	}
}

func TestGetTaxonomyWithoutAPublishedVersionIsNotFound(t *testing.T) {
	uc, tax, _ := newTaxonomyRig()
	tax.latest = nil
	if _, err := uc.Run(context.Background(), ""); !errors.Is(err, ErrNoCatalog) {
		t.Fatalf("err = %v, want ErrNoCatalog", err)
	}
}

func newBundleRig(version int) (*GetBundleUseCase, *fakeBundles, *memLoadCache) {
	b := &fakeBundles{}
	if version > 0 {
		b.latest = &entities.TemplateBundle{
			Version: version, TaxonomyVersion: 1, KeyID: "catalog-2026-a",
			Bundle: []byte(`{"bundle_version":2}`), Signature: []byte("sig-bytes"),
			PublishedAt: time.Date(2026, 11, 20, 8, 0, 0, 0, time.UTC),
		}
	}
	cache := &memLoadCache{}
	return NewGetBundleUseCase(readUoW{readFactory{bundles: b}}, cache), b, cache
}

func TestGetBundleReturnsSignedBundleWhenNewer(t *testing.T) {
	uc, _, _ := newBundleRig(2)
	res, err := uc.Run(context.Background(), 1, "")
	if err != nil {
		t.Fatalf("Run: %v", err)
	}
	if res.NotModified {
		t.Fatal("since=1 with v2 published must return the bundle")
	}
	var got map[string]any
	if err := json.Unmarshal(res.Body, &got); err != nil {
		t.Fatalf("decode %s: %v", res.Body, err)
	}
	if got["bundle_version"] != float64(2) || got["taxonomy_version"] != float64(1) || got["key_id"] != "catalog-2026-a" || got["published_at"] != "2026-11-20T08:00:00Z" {
		t.Errorf("fields = %v", got)
	}
	wantBundle := base64.RawURLEncoding.EncodeToString([]byte(`{"bundle_version":2}`))
	wantSig := base64.RawURLEncoding.EncodeToString([]byte("sig-bytes"))
	if got["bundle"] != wantBundle || got["signature"] != wantSig {
		t.Errorf("bundle = %v, signature = %v; want unpadded base64url of the stored bytes", got["bundle"], got["signature"])
	}
}

func TestGetBundleNotModifiedWhenDeviceIsCurrent(t *testing.T) {
	uc, _, _ := newBundleRig(2)
	for _, since := range []int{2, 3} {
		res, err := uc.Run(context.Background(), since, "")
		if err != nil || !res.NotModified {
			t.Errorf("since=%d: res = %+v, err = %v, want NotModified", since, res, err)
		}
	}
}

func TestGetBundleNotModifiedWhenNothingPublished(t *testing.T) {
	uc, _, _ := newBundleRig(0)
	res, err := uc.Run(context.Background(), 0, "")
	if err != nil || !res.NotModified {
		t.Fatalf("res = %+v, err = %v: the device keeps its embedded baseline", res, err)
	}
}

func TestGetBundleETagAndCache(t *testing.T) {
	uc, _, cache := newBundleRig(2)
	first, _ := uc.Run(context.Background(), 0, "")
	again, err := uc.Run(context.Background(), 0, first.ETag)
	if err != nil || !again.NotModified || again.ETag != first.ETag {
		t.Fatalf("res = %+v, err = %v", again, err)
	}
	if cache.loads != 1 {
		t.Errorf("cache loads = %d, want 1", cache.loads)
	}
}

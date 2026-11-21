package catalog

import (
	"context"
	"encoding/base64"
	"errors"
	"fmt"
	"strings"
	"testing"
	"time"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/entities"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/enums"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/exceptions"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports/postgres"
)

type fakeTaxonomy struct {
	ver  *entities.TaxonomyVersion
	cats []*entities.TaxonomyCategory
	err  error
}

func (f fakeTaxonomy) GetLatestVersion(context.Context) (*entities.TaxonomyVersion, error) {
	if f.err != nil {
		return nil, f.err
	}
	if f.ver == nil {
		return nil, fmt.Errorf("%w: none", postgres.ErrNotFound)
	}
	return f.ver, nil
}

func (f fakeTaxonomy) GetCategoriesByVersion(context.Context, int) ([]*entities.TaxonomyCategory, error) {
	return f.cats, f.err
}

type fakeBundles struct {
	latest *entities.TemplateBundle
	err    error
}

func (f fakeBundles) GetLatest(context.Context) (*entities.TemplateBundle, error) {
	if f.err != nil {
		return nil, f.err
	}
	if f.latest == nil {
		return nil, fmt.Errorf("%w: none", postgres.ErrNotFound)
	}
	return f.latest, nil
}

func taxonomyFixture() fakeTaxonomy {
	parent := "food"
	return fakeTaxonomy{
		ver: &entities.TaxonomyVersion{Version: 1, IDMapping: []byte(`[{"old_id":"a","new_id":"b"}]`)},
		cats: []*entities.TaxonomyCategory{
			{ID: "food.groceries", ParentID: &parent, TaxonomyVersion: 1, LabelFA: "خوراک", LabelEN: "Groceries", Icon: "cart", ColorToken: "stamp-green", Kind: enums.CategoryKind("expense"), SortOrder: 1, IsActive: 1},
			{ID: "food", TaxonomyVersion: 1, LabelFA: "روزمره", LabelEN: "Daily", Icon: "basket", ColorToken: "stamp-green", Kind: enums.CategoryKind("expense"), SortOrder: 0, IsActive: 1},
			{ID: "old", TaxonomyVersion: 1, LabelFA: "قدیمی", LabelEN: "Old", Icon: "x", ColorToken: "t", Kind: enums.CategoryKind("neutral"), IsActive: 0},
		},
	}
}

func TestGetTaxonomy_ReturnsActiveCategoriesSortedWithETag(t *testing.T) {
	res, err := NewGetTaxonomyUseCase(taxonomyFixture()).Execute(context.Background(), "")
	if err != nil {
		t.Fatalf("Execute: %v", err)
	}
	if res.NotModified || res.Body == nil {
		t.Fatalf("result %+v", res)
	}
	if res.Body.TaxonomyVersion != 1 || len(res.Body.IDMapping) != 1 || res.Body.IDMapping[0].NewID != "b" {
		t.Errorf("body %+v", res.Body)
	}
	if len(res.Body.Categories) != 2 {
		t.Fatalf("inactive category leaked: %+v", res.Body.Categories)
	}
	if res.Body.Categories[0].ID != "food" || res.Body.Categories[1].ParentID == nil || *res.Body.Categories[1].ParentID != "food" {
		t.Errorf("categories not sorted or parent lost: %+v", res.Body.Categories)
	}
	if !strings.HasPrefix(res.ETag, `"v1-`) || !strings.HasSuffix(res.ETag, `"`) || len(res.ETag) != len(`"v1-`)+16+1 {
		t.Errorf("etag = %s", res.ETag)
	}
}

func TestGetTaxonomy_EmptyIDMappingIsAnEmptyArray(t *testing.T) {
	f := taxonomyFixture()
	f.ver.IDMapping = nil
	res, err := NewGetTaxonomyUseCase(f).Execute(context.Background(), "")
	if err != nil || res.Body.IDMapping == nil || len(res.Body.IDMapping) != 0 {
		t.Fatalf("id_mapping must be [] not null: %+v, %v", res.Body, err)
	}
}

func TestGetTaxonomy_ETagIsStableAndChangesWithContent(t *testing.T) {
	uc := NewGetTaxonomyUseCase(taxonomyFixture())
	a, _ := uc.Execute(context.Background(), "")
	b, _ := uc.Execute(context.Background(), "")
	if a.ETag != b.ETag {
		t.Errorf("etag unstable: %s vs %s", a.ETag, b.ETag)
	}
	f := taxonomyFixture()
	f.cats[0].LabelEN = "Changed"
	c, _ := NewGetTaxonomyUseCase(f).Execute(context.Background(), "")
	if c.ETag == a.ETag {
		t.Error("etag did not change with content")
	}
}

func TestGetTaxonomy_IfNoneMatch(t *testing.T) {
	uc := NewGetTaxonomyUseCase(taxonomyFixture())
	first, _ := uc.Execute(context.Background(), "")
	for name, header := range map[string]string{
		"exact":    first.ETag,
		"weak":     "W/" + first.ETag,
		"list":     `"other", ` + first.ETag,
		"wildcard": "*",
	} {
		t.Run(name, func(t *testing.T) {
			res, err := uc.Execute(context.Background(), header)
			if err != nil || !res.NotModified || res.Body != nil || res.ETag != first.ETag {
				t.Errorf("got %+v, %v", res, err)
			}
		})
	}
	res, _ := uc.Execute(context.Background(), `"v0-stale"`)
	if res.NotModified {
		t.Error("stale etag must not give 304")
	}
}

func TestGetTaxonomy_NoneActiveIsNotFound(t *testing.T) {
	_, err := NewGetTaxonomyUseCase(fakeTaxonomy{}).Execute(context.Background(), "")
	var nf *exceptions.NotFoundError
	if !errors.As(err, &nf) {
		t.Fatalf("err = %v, want NotFoundError", err)
	}
}

func TestGetTaxonomy_StoreFailurePropagates(t *testing.T) {
	boom := errors.New("db down")
	if _, err := NewGetTaxonomyUseCase(fakeTaxonomy{err: boom}).Execute(context.Background(), ""); !errors.Is(err, boom) {
		t.Fatalf("err = %v", err)
	}
}

func bundleFixture(version int) fakeBundles {
	return fakeBundles{latest: &entities.TemplateBundle{
		Version:         version,
		TaxonomyVersion: 1,
		Bundle:          []byte(`{"bundle_version":2}`),
		Signature:       []byte("synthetic-ed25519-signature"),
		KeyID:           "catalog-2026-a",
		PublishedAt:     time.Date(2026, 11, 20, 8, 0, 0, 0, time.UTC),
	}}
}

func since(n int) *int { return &n }

func TestGetBundle_ReturnsSignedBundle(t *testing.T) {
	res, err := NewGetBundleUseCase(bundleFixture(2)).Execute(context.Background(), since(1), "")
	if err != nil || res.NotModified {
		t.Fatalf("got %+v, %v", res, err)
	}
	b := res.Body
	if b.BundleVersion != 2 || b.TaxonomyVersion != 1 || b.KeyID != "catalog-2026-a" || b.PublishedAt != "2026-11-20T08:00:00Z" {
		t.Errorf("body %+v", b)
	}
	raw, err := base64.RawURLEncoding.DecodeString(b.Bundle)
	if err != nil || string(raw) != `{"bundle_version":2}` {
		t.Errorf("bundle %q: %v", b.Bundle, err)
	}
	sig, err := base64.RawURLEncoding.DecodeString(b.Signature)
	if err != nil || string(sig) != "synthetic-ed25519-signature" {
		t.Errorf("signature %q: %v", b.Signature, err)
	}
	if !strings.HasPrefix(res.ETag, `"v2-`) {
		t.Errorf("etag = %s", res.ETag)
	}
}

func TestGetBundle_SinceSemantics(t *testing.T) {
	uc := NewGetBundleUseCase(bundleFixture(2))
	cases := []struct {
		name      string
		since     *int
		wantFresh bool
	}{
		{"no since", nil, true},
		{"since 0", since(0), true},
		{"since older", since(1), true},
		{"since equal", since(2), false},
		{"since newer", since(5), false},
	}
	for _, c := range cases {
		t.Run(c.name, func(t *testing.T) {
			res, err := uc.Execute(context.Background(), c.since, "")
			if err != nil {
				t.Fatal(err)
			}
			if res.NotModified == c.wantFresh {
				t.Errorf("NotModified = %v", res.NotModified)
			}
		})
	}
}

func TestGetBundle_IfNoneMatchAndEmptyStore(t *testing.T) {
	uc := NewGetBundleUseCase(bundleFixture(2))
	first, _ := uc.Execute(context.Background(), nil, "")
	res, err := uc.Execute(context.Background(), nil, first.ETag)
	if err != nil || !res.NotModified {
		t.Errorf("matching etag: %+v, %v", res, err)
	}

	empty, err := NewGetBundleUseCase(fakeBundles{}).Execute(context.Background(), since(0), "")
	if err != nil || !empty.NotModified {
		t.Errorf("no bundle published must be 304 (nothing newer): %+v, %v", empty, err)
	}
}

func TestGetBundle_RejectsNegativeSince(t *testing.T) {
	_, err := NewGetBundleUseCase(bundleFixture(2)).Execute(context.Background(), since(-1), "")
	var ve *exceptions.ValidationError
	if !errors.As(err, &ve) {
		t.Fatalf("err = %v, want ValidationError", err)
	}
}

func TestGetBundle_StoreFailurePropagates(t *testing.T) {
	boom := errors.New("db down")
	if _, err := NewGetBundleUseCase(fakeBundles{err: boom}).Execute(context.Background(), nil, ""); !errors.Is(err, boom) {
		t.Fatalf("err = %v", err)
	}
}

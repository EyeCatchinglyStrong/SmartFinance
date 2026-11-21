package catalog

import (
	"context"
	"crypto/sha256"
	"encoding/base64"
	"encoding/hex"
	"encoding/json"
	"errors"
	"fmt"
	"sort"
	"strings"
	"time"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/entities"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/exceptions"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports/postgres"
)

// TaxonomyStore is the read side of the taxonomy tables. The Postgres
// repository satisfies it.
type TaxonomyStore interface {
	GetLatestVersion(ctx context.Context) (*entities.TaxonomyVersion, error)
	GetCategoriesByVersion(ctx context.Context, version int) ([]*entities.TaxonomyCategory, error)
}

// BundleStore is the read side of the signed bundle table.
type BundleStore interface {
	GetLatest(ctx context.Context) (*entities.TemplateBundle, error)
}

// TaxonomyIDMapping maps a retired category id to its replacement.
type TaxonomyIDMapping struct {
	OldID string `json:"old_id"`
	NewID string `json:"new_id"`
}

// TaxonomyCategoryDTO matches the TaxonomyCategory schema in openapi.yaml.
type TaxonomyCategoryDTO struct {
	ID            string  `json:"id"`
	ParentID      *string `json:"parent_id"`
	LabelFA       string  `json:"label_fa"`
	LabelEN       string  `json:"label_en"`
	DescriptionFA *string `json:"description_fa"`
	Icon          string  `json:"icon"`
	ColorToken    string  `json:"color_token"`
	Kind          string  `json:"kind"`
	SortOrder     int     `json:"sort_order"`
}

// TaxonomyDTO matches the Taxonomy schema in openapi.yaml.
type TaxonomyDTO struct {
	TaxonomyVersion int                   `json:"taxonomy_version"`
	IDMapping       []TaxonomyIDMapping   `json:"id_mapping"`
	Categories      []TaxonomyCategoryDTO `json:"categories"`
}

// TaxonomyResult is either a 304 (NotModified) or a body with its ETag.
type TaxonomyResult struct {
	NotModified bool
	ETag        string
	Body        *TaxonomyDTO
}

// GetTaxonomyUseCase serves GET /v1/catalog/taxonomy.
type GetTaxonomyUseCase struct{ store TaxonomyStore }

// NewGetTaxonomyUseCase builds the use case.
func NewGetTaxonomyUseCase(store TaxonomyStore) *GetTaxonomyUseCase {
	return &GetTaxonomyUseCase{store: store}
}

// Execute returns the active taxonomy. The ETag is "v{version}-{sha256[:16]}"
// of the response body (research R7), so any content change changes it.
func (u *GetTaxonomyUseCase) Execute(ctx context.Context, ifNoneMatch string) (*TaxonomyResult, error) {
	ver, err := u.store.GetLatestVersion(ctx)
	if err != nil {
		if errors.Is(err, postgres.ErrNotFound) {
			return nil, exceptions.NewNotFoundError("taxonomy", "no taxonomy has been published")
		}
		return nil, fmt.Errorf("read taxonomy version: %w", err)
	}
	cats, err := u.store.GetCategoriesByVersion(ctx, ver.Version)
	if err != nil {
		return nil, fmt.Errorf("read taxonomy categories: %w", err)
	}

	mapping := []TaxonomyIDMapping{}
	if len(ver.IDMapping) > 0 {
		if err := json.Unmarshal(ver.IDMapping, &mapping); err != nil {
			return nil, fmt.Errorf("decode id_mapping: %w", err)
		}
		if mapping == nil {
			mapping = []TaxonomyIDMapping{}
		}
	}

	body := &TaxonomyDTO{TaxonomyVersion: ver.Version, IDMapping: mapping, Categories: make([]TaxonomyCategoryDTO, 0, len(cats))}
	for _, c := range cats {
		if c.IsActive == 0 {
			continue
		}
		body.Categories = append(body.Categories, TaxonomyCategoryDTO{
			ID: c.ID, ParentID: c.ParentID, LabelFA: c.LabelFA, LabelEN: c.LabelEN,
			DescriptionFA: c.DescriptionFA, Icon: c.Icon, ColorToken: c.ColorToken,
			Kind: string(c.Kind), SortOrder: c.SortOrder,
		})
	}
	// Sorting by id keeps the body, and therefore the ETag, independent of
	// database row order. A parent id sorts before its children.
	sort.Slice(body.Categories, func(i, j int) bool { return body.Categories[i].ID < body.Categories[j].ID })

	raw, err := json.Marshal(body)
	if err != nil {
		return nil, fmt.Errorf("encode taxonomy: %w", err)
	}
	etag := makeETag(ver.Version, raw)
	if etagMatches(ifNoneMatch, etag) {
		return &TaxonomyResult{NotModified: true, ETag: etag}, nil
	}
	return &TaxonomyResult{ETag: etag, Body: body}, nil
}

// SignedBundleDTO matches the SignedTemplateBundle schema in openapi.yaml.
// Bundle and Signature are base64url without padding; devices verify the
// signature over the decoded Bundle bytes.
type SignedBundleDTO struct {
	BundleVersion   int    `json:"bundle_version"`
	TaxonomyVersion int    `json:"taxonomy_version"`
	KeyID           string `json:"key_id"`
	Signature       string `json:"signature"`
	PublishedAt     string `json:"published_at"`
	Bundle          string `json:"bundle"`
}

// BundleResult is either a 304 (NotModified) or a body with its ETag.
type BundleResult struct {
	NotModified bool
	ETag        string
	Body        *SignedBundleDTO
}

// GetBundleUseCase serves GET /v1/catalog/templates.
type GetBundleUseCase struct{ store BundleStore }

// NewGetBundleUseCase builds the use case.
func NewGetBundleUseCase(store BundleStore) *GetBundleUseCase {
	return &GetBundleUseCase{store: store}
}

// Execute returns the latest signed bundle unless the device already has it.
// It answers NotModified when since is at or above the latest version, when
// If-None-Match matches, or when nothing has been published yet.
func (u *GetBundleUseCase) Execute(ctx context.Context, since *int, ifNoneMatch string) (*BundleResult, error) {
	if since != nil && *since < 0 {
		return nil, exceptions.NewValidationError("invalid query parameters", exceptions.InvalidParam{
			Name: "since", Reason: "must be zero or greater",
		})
	}
	b, err := u.store.GetLatest(ctx)
	if err != nil {
		if errors.Is(err, postgres.ErrNotFound) {
			return &BundleResult{NotModified: true}, nil
		}
		return nil, fmt.Errorf("read latest bundle: %w", err)
	}

	h := sha256.New()
	h.Write(b.Bundle)
	h.Write(b.Signature)
	h.Write([]byte(b.KeyID))
	etag := fmt.Sprintf(`"v%d-%s"`, b.Version, hex.EncodeToString(h.Sum(nil))[:16])

	if since != nil && *since >= b.Version {
		return &BundleResult{NotModified: true, ETag: etag}, nil
	}
	if etagMatches(ifNoneMatch, etag) {
		return &BundleResult{NotModified: true, ETag: etag}, nil
	}
	enc := base64.RawURLEncoding
	return &BundleResult{ETag: etag, Body: &SignedBundleDTO{
		BundleVersion:   b.Version,
		TaxonomyVersion: b.TaxonomyVersion,
		KeyID:           b.KeyID,
		Signature:       enc.EncodeToString(b.Signature),
		PublishedAt:     b.PublishedAt.UTC().Format(time.RFC3339),
		Bundle:          enc.EncodeToString(b.Bundle),
	}}, nil
}

func makeETag(version int, body []byte) string {
	sum := sha256.Sum256(body)
	return fmt.Sprintf(`"v%d-%s"`, version, hex.EncodeToString(sum[:])[:16])
}

// etagMatches implements the weak comparison of If-None-Match: a list of
// entity tags, optional W/ prefixes, or "*".
func etagMatches(header, etag string) bool {
	for _, part := range strings.Split(header, ",") {
		p := strings.TrimSpace(part)
		if p == "*" {
			return true
		}
		if strings.TrimPrefix(p, "W/") == etag {
			return true
		}
	}
	return false
}

package catalog

import (
	"context"
	"encoding/json"
	"errors"
	"fmt"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports/postgres"
)

const taxonomyCacheKind = "taxonomy"

type taxonomyCategoryDTO struct {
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

type taxonomyDTO struct {
	TaxonomyVersion int                   `json:"taxonomy_version"`
	IDMapping       json.RawMessage       `json:"id_mapping"`
	Categories      []taxonomyCategoryDTO `json:"categories"`
}

// GetTaxonomyUseCase serves GET /v1/catalog/taxonomy (feature 006 FR-033).
type GetTaxonomyUseCase struct {
	uow   ports.UnitOfWork
	cache Cache
}

// NewGetTaxonomyUseCase builds the use case.
func NewGetTaxonomyUseCase(uow ports.UnitOfWork, cache Cache) *GetTaxonomyUseCase {
	return &GetTaxonomyUseCase{uow: uow, cache: cache}
}

// Run returns the latest taxonomy, or NotModified when ifNoneMatch is its
// ETag. Only active categories are served. The latest version is read on
// every call (one indexed row); the categories come from the cache.
func (u *GetTaxonomyUseCase) Run(ctx context.Context, ifNoneMatch string) (*Payload, error) {
	repo := u.uow.Factory().Taxonomy()
	latest, err := repo.GetLatestVersion(ctx)
	if errors.Is(err, postgres.ErrNotFound) {
		return nil, ErrNoCatalog
	}
	if err != nil {
		return nil, fmt.Errorf("read latest taxonomy version: %w", err)
	}

	body, etag, err := u.cache.Load(ctx, taxonomyCacheKind, latest.Version, func(ctx context.Context) ([]byte, error) {
		cats, err := repo.GetCategoriesByVersion(ctx, latest.Version)
		if err != nil {
			return nil, fmt.Errorf("read taxonomy categories: %w", err)
		}
		mapping := json.RawMessage(latest.IDMapping)
		if len(mapping) == 0 {
			mapping = json.RawMessage("[]")
		}
		dto := taxonomyDTO{TaxonomyVersion: latest.Version, IDMapping: mapping, Categories: make([]taxonomyCategoryDTO, 0, len(cats))}
		for _, c := range cats {
			if c.IsActive == 0 {
				continue
			}
			dto.Categories = append(dto.Categories, taxonomyCategoryDTO{
				ID: c.ID, ParentID: c.ParentID, LabelFA: c.LabelFA, LabelEN: c.LabelEN, DescriptionFA: c.DescriptionFA,
				Icon: c.Icon, ColorToken: c.ColorToken, Kind: string(c.Kind), SortOrder: c.SortOrder,
			})
		}
		return json.Marshal(dto)
	})
	if err != nil {
		return nil, err
	}
	if etagMatches(ifNoneMatch, etag) {
		return &Payload{ETag: etag, NotModified: true}, nil
	}
	return &Payload{Body: body, ETag: etag}, nil
}

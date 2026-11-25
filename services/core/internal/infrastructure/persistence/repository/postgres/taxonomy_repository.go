package postgres

import (
	"context"

	"gorm.io/gorm"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/entities"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/enums"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports/postgres"
)

type taxonomyRepository struct {
	db *gorm.DB
}

func NewTaxonomyRepository(db *gorm.DB) postgres.TaxonomyRepository {
	return &taxonomyRepository{db: db}
}

func (r *taxonomyRepository) GetLatestVersion(ctx context.Context) (*entities.TaxonomyVersion, error) {
	var m TaxonomyVersionModel
	if err := r.db.WithContext(ctx).Order("version DESC").First(&m).Error; err != nil {
		return nil, notFound(err)
	}
	return &entities.TaxonomyVersion{
		Version:     m.Version,
		PublishedAt: m.PublishedAt,
		IDMapping:   m.IDMapping,
	}, nil
}

func (r *taxonomyRepository) GetCategoriesByVersion(ctx context.Context, version int) ([]*entities.TaxonomyCategory, error) {
	var models []TaxonomyCategoryModel
	if err := r.db.WithContext(ctx).Where("taxonomy_version = ?", version).Order("sort_order ASC").Find(&models).Error; err != nil {
		return nil, err
	}
	cats := make([]*entities.TaxonomyCategory, len(models))
	for i, m := range models {
		cats[i] = &entities.TaxonomyCategory{
			ID:              m.ID,
			ParentID:        m.ParentID,
			TaxonomyVersion: m.TaxonomyVersion,
			LabelFA:         m.LabelFA,
			LabelEN:         m.LabelEN,
			DescriptionFA:   m.DescriptionFA,
			Icon:            m.Icon,
			ColorToken:      m.ColorToken,
			Kind:            enums.CategoryKind(m.Kind),
			SortOrder:       m.SortOrder,
			IsActive:        m.IsActive,
		}
	}
	return cats, nil
}

func (r *taxonomyRepository) CreateVersion(ctx context.Context, ver *entities.TaxonomyVersion) error {
	mapping := ver.IDMapping
	if len(mapping) == 0 {
		mapping = []byte("[]")
	}
	m := &TaxonomyVersionModel{
		Version:     ver.Version,
		PublishedAt: ver.PublishedAt,
		IDMapping:   mapping,
	}
	return r.db.WithContext(ctx).Create(m).Error
}

func (r *taxonomyRepository) CreateCategory(ctx context.Context, cat *entities.TaxonomyCategory) error {
	m := &TaxonomyCategoryModel{
		ID:              cat.ID,
		ParentID:        cat.ParentID,
		TaxonomyVersion: cat.TaxonomyVersion,
		LabelFA:         cat.LabelFA,
		LabelEN:         cat.LabelEN,
		DescriptionFA:   cat.DescriptionFA,
		Icon:            cat.Icon,
		ColorToken:      cat.ColorToken,
		Kind:            string(cat.Kind),
		SortOrder:       cat.SortOrder,
		IsActive:        cat.IsActive,
	}
	return r.db.WithContext(ctx).Create(m).Error
}

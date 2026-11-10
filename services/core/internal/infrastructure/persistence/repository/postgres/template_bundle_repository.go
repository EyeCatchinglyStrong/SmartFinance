package postgres

import (
	"context"

	"github.com/google/uuid"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/entities"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports/postgres"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/uuidv7"
	"gorm.io/gorm"
)

type templateBundleRepository struct {
	db *gorm.DB
}

func NewTemplateBundleRepository(db *gorm.DB) postgres.TemplateBundleRepository {
	return &templateBundleRepository{db: db}
}

func (r *templateBundleRepository) Create(ctx context.Context, bundle *entities.TemplateBundle) error {
	var publishedBy *uuid.UUID
	if bundle.PublishedBy != nil {
		u := bundle.PublishedBy.ToGoogleUUID()
		publishedBy = &u
	}
	m := &TemplateBundleModel{
		Version:         bundle.Version,
		TaxonomyVersion: bundle.TaxonomyVersion,
		Bundle:          bundle.Bundle,
		Signature:       bundle.Signature,
		KeyID:           bundle.KeyID,
		PublishedAt:     bundle.PublishedAt,
		PublishedBy:     publishedBy,
	}
	if err := r.db.WithContext(ctx).Create(m).Error; err != nil {
		return err
	}
	bundle.PublishedAt = m.PublishedAt
	return nil
}

func (r *templateBundleRepository) GetByVersion(ctx context.Context, version int) (*entities.TemplateBundle, error) {
	var m TemplateBundleModel
	if err := r.db.WithContext(ctx).Where("version = ?", version).First(&m).Error; err != nil {
		return nil, err
	}
	var publishedBy *uuidv7.UUID
	if m.PublishedBy != nil {
		u := uuidv7.FromGoogleUUID(*m.PublishedBy)
		publishedBy = &u
	}
	return &entities.TemplateBundle{
		Version:         m.Version,
		TaxonomyVersion: m.TaxonomyVersion,
		Bundle:          m.Bundle,
		Signature:       m.Signature,
		KeyID:           m.KeyID,
		PublishedAt:     m.PublishedAt,
		PublishedBy:     publishedBy,
	}, nil
}

func (r *templateBundleRepository) GetLatest(ctx context.Context) (*entities.TemplateBundle, error) {
	var m TemplateBundleModel
	if err := r.db.WithContext(ctx).Order("version DESC").First(&m).Error; err != nil {
		return nil, err
	}
	var publishedBy *uuidv7.UUID
	if m.PublishedBy != nil {
		u := uuidv7.FromGoogleUUID(*m.PublishedBy)
		publishedBy = &u
	}
	return &entities.TemplateBundle{
		Version:         m.Version,
		TaxonomyVersion: m.TaxonomyVersion,
		Bundle:          m.Bundle,
		Signature:       m.Signature,
		KeyID:           m.KeyID,
		PublishedAt:     m.PublishedAt,
		PublishedBy:     publishedBy,
	}, nil
}

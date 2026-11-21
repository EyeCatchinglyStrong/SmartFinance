package postgres

import (
	"context"
	"errors"
	"fmt"

	"github.com/google/uuid"
	"gorm.io/gorm"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/entities"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports/postgres"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/uuidv7"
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
		return nil, notFound(err)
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
		return nil, notFound(err)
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

// notFound marks a missing row with postgres.ErrNotFound and keeps the GORM
// error in the chain, so existing errors.Is checks still match.
func notFound(err error) error {
	if errors.Is(err, gorm.ErrRecordNotFound) {
		return fmt.Errorf("%w: %w", postgres.ErrNotFound, err)
	}
	return err
}

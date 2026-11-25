package postgres

import (
	"context"
	"errors"
	"fmt"

	"github.com/google/uuid"
	"github.com/gowebpki/jcs"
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
	return bundleFromModel(&m)
}

func bundleFromModel(m *TemplateBundleModel) (*entities.TemplateBundle, error) {
	canonical, err := canonicalBundle(m.Bundle)
	if err != nil {
		return nil, fmt.Errorf("bundle v%d: %w", m.Version, err)
	}
	var publishedBy *uuidv7.UUID
	if m.PublishedBy != nil {
		u := uuidv7.FromGoogleUUID(*m.PublishedBy)
		publishedBy = &u
	}
	return &entities.TemplateBundle{
		Version:         m.Version,
		TaxonomyVersion: m.TaxonomyVersion,
		Bundle:          canonical,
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
	return bundleFromModel(&m)
}

// notFound marks a missing row with postgres.ErrNotFound and keeps the GORM
// error in the chain, so existing errors.Is checks still match.
func notFound(err error) error {
	if errors.Is(err, gorm.ErrRecordNotFound) {
		return fmt.Errorf("%w: %w", postgres.ErrNotFound, err)
	}
	return err
}

// canonicalBundle returns raw in RFC 8785 (JCS) form.
//
// The bundle column is jsonb. Postgres stores it parsed and prints it back with
// its own spacing and key order, which are not the bytes that were signed.
// Devices verify the Ed25519 signature over the exact canonical bytes (ADR-0006),
// so reading must give them back. Publishing stores canonical JSON, and JCS is
// stable (canonical in, canonical out), so this restores the signed bytes.
func canonicalBundle(raw []byte) ([]byte, error) {
	out, err := jcs.Transform(raw)
	if err != nil {
		return nil, fmt.Errorf("canonicalize stored bundle: %w", err)
	}
	return out, nil
}

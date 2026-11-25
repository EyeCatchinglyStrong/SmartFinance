package catalog

import (
	"context"
	"encoding/base64"
	"encoding/json"
	"errors"
	"fmt"
	"time"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports/postgres"
)

const bundleCacheKind = "templates"

// signedBundleDTO is the openapi SignedTemplateBundle. The bundle and the
// signature are unpadded base64url; the signature covers the decoded bundle
// bytes exactly (ADR-0006).
type signedBundleDTO struct {
	BundleVersion   int    `json:"bundle_version"`
	TaxonomyVersion int    `json:"taxonomy_version"`
	KeyID           string `json:"key_id"`
	Signature       string `json:"signature"`
	PublishedAt     string `json:"published_at"`
	Bundle          string `json:"bundle"`
}

// GetBundleUseCase serves GET /v1/catalog/templates (feature 006 FR-033).
type GetBundleUseCase struct {
	uow   ports.UnitOfWork
	cache Cache
}

// NewGetBundleUseCase builds the use case.
func NewGetBundleUseCase(uow ports.UnitOfWork, cache Cache) *GetBundleUseCase {
	return &GetBundleUseCase{uow: uow, cache: cache}
}

// Run returns the latest signed bundle if it is newer than since (the version
// active on the device), otherwise NotModified. With nothing published the
// answer is also NotModified: the device keeps the baseline bundled in the app.
func (u *GetBundleUseCase) Run(ctx context.Context, since int, ifNoneMatch string) (*Payload, error) {
	repo := u.uow.Factory().TemplateBundles()
	latest, err := repo.GetLatest(ctx)
	if errors.Is(err, postgres.ErrNotFound) {
		return &Payload{NotModified: true}, nil
	}
	if err != nil {
		return nil, fmt.Errorf("read latest bundle: %w", err)
	}
	if latest.Version <= since {
		return &Payload{NotModified: true}, nil
	}

	body, etag, err := u.cache.Load(ctx, bundleCacheKind, latest.Version, func(context.Context) ([]byte, error) {
		return json.Marshal(signedBundleDTO{
			BundleVersion:   latest.Version,
			TaxonomyVersion: latest.TaxonomyVersion,
			KeyID:           latest.KeyID,
			Signature:       base64.RawURLEncoding.EncodeToString(latest.Signature),
			PublishedAt:     latest.PublishedAt.UTC().Format(time.RFC3339),
			Bundle:          base64.RawURLEncoding.EncodeToString(latest.Bundle),
		})
	})
	if err != nil {
		return nil, err
	}
	if etagMatches(ifNoneMatch, etag) {
		return &Payload{ETag: etag, NotModified: true}, nil
	}
	return &Payload{Body: body, ETag: etag}, nil
}

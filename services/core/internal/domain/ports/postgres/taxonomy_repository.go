package postgres

import (
	"context"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/entities"
)

type TaxonomyRepository interface {
	GetLatestVersion(ctx context.Context) (*entities.TaxonomyVersion, error)
	GetCategoriesByVersion(ctx context.Context, version int) ([]*entities.TaxonomyCategory, error)
	CreateVersion(ctx context.Context, ver *entities.TaxonomyVersion) error
	CreateCategory(ctx context.Context, cat *entities.TaxonomyCategory) error
}

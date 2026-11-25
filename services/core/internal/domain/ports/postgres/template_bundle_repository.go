package postgres

import (
	"context"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/entities"
)

type TemplateBundleRepository interface {
	Create(ctx context.Context, bundle *entities.TemplateBundle) error
	GetByVersion(ctx context.Context, version int) (*entities.TemplateBundle, error)
	GetLatest(ctx context.Context) (*entities.TemplateBundle, error)
}

package persistence

import (
	"gorm.io/gorm"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports/postgres"
	repo "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/persistence/repository/postgres"
)

type repositoryFactory struct {
	db *gorm.DB
}

// NewRepositoryFactory constructs a RepositoryFactory backed by GORM.
func NewRepositoryFactory(db *gorm.DB) ports.RepositoryFactory {
	return &repositoryFactory{db: db}
}

func (r *repositoryFactory) Users() postgres.UserRepository {
	return repo.NewUserRepository(r.db)
}

func (r *repositoryFactory) Devices() postgres.DeviceRepository {
	return repo.NewDeviceRepository(r.db)
}

func (r *repositoryFactory) AuditLog() postgres.AuditLogRepository {
	return repo.NewAuditLogRepository(r.db)
}

func (r *repositoryFactory) Taxonomy() postgres.TaxonomyRepository {
	return repo.NewTaxonomyRepository(r.db)
}

func (r *repositoryFactory) TemplateBundles() postgres.TemplateBundleRepository {
	return repo.NewTemplateBundleRepository(r.db)
}

func (r *repositoryFactory) Outbox() postgres.OutboxRepository {
	return repo.NewOutboxRepository(r.db)
}

func (r *repositoryFactory) ProcessedEvents() postgres.ProcessedEventRepository {
	return repo.NewProcessedEventRepository(r.db)
}

func (r *repositoryFactory) Spaces() postgres.SpaceRepository {
	return repo.NewSpaceRepository(r.db)
}

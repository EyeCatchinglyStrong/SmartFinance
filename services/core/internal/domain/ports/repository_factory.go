package ports

import (
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports/postgres"
)

// RepositoryFactory provides access to domain repositories.
type RepositoryFactory interface {
	Users() postgres.UserRepository
	Devices() postgres.DeviceRepository
	AuditLog() postgres.AuditLogRepository
	Taxonomy() postgres.TaxonomyRepository
	TemplateBundles() postgres.TemplateBundleRepository
	Outbox() postgres.OutboxRepository
	ProcessedEvents() postgres.ProcessedEventRepository
	Spaces() postgres.SpaceRepository
}

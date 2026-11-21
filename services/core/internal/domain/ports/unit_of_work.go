package ports

import "database/sql"

// UnitOfWork defines atomic transaction execution across repositories.
type UnitOfWork interface {
	Factory() RepositoryFactory
	WithTransaction(fn func(RepositoryFactory) error) error
	WithIsolation(level sql.IsolationLevel) UnitOfWork
}

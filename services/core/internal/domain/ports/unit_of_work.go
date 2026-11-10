package ports

// UnitOfWork defines atomic transaction execution across repositories.
type UnitOfWork interface {
	Factory() RepositoryFactory
	WithTransaction(fn func(RepositoryFactory) error) error
}

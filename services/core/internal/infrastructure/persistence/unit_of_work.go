package persistence

import (
	"gorm.io/gorm"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports"
)

type unitOfWork struct {
	db *gorm.DB
}

// NewUnitOfWork constructs a UnitOfWork backed by GORM.
func NewUnitOfWork(db *gorm.DB) ports.UnitOfWork {
	return &unitOfWork{db: db}
}

func (u *unitOfWork) Factory() ports.RepositoryFactory {
	return NewRepositoryFactory(u.db)
}

func (u *unitOfWork) WithTransaction(fn func(ports.RepositoryFactory) error) error {
	return u.db.Transaction(func(tx *gorm.DB) error {
		txFactory := NewRepositoryFactory(tx)
		return fn(txFactory)
	})
}

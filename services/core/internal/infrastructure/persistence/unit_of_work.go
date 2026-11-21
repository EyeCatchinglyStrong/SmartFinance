package persistence

import (
	"database/sql"

	"gorm.io/gorm"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports"
)

type unitOfWork struct {
	db        *gorm.DB
	isolation sql.IsolationLevel
}

// NewUnitOfWork constructs a UnitOfWork backed by GORM.
func NewUnitOfWork(db *gorm.DB) ports.UnitOfWork {
	return &unitOfWork{db: db}
}

func (u *unitOfWork) Factory() ports.RepositoryFactory {
	return NewRepositoryFactory(u.db)
}

func (u *unitOfWork) WithIsolation(level sql.IsolationLevel) ports.UnitOfWork {
	return &unitOfWork{db: u.db, isolation: level}
}

func (u *unitOfWork) WithTransaction(fn func(ports.RepositoryFactory) error) error {
	txFn := func(tx *gorm.DB) error {
		txFactory := NewRepositoryFactory(tx)
		return fn(txFactory)
	}
	if u.isolation != sql.LevelDefault {
		return u.db.Transaction(txFn, &sql.TxOptions{Isolation: u.isolation})
	}
	return u.db.Transaction(txFn)
}

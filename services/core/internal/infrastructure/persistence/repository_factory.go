package persistence

import (
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports"
	"gorm.io/gorm"
)

type repositoryFactory struct {
	db *gorm.DB
}

// NewRepositoryFactory constructs a RepositoryFactory backed by GORM.
func NewRepositoryFactory(db *gorm.DB) ports.RepositoryFactory {
	return &repositoryFactory{db: db}
}

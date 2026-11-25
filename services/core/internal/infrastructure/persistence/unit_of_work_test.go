package persistence

import (
	"os"
	"testing"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports"
)

func TestUnitOfWork(t *testing.T) {
	dsn := os.Getenv("CORE_DATABASE_URL")
	if dsn == "" {
		t.Skip("skipping persistence unit of work test: CORE_DATABASE_URL not set")
	}

	db, err := NewGORMDatabase(dsn)
	if err != nil {
		t.Fatalf("failed to connect GORM: %v", err)
	}

	uow := NewUnitOfWork(db)
	if uow.Factory() == nil {
		t.Error("expected non-nil factory from uow")
	}

	err = uow.WithTransaction(func(factory ports.RepositoryFactory) error {
		if factory.Users() == nil {
			t.Error("expected non-nil Users in tx")
		}
		return nil
	})
	if err != nil {
		t.Fatalf("transaction failed: %v", err)
	}
}

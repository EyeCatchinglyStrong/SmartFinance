package persistence

import (
	"testing"

	"gorm.io/gorm"
)

func TestRepositoryFactory_Methods(t *testing.T) {
	db := &gorm.DB{}
	factory := NewRepositoryFactory(db)
	if factory == nil {
		t.Fatal("expected non-nil factory")
	}

	if factory.Users() == nil {
		t.Error("expected non-nil Users()")
	}
	if factory.Devices() == nil {
		t.Error("expected non-nil Devices()")
	}
	if factory.AuditLog() == nil {
		t.Error("expected non-nil AuditLog()")
	}
	if factory.Taxonomy() == nil {
		t.Error("expected non-nil Taxonomy()")
	}
	if factory.TemplateBundles() == nil {
		t.Error("expected non-nil TemplateBundles()")
	}
	if factory.Outbox() == nil {
		t.Error("expected non-nil Outbox()")
	}
	if factory.ProcessedEvents() == nil {
		t.Error("expected non-nil ProcessedEvents()")
	}
	if factory.Spaces() == nil {
		t.Error("expected non-nil Spaces()")
	}
}

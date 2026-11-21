package postgres

import (
	"testing"
	"time"

	"github.com/google/uuid"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/entities"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/enums"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/uuidv7"
)

func TestModels_TableNames(t *testing.T) {
	if (UserModel{}).TableName() != "core.users" {
		t.Errorf("unexpected UserModel table name")
	}
	if (DeviceModel{}).TableName() != "core.devices" {
		t.Errorf("unexpected DeviceModel table name")
	}
	if (AuditLogModel{}).TableName() != "core.audit_log" {
		t.Errorf("unexpected AuditLogModel table name")
	}
	if (TaxonomyVersionModel{}).TableName() != "core.taxonomy_versions" {
		t.Errorf("unexpected TaxonomyVersionModel table name")
	}
	if (TaxonomyCategoryModel{}).TableName() != "core.taxonomy_categories" {
		t.Errorf("unexpected TaxonomyCategoryModel table name")
	}
	if (TemplateBundleModel{}).TableName() != "core.template_bundles" {
		t.Errorf("unexpected TemplateBundleModel table name")
	}
	if (OutboxEventModel{}).TableName() != "core.outbox_events" {
		t.Errorf("unexpected OutboxEventModel table name")
	}
	if (ProcessedEventModel{}).TableName() != "core.processed_events" {
		t.Errorf("unexpected ProcessedEventModel table name")
	}
}

func TestModels_UserMappers(t *testing.T) {
	if toUserDomain(nil) != nil {
		t.Errorf("expected nil for nil UserModel")
	}
	if toUserModel(nil) != nil {
		t.Errorf("expected nil for nil User domain")
	}

	uid := uuid.New()
	now := time.Now()
	m := &UserModel{
		ID:         uid,
		PhoneHMAC:  []byte("hmac"),
		PhoneEnc:   []byte("enc"),
		Role:       "admin",
		DEKWrapped: []byte("dek"),
		KEKID:      "kek",
		CreatedAt:  now,
		UpdatedAt:  now,
	}

	d := toUserDomain(m)
	if d.ID.String() != uid.String() || d.Role != enums.UserRoleAdmin {
		t.Errorf("toUserDomain mismatch: %+v", d)
	}

	m2 := toUserModel(d)
	if m2.ID != uid || m2.Role != "admin" {
		t.Errorf("toUserModel mismatch: %+v", m2)
	}

	dEmptyRole := &entities.User{ID: uuidv7.New()}
	mEmptyRole := toUserModel(dEmptyRole)
	if mEmptyRole.Role != string(enums.UserRoleUser) {
		t.Errorf("expected default role user, got %s", mEmptyRole.Role)
	}
}

func TestModels_DeviceMappers(t *testing.T) {
	if toDeviceDomain(nil) != nil {
		t.Errorf("expected nil for nil DeviceModel")
	}
	if toDeviceModel(nil) != nil {
		t.Errorf("expected nil for nil Device domain")
	}

	dNilUser := &DeviceModel{
		ID:        uuid.New(),
		PublicKey: []byte("pub"),
	}
	domNil := toDeviceDomain(dNilUser)
	if domNil.UserID != nil {
		t.Errorf("expected nil UserID")
	}
	mBackNil := toDeviceModel(domNil)
	if mBackNil.UserID != nil {
		t.Errorf("expected nil UserID on model")
	}

	userID := uuid.New()
	dWithUser := &DeviceModel{
		ID:        uuid.New(),
		UserID:    &userID,
		PublicKey: []byte("pub"),
	}
	domWithUser := toDeviceDomain(dWithUser)
	if domWithUser.UserID == nil || domWithUser.UserID.String() != userID.String() {
		t.Errorf("expected matching UserID")
	}
	mBackWith := toDeviceModel(domWithUser)
	if mBackWith.UserID == nil || *mBackWith.UserID != userID {
		t.Errorf("expected matching UserID on model")
	}
}

func TestModels_AuditLogMappers(t *testing.T) {
	if toAuditEntryDomain(nil) != nil {
		t.Errorf("expected nil for nil AuditLogModel")
	}
	if toAuditLogModel(nil) != nil {
		t.Errorf("expected nil for nil AuditEntry domain")
	}

	entryNilActor := &AuditLogModel{
		ID:     1,
		Action: "test",
		Meta:   []byte(`{"foo":"bar"}`),
	}
	domNil := toAuditEntryDomain(entryNilActor)
	if domNil.ActorID != nil {
		t.Errorf("expected nil ActorID")
	}

	mEmptyMeta := toAuditLogModel(&entities.AuditEntry{ID: 1, Action: "test"})
	if string(mEmptyMeta.Meta) != "{}" {
		t.Errorf("expected default empty meta, got %s", string(mEmptyMeta.Meta))
	}

	actorID := uuid.New()
	entryWithActor := &AuditLogModel{
		ID:      2,
		ActorID: &actorID,
		Action:  "auth",
	}
	domWithActor := toAuditEntryDomain(entryWithActor)
	if domWithActor.ActorID == nil || domWithActor.ActorID.String() != actorID.String() {
		t.Errorf("expected matching ActorID")
	}
	mBackActor := toAuditLogModel(domWithActor)
	if mBackActor.ActorID == nil || *mBackActor.ActorID != actorID {
		t.Errorf("expected matching ActorID on model")
	}
}

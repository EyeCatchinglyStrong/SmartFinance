package postgres

import (
	"time"

	"github.com/google/uuid"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/entities"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/enums"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/uuidv7"
)

// UserModel represents the core.users GORM database model.
type UserModel struct {
	ID        uuid.UUID  `gorm:"type:uuid;primaryKey;default:gen_random_uuid()"`
	PhoneHMAC []byte     `gorm:"column:phone_hmac"`
	PhoneEnc  []byte     `gorm:"column:phone_enc"`
	Role      string     `gorm:"column:role;not null;default:'user'"`
	CreatedAt time.Time  `gorm:"column:created_at;not null;default:now()"`
	UpdatedAt time.Time  `gorm:"column:updated_at;not null;default:now()"`
	DeletedAt *time.Time `gorm:"column:deleted_at"`
}

func (UserModel) TableName() string { return "core.users" }

// UserKeyModel represents the core.user_keys GORM database model.
type UserKeyModel struct {
	UserID     uuid.UUID `gorm:"type:uuid;primaryKey"`
	DEKWrapped []byte    `gorm:"column:dek_wrapped;not null"`
	KEKID      string    `gorm:"column:kek_id;not null"`
	CreatedAt  time.Time `gorm:"column:created_at;not null;default:now()"`
	UpdatedAt  time.Time `gorm:"column:updated_at;not null;default:now()"`
}

func (UserKeyModel) TableName() string { return "core.user_keys" }

func toUserDomain(m *UserModel) *entities.User {
	if m == nil {
		return nil
	}
	return &entities.User{
		ID:        uuidv7.FromGoogleUUID(m.ID),
		PhoneHMAC: m.PhoneHMAC,
		PhoneEnc:  m.PhoneEnc,
		Role:      enums.UserRole(m.Role),
		CreatedAt: m.CreatedAt,
		UpdatedAt: m.UpdatedAt,
		DeletedAt: m.DeletedAt,
	}
}

func toUserModel(e *entities.User) *UserModel {
	if e == nil {
		return nil
	}
	role := string(e.Role)
	if role == "" {
		role = string(enums.UserRoleUser)
	}
	return &UserModel{
		ID:        e.ID.ToGoogleUUID(),
		PhoneHMAC: e.PhoneHMAC,
		PhoneEnc:  e.PhoneEnc,
		Role:      role,
		CreatedAt: e.CreatedAt,
		UpdatedAt: e.UpdatedAt,
		DeletedAt: e.DeletedAt,
	}
}

// DeviceModel represents the core.devices GORM database model.
type DeviceModel struct {
	ID         uuid.UUID  `gorm:"type:uuid;primaryKey;default:gen_random_uuid()"`
	UserID     *uuid.UUID `gorm:"column:user_id"`
	PublicKey  []byte     `gorm:"column:public_key;not null;unique"`
	Platform   *string    `gorm:"column:platform"`
	AppVersion string     `gorm:"column:app_version;not null"`
	CreatedAt  time.Time  `gorm:"column:created_at;not null;default:now()"`
	LastSeenAt *time.Time `gorm:"column:last_seen_at"`
	RevokedAt  *time.Time `gorm:"column:revoked_at"`
}

func (DeviceModel) TableName() string { return "core.devices" }

func toDeviceDomain(m *DeviceModel) *entities.Device {
	if m == nil {
		return nil
	}
	var userID *uuidv7.UUID
	if m.UserID != nil {
		u := uuidv7.FromGoogleUUID(*m.UserID)
		userID = &u
	}
	return &entities.Device{
		ID:         uuidv7.FromGoogleUUID(m.ID),
		UserID:     userID,
		PublicKey:  m.PublicKey,
		Platform:   m.Platform,
		AppVersion: m.AppVersion,
		CreatedAt:  m.CreatedAt,
		LastSeenAt: m.LastSeenAt,
		RevokedAt:  m.RevokedAt,
	}
}

func toDeviceModel(e *entities.Device) *DeviceModel {
	if e == nil {
		return nil
	}
	var userID *uuid.UUID
	if e.UserID != nil {
		u := e.UserID.ToGoogleUUID()
		userID = &u
	}
	return &DeviceModel{
		ID:         e.ID.ToGoogleUUID(),
		UserID:     userID,
		PublicKey:  e.PublicKey,
		Platform:   e.Platform,
		AppVersion: e.AppVersion,
		CreatedAt:  e.CreatedAt,
		LastSeenAt: e.LastSeenAt,
		RevokedAt:  e.RevokedAt,
	}
}

// AuditLogModel represents the core.audit_log GORM database model.
type AuditLogModel struct {
	ID         int64      `gorm:"column:id;primaryKey;autoIncrement"`
	OccurredAt time.Time  `gorm:"column:occurred_at;not null;default:now()"`
	ActorType  *string    `gorm:"column:actor_type"`
	ActorID    *uuid.UUID `gorm:"column:actor_id"`
	Action     string     `gorm:"column:action;not null"`
	TargetType *string    `gorm:"column:target_type"`
	TargetID   *string    `gorm:"column:target_id"`
	RequestID  *string    `gorm:"column:request_id"`
	Meta       []byte     `gorm:"column:meta;type:jsonb;default:'{}'"`
}

func (AuditLogModel) TableName() string { return "core.audit_log" }

func toAuditEntryDomain(m *AuditLogModel) *entities.AuditEntry {
	if m == nil {
		return nil
	}
	var actorID *uuidv7.UUID
	if m.ActorID != nil {
		u := uuidv7.FromGoogleUUID(*m.ActorID)
		actorID = &u
	}
	var actorType enums.ActorType
	if m.ActorType != nil {
		actorType = enums.ActorType(*m.ActorType)
	}
	return &entities.AuditEntry{
		ID:         m.ID,
		OccurredAt: m.OccurredAt,
		ActorType:  actorType,
		ActorID:    actorID,
		Action:     m.Action,
		TargetType: m.TargetType,
		TargetID:   m.TargetID,
		RequestID:  m.RequestID,
		Meta:       m.Meta,
	}
}

func toAuditLogModel(e *entities.AuditEntry) *AuditLogModel {
	if e == nil {
		return nil
	}
	meta := e.Meta
	if len(meta) == 0 {
		meta = []byte("{}")
	}
	var actorID *uuid.UUID
	if e.ActorID != nil {
		u := e.ActorID.ToGoogleUUID()
		actorID = &u
	}
	var actorType *string
	if e.ActorType != "" {
		s := string(e.ActorType)
		actorType = &s
	}
	return &AuditLogModel{
		ID:         e.ID,
		OccurredAt: e.OccurredAt,
		ActorType:  actorType,
		ActorID:    actorID,
		Action:     e.Action,
		TargetType: e.TargetType,
		TargetID:   e.TargetID,
		RequestID:  e.RequestID,
		Meta:       meta,
	}
}

// TaxonomyVersionModel represents core.taxonomy_versions.
type TaxonomyVersionModel struct {
	Version     int       `gorm:"column:version;primaryKey"`
	PublishedAt time.Time `gorm:"column:published_at;not null"`
	IDMapping   []byte    `gorm:"column:id_mapping;type:jsonb;default:'[]'"`
}

func (TaxonomyVersionModel) TableName() string { return "core.taxonomy_versions" }

// TaxonomyCategoryModel represents core.taxonomy_categories.
type TaxonomyCategoryModel struct {
	ID              string  `gorm:"column:id;primaryKey"`
	ParentID        *string `gorm:"column:parent_id"`
	TaxonomyVersion int     `gorm:"column:taxonomy_version;not null"`
	LabelFA         string  `gorm:"column:label_fa;not null"`
	LabelEN         string  `gorm:"column:label_en;not null"`
	DescriptionFA   *string `gorm:"column:description_fa"`
	Icon            string  `gorm:"column:icon;not null"`
	ColorToken      string  `gorm:"column:color_token;not null"`
	Kind            string  `gorm:"column:kind;not null"`
	SortOrder       int     `gorm:"column:sort_order;not null"`
	IsActive        int     `gorm:"column:is_active;not null;default:1"`
}

func (TaxonomyCategoryModel) TableName() string { return "core.taxonomy_categories" }

// TemplateBundleModel represents core.template_bundles.
type TemplateBundleModel struct {
	Version         int        `gorm:"column:version;primaryKey"`
	TaxonomyVersion int        `gorm:"column:taxonomy_version;not null"`
	Bundle          []byte     `gorm:"column:bundle;type:jsonb;not null"`
	Signature       []byte     `gorm:"column:signature;not null"`
	KeyID           string     `gorm:"column:key_id;not null"`
	PublishedAt     time.Time  `gorm:"column:published_at;not null;default:now()"`
	PublishedBy     *uuid.UUID `gorm:"column:published_by"`
}

func (TemplateBundleModel) TableName() string { return "core.template_bundles" }

// OutboxEventModel represents core.outbox_events.
type OutboxEventModel struct {
	ID          uuid.UUID  `gorm:"type:uuid;primaryKey;default:gen_random_uuid()"`
	EventID     string     `gorm:"column:event_id;unique;not null"`
	Topic       string     `gorm:"column:topic;not null"`
	RoutingKey  string     `gorm:"column:routing_key;not null"`
	Payload     []byte     `gorm:"column:payload;type:jsonb;not null"`
	Status      string     `gorm:"column:status;not null;default:'pending'"`
	RetryCount  int        `gorm:"column:retry_count;not null;default:0"`
	LastError   *string    `gorm:"column:last_error"`
	CreatedAt   time.Time  `gorm:"column:created_at;not null;default:now()"`
	PublishedAt *time.Time `gorm:"column:published_at"`
}

func (OutboxEventModel) TableName() string { return "core.outbox_events" }

// ProcessedEventModel represents core.processed_events.
type ProcessedEventModel struct {
	EventID     string    `gorm:"column:event_id;primaryKey"`
	Consumer    string    `gorm:"column:consumer;primaryKey"`
	ProcessedAt time.Time `gorm:"column:processed_at;not null;default:now()"`
}

func (ProcessedEventModel) TableName() string { return "core.processed_events" }

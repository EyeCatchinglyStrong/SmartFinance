package auth

import (
	"bytes"
	"context"
	"database/sql"
	"errors"
	"strings"
	"testing"
	"time"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/entities"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports"
	portpg "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports/postgres"
	infraCrypto "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/crypto"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/envelope"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/tokens/jwt"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/uuidv7"
)

// transactionalMemUoW simulates an ACID UnitOfWork over in-memory repositories:
// writes inside WithTransaction are staged on cloned snapshots and committed
// atomically only when fn returns nil, or discarded completely on error.
type transactionalMemUoW struct {
	users   map[uuidv7.UUID]*entities.User
	devices map[uuidv7.UUID]*entities.Device
	audits  []*entities.AuditEntry

	failLinkDeviceErr error
	failAuditErr      error
	txCount           int
	rollbackCount     int
}

func newTransactionalMemUoW() *transactionalMemUoW {
	return &transactionalMemUoW{
		users:   make(map[uuidv7.UUID]*entities.User),
		devices: make(map[uuidv7.UUID]*entities.Device),
	}
}

func (u *transactionalMemUoW) Factory() ports.RepositoryFactory {
	return &memRepoFactory{
		users:   &memUserRepo{store: u.users},
		devices: &memDeviceRepo{store: u.devices, failLinkErr: u.failLinkDeviceErr},
		audits:  &memAuditRepo{entries: &u.audits, failErr: u.failAuditErr},
	}
}

func (u *transactionalMemUoW) WithIsolation(_ sql.IsolationLevel) ports.UnitOfWork {
	return u
}

func (u *transactionalMemUoW) WithTransaction(fn func(ports.RepositoryFactory) error) error {
	u.txCount++
	// Snapshot state before transaction
	stageUsers := make(map[uuidv7.UUID]*entities.User, len(u.users))
	for k, v := range u.users {
		cp := *v
		stageUsers[k] = &cp
	}
	stageDevices := make(map[uuidv7.UUID]*entities.Device, len(u.devices))
	for k, v := range u.devices {
		cp := *v
		stageDevices[k] = &cp
	}
	stageAudits := append([]*entities.AuditEntry(nil), u.audits...)

	factory := &memRepoFactory{
		users:   &memUserRepo{store: stageUsers},
		devices: &memDeviceRepo{store: stageDevices, failLinkErr: u.failLinkDeviceErr},
		audits:  &memAuditRepo{entries: &stageAudits, failErr: u.failAuditErr},
	}

	if err := fn(factory); err != nil {
		u.rollbackCount++
		return err
	}

	// Commit staged snapshot
	u.users = stageUsers
	u.devices = stageDevices
	u.audits = stageAudits
	return nil
}

type memRepoFactory struct {
	users   portpg.UserRepository
	devices portpg.DeviceRepository
	audits  portpg.AuditLogRepository
}

func (f *memRepoFactory) Users() portpg.UserRepository                     { return f.users }
func (f *memRepoFactory) Devices() portpg.DeviceRepository                 { return f.devices }
func (f *memRepoFactory) AuditLog() portpg.AuditLogRepository              { return f.audits }
func (f *memRepoFactory) Taxonomy() portpg.TaxonomyRepository              { return nil }
func (f *memRepoFactory) TemplateBundles() portpg.TemplateBundleRepository { return nil }
func (f *memRepoFactory) Outbox() portpg.OutboxRepository                  { return nil }
func (f *memRepoFactory) ProcessedEvents() portpg.ProcessedEventRepository { return nil }
func (f *memRepoFactory) Spaces() portpg.SpaceRepository                   { return nil }

type memUserRepo struct {
	store map[uuidv7.UUID]*entities.User
}

func (r *memUserRepo) Create(_ context.Context, user *entities.User) error {
	cp := *user
	r.store[user.ID] = &cp
	return nil
}

func (r *memUserRepo) GetByID(_ context.Context, id uuidv7.UUID) (*entities.User, error) {
	u, ok := r.store[id]
	if !ok {
		return nil, portpg.ErrNotFound
	}
	cp := *u
	return &cp, nil
}

func (r *memUserRepo) GetByPhoneHMAC(_ context.Context, phoneHMAC []byte) (*entities.User, error) {
	for _, u := range r.store {
		if bytes.Equal(u.PhoneHMAC, phoneHMAC) && u.DeletedAt == nil {
			cp := *u
			return &cp, nil
		}
	}
	return nil, portpg.ErrNotFound
}

func (r *memUserRepo) Update(_ context.Context, user *entities.User) error {
	cp := *user
	r.store[user.ID] = &cp
	return nil
}

func (r *memUserRepo) SoftDelete(_ context.Context, id uuidv7.UUID) error {
	delete(r.store, id)
	return nil
}

type memDeviceRepo struct {
	store       map[uuidv7.UUID]*entities.Device
	failLinkErr error
}

func (r *memDeviceRepo) Create(_ context.Context, device *entities.Device) error {
	cp := *device
	r.store[device.ID] = &cp
	return nil
}

func (r *memDeviceRepo) GetByID(_ context.Context, id uuidv7.UUID) (*entities.Device, error) {
	d, ok := r.store[id]
	if !ok {
		return nil, portpg.ErrNotFound
	}
	cp := *d
	return &cp, nil
}

func (r *memDeviceRepo) GetByPublicKey(_ context.Context, pubKey []byte) (*entities.Device, error) {
	for _, d := range r.store {
		if bytes.Equal(d.PublicKey, pubKey) {
			cp := *d
			return &cp, nil
		}
	}
	return nil, portpg.ErrNotFound
}

func (r *memDeviceRepo) LinkUser(_ context.Context, deviceID, userID uuidv7.UUID) error {
	if r.failLinkErr != nil {
		return r.failLinkErr
	}
	d, ok := r.store[deviceID]
	if !ok || d.RevokedAt != nil {
		return portpg.ErrNotFound
	}
	uid := userID
	d.UserID = &uid
	return nil
}

func (r *memDeviceRepo) CountByUserID(_ context.Context, userID uuidv7.UUID) (int, error) {
	cnt := 0
	for _, d := range r.store {
		if d.UserID != nil && *d.UserID == userID && d.RevokedAt == nil {
			cnt++
		}
	}
	return cnt, nil
}

func (r *memDeviceRepo) UpdateLastSeen(_ context.Context, _ uuidv7.UUID) error { return nil }
func (r *memDeviceRepo) Revoke(_ context.Context, _ uuidv7.UUID) error         { return nil }

type memAuditRepo struct {
	entries *[]*entities.AuditEntry
	failErr error
}

func (r *memAuditRepo) Append(_ context.Context, entry *entities.AuditEntry) error {
	if r.failErr != nil {
		return r.failErr
	}
	cp := *entry
	*r.entries = append(*r.entries, &cp)
	return nil
}

func (r *memAuditRepo) List(_ context.Context, _, _ int) ([]*entities.AuditEntry, error) {
	return *r.entries, nil
}

func newTestPersistenceDeps(t *testing.T) (*transactionalMemUoW, *infraCrypto.PhoneHasher, *envelope.UserKeyring, *jwt.Issuer) {
	t.Helper()
	uow := newTransactionalMemUoW()
	hasher, err := infraCrypto.NewPhoneHasher([]byte("test-phone-pepper-at-least-32-bytes"))
	if err != nil {
		t.Fatalf("phone hasher: %v", err)
	}
	kek, err := envelope.NewLocalKEKProvider("kek-test-v1", []byte("0123456789abcdef0123456789abcdef"))
	if err != nil {
		t.Fatalf("local kek: %v", err)
	}
	iss, err := jwt.NewIssuer(jwt.Config{Env: "local"})
	if err != nil {
		t.Fatalf("jwt issuer: %v", err)
	}
	return uow, hasher, envelope.NewUserKeyring(kek), iss
}

func TestVerifyOTP_AtomicUserCreationDEKDeviceLinkAndAudit(t *testing.T) {
	ctx := context.Background()
	uow, hasher, keyring, iss := newTestPersistenceDeps(t)

	dev1 := uuidv7.New()
	dev2 := uuidv7.New()
	uow.devices[dev1] = &entities.Device{ID: dev1, PublicKey: []byte("pub-1")}
	uow.devices[dev2] = &entities.Device{ID: dev2, PublicKey: []byte("pub-2")}

	now := time.Date(2026, 12, 17, 17, 0, 0, 0, time.UTC)
	svc := NewOTPService(FakeOTPProvider{}, testIssuer{iss}, true).
		WithPersistence(uow, hasher, keyring)
	svc.now = func() time.Time { return now }

	const phone = "+989123456789"
	if _, err := svc.Send(ctx, SendOTPRequest{Phone: phone, Channel: "sms", Captcha: "ok"}); err != nil {
		t.Fatalf("send otp: %v", err)
	}

	resp, err := svc.Verify(ctx, dev1.String(), VerifyOTPRequest{Phone: phone, Code: fakeOTPCode})
	if err != nil {
		t.Fatalf("verify otp: %v", err)
	}
	if !resp.IsNewUser || resp.User.LinkedDevices != 1 || resp.User.MaskedPhone != "0912***6789" {
		t.Fatalf("unexpected verify response: %+v", resp)
	}
	if uow.txCount != 1 || uow.rollbackCount != 0 {
		t.Fatalf("expected 1 committed transaction, got tx=%d rollback=%d", uow.txCount, uow.rollbackCount)
	}
	if len(uow.users) != 1 {
		t.Fatalf("expected 1 persisted user, got %d", len(uow.users))
	}
	for _, u := range uow.users {
		if len(u.DEKWrapped) == 0 || u.KEKID != "kek-test-v1" {
			t.Fatalf("expected wrapped DEK under kek-test-v1, got kek=%q len=%d", u.KEKID, len(u.DEKWrapped))
		}
		if len(u.PhoneEnc) == 0 || bytes.Contains(u.PhoneEnc, []byte("9123456789")) {
			t.Fatalf("phone_enc must be encrypted and never contain raw phone")
		}
		// Verify DEK can unwrap and decrypt phone_enc with AAD binding
		dek, err := keyring.UnwrapDEK(u.DEKWrapped, u.KEKID)
		if err != nil {
			t.Fatalf("unwrap DEK: %v", err)
		}
		aad := []byte("users|" + u.ID.String() + "|phone_enc")
		plain, err := keyring.Decrypt(dek, aad, u.PhoneEnc)
		if err != nil || string(plain) != phone {
			t.Fatalf("decrypt phone_enc: got %q err=%v", string(plain), err)
		}
	}
	if uow.devices[dev1].UserID == nil || uow.devices[dev1].UserID.String() != resp.User.ID {
		t.Fatalf("device 1 not linked to user %s", resp.User.ID)
	}
	if len(uow.audits) != 1 || uow.audits[0].Action != "auth.otp.verified" {
		t.Fatalf("expected 1 auth.otp.verified audit entry, got %+v", uow.audits)
	}
	if strings.Contains(string(uow.audits[0].Meta), "9123456789") {
		t.Fatalf("audit meta leaked raw phone: %s", string(uow.audits[0].Meta))
	}

	// Returning user on a second device reuses the same user ID and increments linked devices.
	now = now.Add(2 * time.Minute)
	if _, err := svc.Send(ctx, SendOTPRequest{Phone: phone, Channel: "bale", Captcha: "ok"}); err != nil {
		t.Fatalf("send otp 2: %v", err)
	}
	resp2, err := svc.Verify(ctx, dev2.String(), VerifyOTPRequest{Phone: phone, Code: fakeOTPCode})
	if err != nil {
		t.Fatalf("verify otp 2: %v", err)
	}
	if resp2.IsNewUser || resp2.User.ID != resp.User.ID || resp2.User.LinkedDevices != 2 {
		t.Fatalf("expected returning user with 2 linked devices, got %+v", resp2)
	}
}

func TestVerifyOTP_RollbackOnDeviceLinkFailure(t *testing.T) {
	ctx := context.Background()
	uow, hasher, keyring, iss := newTestPersistenceDeps(t)

	dev1 := uuidv7.New()
	uow.devices[dev1] = &entities.Device{ID: dev1, PublicKey: []byte("pub-1")}
	uow.failLinkDeviceErr = errors.New("injected device link failure")

	now := time.Date(2026, 12, 17, 17, 5, 0, 0, time.UTC)
	svc := NewOTPService(FakeOTPProvider{}, testIssuer{iss}, true).
		WithPersistence(uow, hasher, keyring)
	svc.now = func() time.Time { return now }

	const phone = "+989120001122"
	if _, err := svc.Send(ctx, SendOTPRequest{Phone: phone, Channel: "sms", Captcha: "ok"}); err != nil {
		t.Fatalf("send otp: %v", err)
	}

	// Injected failure on device link must fail Verify and roll back user + DEK + audit (rubric #17).
	if _, err := svc.Verify(ctx, dev1.String(), VerifyOTPRequest{Phone: phone, Code: fakeOTPCode}); err == nil {
		t.Fatal("expected error when device linking fails")
	}
	if uow.rollbackCount != 1 {
		t.Fatalf("expected 1 rolled-back transaction, got %d", uow.rollbackCount)
	}
	if len(uow.users) != 0 {
		t.Fatalf("rollback proof failed: expected 0 committed users, got %d", len(uow.users))
	}
	if uow.devices[dev1].UserID != nil {
		t.Fatalf("rollback proof failed: device must not be linked")
	}
	if len(uow.audits) != 0 {
		t.Fatalf("rollback proof failed: expected 0 committed audit entries, got %d", len(uow.audits))
	}
}

func TestVerifyOTP_WrongCodeAttemptsBurnAndExpiry(t *testing.T) {
	ctx := context.Background()
	uow, hasher, keyring, iss := newTestPersistenceDeps(t)

	dev1 := uuidv7.New()
	uow.devices[dev1] = &entities.Device{ID: dev1, PublicKey: []byte("pub-1")}

	now := time.Date(2026, 12, 17, 17, 10, 0, 0, time.UTC)
	svc := NewOTPService(FakeOTPProvider{}, testIssuer{iss}, true).
		WithPersistence(uow, hasher, keyring)
	svc.now = func() time.Time { return now }

	const phone = "+989123334455"
	if _, err := svc.Send(ctx, SendOTPRequest{Phone: phone, Channel: "sms", Captcha: "ok"}); err != nil {
		t.Fatalf("send otp: %v", err)
	}

	// 4 wrong attempts decrement remaining_attempts from 4 down to 1.
	for i := 1; i <= 4; i++ {
		_, err := svc.Verify(ctx, dev1.String(), VerifyOTPRequest{Phone: phone, Code: "00000"})
		var inv *InvalidOTPError
		if !errors.As(err, &inv) || inv.RemainingAttempts != 5-i {
			t.Fatalf("attempt %d: expected RemainingAttempts=%d, got %v", i, 5-i, err)
		}
	}
	// 5th wrong attempt burns the challenge.
	if _, err := svc.Verify(ctx, dev1.String(), VerifyOTPRequest{Phone: phone, Code: "00000"}); !errors.Is(err, ErrOTPExpiredOrBurned) {
		t.Fatalf("expected ErrOTPExpiredOrBurned on 5th wrong attempt, got %v", err)
	}
	if len(uow.users) != 0 || len(uow.audits) != 0 {
		t.Fatalf("failed verification must not touch persistence")
	}

	// Expired OTP returns ErrOTPExpiredOrBurned.
	now = now.Add(3 * time.Minute)
	if _, err := svc.Send(ctx, SendOTPRequest{Phone: phone, Channel: "sms", Captcha: "ok"}); err != nil {
		t.Fatalf("send otp 2: %v", err)
	}
	now = now.Add(3 * time.Minute)
	if _, err := svc.Verify(ctx, dev1.String(), VerifyOTPRequest{Phone: phone, Code: fakeOTPCode}); !errors.Is(err, ErrOTPExpiredOrBurned) {
		t.Fatalf("expected ErrOTPExpiredOrBurned on expired code, got %v", err)
	}
}

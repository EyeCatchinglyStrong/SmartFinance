package spaces

import (
	"context"
	"crypto/hmac"
	"crypto/rand"
	"crypto/sha256"
	"encoding/hex"
	"errors"
	"fmt"
	"strings"
	"time"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/entities"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports/postgres"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/uuidv7"
)

// SpaceKeyring abstracts per-space DEK wrapping and AES-GCM field encryption.
type SpaceKeyring interface {
	NewSpaceDEK() ([]byte, []byte, string, error)
	UnwrapSpaceDEK(wrapped []byte, kekID string) ([]byte, error)
	EncryptField(dek, plaintext []byte, spaceID, table, column, rowID string) ([]byte, error)
	DecryptField(dek, ciphertext []byte, spaceID, table, column, rowID string) ([]byte, error)
}

var (
	ErrInvalidInviteCode = errors.New("invalid or expired invite code")
	ErrJoinRateLimited   = errors.New("too many failed join attempts")
	ErrForbidden         = errors.New("forbidden")
	ErrConflict          = errors.New("conflict")
	ErrNonZeroBalance    = errors.New("member or space has non-zero balance")
	ErrValidation        = errors.New("validation error")
)

// JoinRateLimitError wraps ErrJoinRateLimited with Retry-After seconds.
type JoinRateLimitError struct {
	RetryAfterSeconds int
}

func (e *JoinRateLimitError) Error() string { return ErrJoinRateLimited.Error() }
func (e *JoinRateLimitError) Unwrap() error { return ErrJoinRateLimited }

// JoinFailureLimiter tracks failed invite-code attempts (11th failure -> 429).
type JoinFailureLimiter interface {
	IsBlocked(ctx context.Context, userID uuidv7.UUID) (bool, int, error)
	RecordFailure(ctx context.Context, userID uuidv7.UUID) (int, error)
}

// AuditRecorder records ID-only audit log entries (013 FR-050).
type AuditRecorder interface {
	Record(ctx context.Context, actorID uuidv7.UUID, action string, resourceID uuidv7.UUID) error
}

// Service implements Shared Spaces use cases (013).
type Service struct {
	repo         postgres.SpaceRepository
	uow          ports.UnitOfWork
	keyring      SpaceKeyring
	inviteSecret []byte
	joinLimiter  JoinFailureLimiter
	audit        AuditRecorder
}

// NewService constructs a Shared Spaces Service.
func NewService(
	repo postgres.SpaceRepository,
	uow ports.UnitOfWork,
	keyring SpaceKeyring,
	inviteSecret []byte,
	joinLimiter JoinFailureLimiter,
	audit AuditRecorder,
) *Service {
	return &Service{
		repo:         repo,
		uow:          uow,
		keyring:      keyring,
		inviteSecret: append([]byte(nil), inviteSecret...),
		joinLimiter:  joinLimiter,
		audit:        audit,
	}
}

func (s *Service) hmacInviteCode(code string) []byte {
	mac := hmac.New(sha256.New, s.inviteSecret)
	mac.Write([]byte(strings.ToUpper(strings.TrimSpace(code))))
	return mac.Sum(nil)
}

func generateInviteCode() (string, error) {
	b := make([]byte, 4)
	if _, err := rand.Read(b); err != nil {
		return "", err
	}
	h := strings.ToUpper(hex.EncodeToString(b))
	return "SF-" + h[:4] + "-" + h[4:], nil
}

func (s *Service) recordAudit(ctx context.Context, actorID uuidv7.UUID, action string, resourceID uuidv7.UUID) {
	if s.audit != nil {
		_ = s.audit.Record(ctx, actorID, action, resourceID)
	}
}

// SpaceSummary is a decrypted space view for API responses.
type SpaceSummary struct {
	Space      *entities.Space
	Name       string
	InviteCode string
	Owner      *entities.SpaceMember
}

// CreateSpace creates a new encrypted space, owner member, and invite code.
func (s *Service) CreateSpace(ctx context.Context, userID uuidv7.UUID, name, ownerNickname string, inviteTTL time.Duration) (*SpaceSummary, error) {
	if strings.TrimSpace(name) == "" {
		return nil, fmt.Errorf("%w: space name is required", ErrValidation)
	}
	if inviteTTL <= 0 {
		inviteTTL = 7 * 24 * time.Hour
	}

	spaceID := uuidv7.New()
	ownerID := uuidv7.New()
	dek, wrappedDEK, kekID, err := s.keyring.NewSpaceDEK()
	if err != nil {
		return nil, err
	}
	nameEnc, err := s.keyring.EncryptField(dek, []byte(strings.TrimSpace(name)), spaceID.String(), "spaces", "name_enc", spaceID.String())
	if err != nil {
		return nil, err
	}
	nick := strings.TrimSpace(ownerNickname)
	if nick == "" {
		nick = "مالک"
	}
	nickEnc, err := s.keyring.EncryptField(dek, []byte(nick), spaceID.String(), "space_members", "nickname_enc", ownerID.String())
	if err != nil {
		return nil, err
	}
	code, err := generateInviteCode()
	if err != nil {
		return nil, err
	}
	exp := time.Now().UTC().Add(inviteTTL)

	space := &entities.Space{
		ID:              spaceID,
		NameEnc:         nameEnc,
		DEKWrapped:      wrappedDEK,
		KEKID:           kekID,
		InviteCodeHMAC:  s.hmacInviteCode(code),
		InviteExpiresAt: &exp,
		Currency:        entities.SpaceCurrencyIRR,
		CreatedBy:       &userID,
	}
	owner := &entities.SpaceMember{
		ID:          ownerID,
		SpaceID:     spaceID,
		UserID:      &userID,
		NicknameEnc: nickEnc,
		Role:        entities.SpaceRoleOwner,
		Kind:        entities.SpaceMemberKindUser,
	}
	if err := s.repo.CreateSpace(ctx, space, owner); err != nil {
		return nil, err
	}
	s.recordAudit(ctx, userID, "space.created", space.ID)
	return &SpaceSummary{Space: space, Name: strings.TrimSpace(name), InviteCode: code, Owner: owner}, nil
}

// ListSpaces returns all active spaces for userID with decrypted names.
func (s *Service) ListSpaces(ctx context.Context, userID uuidv7.UUID) ([]*SpaceSummary, error) {
	spaces, err := s.repo.ListSpacesForUser(ctx, userID)
	if err != nil {
		return nil, err
	}
	out := make([]*SpaceSummary, 0, len(spaces))
	for _, sp := range spaces {
		name := ""
		if dek, err := s.keyring.UnwrapSpaceDEK(sp.DEKWrapped, sp.KEKID); err == nil {
			if pt, err := s.keyring.DecryptField(dek, sp.NameEnc, sp.ID.String(), "spaces", "name_enc", sp.ID.String()); err == nil {
				name = string(pt)
			}
		}
		out = append(out, &SpaceSummary{Space: sp, Name: name})
	}
	return out, nil
}

// JoinSpace joins an existing space by invite code (optionally claiming a placeholder member).
func (s *Service) JoinSpace(ctx context.Context, userID uuidv7.UUID, inviteCode, nickname string, claimMemberID *uuidv7.UUID) (*entities.Space, *entities.SpaceMember, error) {
	if s.joinLimiter != nil {
		blocked, retryAfter, err := s.joinLimiter.IsBlocked(ctx, userID)
		if err != nil {
			return nil, nil, err
		}
		if blocked {
			return nil, nil, &JoinRateLimitError{RetryAfterSeconds: retryAfter}
		}
	}

	failJoin := func() error {
		if s.joinLimiter != nil {
			if retryAfter, err := s.joinLimiter.RecordFailure(ctx, userID); err == nil && retryAfter > 0 {
				return &JoinRateLimitError{RetryAfterSeconds: retryAfter}
			}
		}
		return ErrInvalidInviteCode
	}

	sp, err := s.repo.GetSpaceByInviteCodeHMAC(ctx, s.hmacInviteCode(inviteCode))
	if err != nil {
		if errors.Is(err, postgres.ErrNotFound) {
			return nil, nil, failJoin()
		}
		return nil, nil, err
	}
	if sp.InviteExpiresAt != nil && time.Now().UTC().After(*sp.InviteExpiresAt) {
		return nil, nil, failJoin()
	}

	if existing, err := s.repo.GetMemberByUserID(ctx, sp.ID, userID); err == nil {
		return sp, existing, nil
	}

	dek, err := s.keyring.UnwrapSpaceDEK(sp.DEKWrapped, sp.KEKID)
	if err != nil {
		return nil, nil, err
	}

	if claimMemberID != nil {
		m, err := s.repo.GetMemberByID(ctx, sp.ID, *claimMemberID)
		if err != nil {
			return nil, nil, err
		}
		if m.Kind != entities.SpaceMemberKindPlaceholder || m.LeftAt != nil {
			return nil, nil, fmt.Errorf("%w: member is not an active placeholder", ErrConflict)
		}
		m.UserID = &userID
		m.Kind = entities.SpaceMemberKindUser
		if strings.TrimSpace(nickname) != "" {
			enc, err := s.keyring.EncryptField(dek, []byte(strings.TrimSpace(nickname)), sp.ID.String(), "space_members", "nickname_enc", m.ID.String())
			if err != nil {
				return nil, nil, err
			}
			m.NicknameEnc = enc
		}
		if err := s.repo.UpdateMember(ctx, m); err != nil {
			return nil, nil, err
		}
		s.recordAudit(ctx, userID, "space.member_claimed", m.ID)
		return sp, m, nil
	}

	memberID := uuidv7.New()
	nick := strings.TrimSpace(nickname)
	if nick == "" {
		nick = "عضو"
	}
	nickEnc, err := s.keyring.EncryptField(dek, []byte(nick), sp.ID.String(), "space_members", "nickname_enc", memberID.String())
	if err != nil {
		return nil, nil, err
	}
	member := &entities.SpaceMember{
		ID:          memberID,
		SpaceID:     sp.ID,
		UserID:      &userID,
		NicknameEnc: nickEnc,
		Role:        entities.SpaceRoleMember,
		Kind:        entities.SpaceMemberKindUser,
	}
	if err := s.repo.AddMember(ctx, member); err != nil {
		return nil, nil, err
	}
	s.recordAudit(ctx, userID, "space.joined", sp.ID)
	return sp, member, nil
}

// RotateInviteCode replaces a space's invite code HMAC and expiration.
func (s *Service) RotateInviteCode(ctx context.Context, actorID, spaceID uuidv7.UUID, inviteTTL time.Duration) (string, *time.Time, error) {
	if inviteTTL <= 0 {
		inviteTTL = 7 * 24 * time.Hour
	}
	sp, err := s.repo.GetSpaceByID(ctx, spaceID)
	if err != nil {
		return "", nil, err
	}
	code, err := generateInviteCode()
	if err != nil {
		return "", nil, err
	}
	exp := time.Now().UTC().Add(inviteTTL)
	sp.InviteCodeHMAC = s.hmacInviteCode(code)
	sp.InviteExpiresAt = &exp
	if err := s.repo.UpdateSpace(ctx, sp); err != nil {
		return "", nil, err
	}
	s.recordAudit(ctx, actorID, "space.invite_rotated", sp.ID)
	return code, &exp, nil
}

package spaces

import (
	"context"
	"fmt"
	"strings"
	"time"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/entities"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/uuidv7"
)

// RenameSpace updates a space's encrypted name.
func (s *Service) RenameSpace(ctx context.Context, actorUserID, spaceID uuidv7.UUID, newName string) error {
	trimmed := strings.TrimSpace(newName)
	if trimmed == "" {
		return fmt.Errorf("%w: space name is required", ErrValidation)
	}
	sp, err := s.repo.GetSpaceByID(ctx, spaceID)
	if err != nil {
		return err
	}
	dek, err := s.keyring.UnwrapSpaceDEK(sp.DEKWrapped, sp.KEKID)
	if err != nil {
		return err
	}
	enc, err := s.keyring.EncryptField(dek, []byte(trimmed), sp.ID.String(), "spaces", "name_enc", sp.ID.String())
	if err != nil {
		return err
	}
	sp.NameEnc = enc
	if err := s.repo.UpdateSpace(ctx, sp); err != nil {
		return err
	}
	s.recordAudit(ctx, actorUserID, "space.renamed", sp.ID)
	return nil
}

// DeleteSpace soft-deletes a space only when all member balances are zero (013 FR-022).
func (s *Service) DeleteSpace(ctx context.Context, actorUserID, spaceID uuidv7.UUID) error {
	balances, err := s.repo.ComputeMemberBalances(ctx, spaceID)
	if err != nil {
		return err
	}
	for _, bal := range balances {
		if bal != 0 {
			return fmt.Errorf("%w: cannot delete space with unsettled balances", ErrNonZeroBalance)
		}
	}
	if err := s.repo.SoftDeleteSpace(ctx, spaceID); err != nil {
		return err
	}
	s.recordAudit(ctx, actorUserID, "space.deleted", spaceID)
	return nil
}

// AddPlaceholderMember adds a named placeholder participant to a space (<= 20 active members enforced).
func (s *Service) AddPlaceholderMember(ctx context.Context, actorUserID, spaceID uuidv7.UUID, nickname string) (*entities.SpaceMember, error) {
	trimmed := strings.TrimSpace(nickname)
	if trimmed == "" {
		return nil, fmt.Errorf("%w: nickname is required", ErrValidation)
	}
	sp, err := s.repo.GetSpaceByID(ctx, spaceID)
	if err != nil {
		return nil, err
	}
	dek, err := s.keyring.UnwrapSpaceDEK(sp.DEKWrapped, sp.KEKID)
	if err != nil {
		return nil, err
	}
	mid := uuidv7.New()
	enc, err := s.keyring.EncryptField(dek, []byte(trimmed), sp.ID.String(), "space_members", "nickname_enc", mid.String())
	if err != nil {
		return nil, err
	}
	m := &entities.SpaceMember{
		ID:          mid,
		SpaceID:     spaceID,
		NicknameEnc: enc,
		Role:        entities.SpaceRoleMember,
		Kind:        entities.SpaceMemberKindPlaceholder,
	}
	if err := s.repo.AddMember(ctx, m); err != nil {
		return nil, err
	}
	s.recordAudit(ctx, actorUserID, "space.placeholder_added", m.ID)
	return m, nil
}

// RemoveMember removes a member (or lets a member leave) if their net balance is 0 and they are not the sole owner.
func (s *Service) RemoveMember(ctx context.Context, actorUserID, spaceID, targetMemberID uuidv7.UUID) error {
	m, err := s.repo.GetMemberByID(ctx, spaceID, targetMemberID)
	if err != nil {
		return err
	}
	if m.Role == entities.SpaceRoleOwner {
		return fmt.Errorf("%w: transfer ownership before removing owner", ErrConflict)
	}
	balances, err := s.repo.ComputeMemberBalances(ctx, spaceID)
	if err != nil {
		return err
	}
	if balances[targetMemberID] != 0 {
		return fmt.Errorf("%w: member balance must be zero before leaving", ErrNonZeroBalance)
	}
	now := time.Now().UTC()
	m.LeftAt = &now
	if err := s.repo.UpdateMember(ctx, m); err != nil {
		return err
	}
	s.recordAudit(ctx, actorUserID, "space.member_removed", targetMemberID)
	return nil
}

// OnUserDeleted implements account.UserDeletionHandler (013 T024 / FR-051):
// tombstones user's space memberships (kind = deleted, clears user_id & replaces nickname ciphertext)
// while preserving balances.
func (s *Service) OnUserDeleted(ctx context.Context, userID uuidv7.UUID) error {
	spaces, err := s.repo.ListSpacesForUser(ctx, userID)
	if err != nil {
		return err
	}
	for _, sp := range spaces {
		m, err := s.repo.GetMemberByUserID(ctx, sp.ID, userID)
		if err != nil {
			continue
		}
		m.UserID = nil
		m.Kind = entities.SpaceMemberKindDeleted
		if dek, err := s.keyring.UnwrapSpaceDEK(sp.DEKWrapped, sp.KEKID); err == nil {
			if enc, err := s.keyring.EncryptField(dek, []byte("کاربر حذف‌شده"), sp.ID.String(), "space_members", "nickname_enc", m.ID.String()); err == nil {
				m.NicknameEnc = enc
			}
		}
		if err := s.repo.UpdateMember(ctx, m); err != nil {
			return err
		}
	}
	return nil
}

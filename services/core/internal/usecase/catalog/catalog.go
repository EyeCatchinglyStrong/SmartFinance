// Package catalog holds the operator use cases for the parser template
// catalog: validating a template directory and publishing a signed bundle
// (feature 006, FR-031, FR-032).
package catalog

import (
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"strconv"
	"time"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/entities"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/enums"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports/postgres"
)

// AuditActionPublish is the audit_log action written for a publish.
const AuditActionPublish = "catalog.publish"

// Report summarizes a validated template directory.
type Report struct {
	Banks     int
	Templates int
	Fixtures  int
}

// Assembled is a bundle in canonical (RFC 8785) JSON, ready to sign.
type Assembled struct {
	Version         int
	TaxonomyVersion int
	Canonical       []byte
}

// Source reads and checks a template directory. The infrastructure catalog
// package implements it.
type Source interface {
	// Validate runs every check, including all fixtures, and returns an error
	// that lists every problem.
	Validate(dir string) (Report, error)
	// Assemble returns the canonical bundle. A version of 0 keeps the
	// bundle_version written in the files.
	Assemble(dir string, version int) (Assembled, error)
}

// Signer signs canonical bundle bytes.
type Signer interface {
	Sign(canonical []byte) []byte
	KeyID() string
}

// ValidateUseCase checks a template directory without publishing it.
type ValidateUseCase struct{ src Source }

// NewValidateUseCase builds the use case.
func NewValidateUseCase(src Source) *ValidateUseCase { return &ValidateUseCase{src: src} }

// Run validates dir.
func (u *ValidateUseCase) Run(dir string) (Report, error) { return u.src.Validate(dir) }

// PublishOptions controls a publish.
type PublishOptions struct {
	Dir string
	// DryRun signs the bundle but does not store it or touch the database.
	// The bundle keeps the bundle_version written in the files.
	DryRun bool
}

// PublishResult describes the signed bundle. It holds no message content.
type PublishResult struct {
	Version         int
	TaxonomyVersion int
	KeyID           string
	Canonical       []byte
	Signature       []byte
	Stored          bool
}

// PublishUseCase validates, signs and stores a new bundle version.
type PublishUseCase struct {
	uow    ports.UnitOfWork
	src    Source
	signer Signer
	now    func() time.Time
}

// NewPublishUseCase builds the use case. uow may be nil when only dry runs
// are needed.
func NewPublishUseCase(uow ports.UnitOfWork, src Source, signer Signer) *PublishUseCase {
	return &PublishUseCase{uow: uow, src: src, signer: signer, now: time.Now}
}

// Run validates the directory first; nothing is stored if that fails. A real
// publish then, in one transaction, reads the latest stored version, assembles
// and signs version latest+1, inserts it (versions are immutable: a duplicate
// insert fails) and writes one audit entry.
func (u *PublishUseCase) Run(ctx context.Context, opts PublishOptions) (*PublishResult, error) {
	if _, err := u.src.Validate(opts.Dir); err != nil {
		return nil, err
	}
	if opts.DryRun {
		return u.build(opts.Dir, 0, false)
	}
	if u.uow == nil {
		return nil, errors.New("catalog: database is required to publish")
	}

	var res *PublishResult
	err := u.uow.WithTransaction(func(f ports.RepositoryFactory) error {
		latest := 0
		cur, err := f.TemplateBundles().GetLatest(ctx)
		switch {
		case err == nil:
			latest = cur.Version
		case errors.Is(err, postgres.ErrNotFound):
		default:
			return fmt.Errorf("read latest bundle: %w", err)
		}

		r, err := u.build(opts.Dir, latest+1, true)
		if err != nil {
			return err
		}
		now := u.now()
		if err := f.TemplateBundles().Create(ctx, &entities.TemplateBundle{
			Version:         r.Version,
			TaxonomyVersion: r.TaxonomyVersion,
			Bundle:          r.Canonical,
			Signature:       r.Signature,
			KeyID:           r.KeyID,
			PublishedAt:     now,
		}); err != nil {
			return fmt.Errorf("store bundle: %w", err)
		}

		target, id := "template_bundle", strconv.Itoa(r.Version)
		meta, _ := json.Marshal(map[string]any{"key_id": r.KeyID, "taxonomy_version": r.TaxonomyVersion})
		if err := f.AuditLog().Append(ctx, &entities.AuditEntry{
			OccurredAt: now,
			ActorType:  enums.ActorTypeAdmin,
			Action:     AuditActionPublish,
			TargetType: &target,
			TargetID:   &id,
			Meta:       meta,
		}); err != nil {
			return fmt.Errorf("write audit entry: %w", err)
		}
		res = r
		return nil
	})
	if err != nil {
		return nil, err
	}
	return res, nil
}

func (u *PublishUseCase) build(dir string, version int, stored bool) (*PublishResult, error) {
	a, err := u.src.Assemble(dir, version)
	if err != nil {
		return nil, err
	}
	return &PublishResult{
		Version:         a.Version,
		TaxonomyVersion: a.TaxonomyVersion,
		KeyID:           u.signer.KeyID(),
		Canonical:       a.Canonical,
		Signature:       u.signer.Sign(a.Canonical),
		Stored:          stored,
	}, nil
}

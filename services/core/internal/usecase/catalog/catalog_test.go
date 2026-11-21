package catalog

import (
	"context"
	"database/sql"
	"encoding/json"
	"errors"
	"fmt"
	"testing"
	"time"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/entities"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/enums"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports/postgres"
)

type fakeSource struct {
	report      Report
	validateErr error
	assembleErr error
	gotVersion  int
	calls       []string
}

func (f *fakeSource) Validate(string) (Report, error) {
	f.calls = append(f.calls, "validate")
	return f.report, f.validateErr
}

func (f *fakeSource) Assemble(_ string, v int) (Assembled, error) {
	f.calls = append(f.calls, "assemble")
	f.gotVersion = v
	if f.assembleErr != nil {
		return Assembled{}, f.assembleErr
	}
	if v == 0 {
		v = 7 // version authored in the files
	}
	return Assembled{Version: v, TaxonomyVersion: 3, Canonical: []byte(fmt.Sprintf(`{"bundle_version":%d}`, v))}, nil
}

type fakeSigner struct{}

func (fakeSigner) Sign(b []byte) []byte { return append([]byte("sig:"), b...) }
func (fakeSigner) KeyID() string        { return "k1" }

type store struct {
	bundles []*entities.TemplateBundle
	audit   []*entities.AuditEntry
	failNew error
	txRuns  int
}

type bundles struct {
	postgres.TemplateBundleRepository
	s *store
}

func (b bundles) GetLatest(context.Context) (*entities.TemplateBundle, error) {
	if len(b.s.bundles) == 0 {
		return nil, fmt.Errorf("%w: none", postgres.ErrNotFound)
	}
	return b.s.bundles[len(b.s.bundles)-1], nil
}

func (b bundles) Create(_ context.Context, e *entities.TemplateBundle) error {
	if b.s.failNew != nil {
		return b.s.failNew
	}
	for _, x := range b.s.bundles {
		if x.Version == e.Version {
			return errors.New("duplicate version")
		}
	}
	b.s.bundles = append(b.s.bundles, e)
	return nil
}

type audit struct {
	postgres.AuditLogRepository
	s *store
}

func (a audit) Append(_ context.Context, e *entities.AuditEntry) error {
	a.s.audit = append(a.s.audit, e)
	return nil
}

type factory struct {
	ports.RepositoryFactory
	s *store
}

func (f factory) TemplateBundles() postgres.TemplateBundleRepository { return bundles{s: f.s} }
func (f factory) AuditLog() postgres.AuditLogRepository              { return audit{s: f.s} }

type uow struct{ s *store }

func (u uow) Factory() ports.RepositoryFactory                  { return factory{s: u.s} }
func (u uow) WithIsolation(sql.IsolationLevel) ports.UnitOfWork { return u }
func (u uow) WithTransaction(fn func(ports.RepositoryFactory) error) error {
	u.s.txRuns++
	nb, na := len(u.s.bundles), len(u.s.audit)
	if err := fn(factory{s: u.s}); err != nil {
		u.s.bundles, u.s.audit = u.s.bundles[:nb], u.s.audit[:na]
		return err
	}
	return nil
}

func newPublisher(src *fakeSource, s *store) *PublishUseCase {
	uc := NewPublishUseCase(uow{s: s}, src, fakeSigner{})
	uc.now = func() time.Time { return time.Date(2026, 11, 13, 12, 0, 0, 0, time.UTC) }
	return uc
}

func TestValidateReturnsReport(t *testing.T) {
	src := &fakeSource{report: Report{Banks: 6, Templates: 12, Fixtures: 40}}
	got, err := NewValidateUseCase(src).Run("catalog/templates")
	if err != nil || got.Templates != 12 || got.Fixtures != 40 {
		t.Fatalf("got %+v, %v", got, err)
	}
	src.validateErr = errors.New("fixture failed")
	if _, err := NewValidateUseCase(src).Run("x"); err == nil {
		t.Fatal("validation error must propagate")
	}
}

func TestPublishFirstBundleIsVersionOne(t *testing.T) {
	s := &store{}
	src := &fakeSource{}
	res, err := newPublisher(src, s).Run(context.Background(), PublishOptions{Dir: "d"})
	if err != nil {
		t.Fatalf("Run: %v", err)
	}
	if res.Version != 1 || src.gotVersion != 1 || !res.Stored {
		t.Errorf("result %+v, assembled version %d", res, src.gotVersion)
	}
	if len(s.bundles) != 1 {
		t.Fatalf("stored %d bundles", len(s.bundles))
	}
	b := s.bundles[0]
	if b.Version != 1 || b.TaxonomyVersion != 3 || b.KeyID != "k1" || string(b.Signature) != `sig:{"bundle_version":1}` {
		t.Errorf("stored bundle %+v", b)
	}
	if !b.PublishedAt.Equal(time.Date(2026, 11, 13, 12, 0, 0, 0, time.UTC)) {
		t.Errorf("published at %v", b.PublishedAt)
	}
}

func TestPublishIsMonotonic(t *testing.T) {
	s := &store{bundles: []*entities.TemplateBundle{{Version: 4}}}
	res, err := newPublisher(&fakeSource{}, s).Run(context.Background(), PublishOptions{Dir: "d"})
	if err != nil || res.Version != 5 {
		t.Fatalf("got %+v, %v; want version 5", res, err)
	}
}

func TestPublishValidatesBeforeTouchingTheStore(t *testing.T) {
	s := &store{}
	src := &fakeSource{validateErr: errors.New("bad pattern")}
	if _, err := newPublisher(src, s).Run(context.Background(), PublishOptions{Dir: "d"}); err == nil {
		t.Fatal("must fail")
	}
	if s.txRuns != 0 || len(s.bundles) != 0 {
		t.Errorf("store touched after failed validation: tx=%d bundles=%d", s.txRuns, len(s.bundles))
	}
	if len(src.calls) != 1 || src.calls[0] != "validate" {
		t.Errorf("calls = %v", src.calls)
	}
}

func TestPublishWritesAuditWithoutContent(t *testing.T) {
	s := &store{}
	if _, err := newPublisher(&fakeSource{}, s).Run(context.Background(), PublishOptions{Dir: "d"}); err != nil {
		t.Fatal(err)
	}
	if len(s.audit) != 1 {
		t.Fatalf("audit entries = %d", len(s.audit))
	}
	a := s.audit[0]
	if a.Action != AuditActionPublish || a.ActorType != enums.ActorTypeAdmin || a.TargetType == nil || *a.TargetType != "template_bundle" || a.TargetID == nil || *a.TargetID != "1" {
		t.Errorf("audit = %+v", a)
	}
	var meta map[string]any
	if err := json.Unmarshal(a.Meta, &meta); err != nil {
		t.Fatal(err)
	}
	if meta["key_id"] != "k1" {
		t.Errorf("meta = %s", a.Meta)
	}
}

func TestPublishRollsBackWhenInsertFails(t *testing.T) {
	s := &store{failNew: errors.New("db down")}
	if _, err := newPublisher(&fakeSource{}, s).Run(context.Background(), PublishOptions{Dir: "d"}); err == nil {
		t.Fatal("must fail")
	}
	if len(s.audit) != 0 {
		t.Errorf("audit written despite failed insert: %d", len(s.audit))
	}
}

func TestPublishDryRunUsesFileVersionAndNoStore(t *testing.T) {
	src := &fakeSource{}
	// A nil unit of work proves a dry run never opens the database.
	uc := NewPublishUseCase(nil, src, fakeSigner{})
	res, err := uc.Run(context.Background(), PublishOptions{Dir: "d", DryRun: true})
	if err != nil {
		t.Fatalf("Run: %v", err)
	}
	if res.Stored || res.Version != 7 || src.gotVersion != 0 {
		t.Errorf("result %+v, assembled version %d", res, src.gotVersion)
	}
	if string(res.Signature) != `sig:{"bundle_version":7}` || res.KeyID != "k1" {
		t.Errorf("signature %q key %q", res.Signature, res.KeyID)
	}
}

func TestPublishAssembleErrorPropagates(t *testing.T) {
	s := &store{}
	if _, err := newPublisher(&fakeSource{assembleErr: errors.New("boom")}, s).Run(context.Background(), PublishOptions{Dir: "d"}); err == nil {
		t.Fatal("must fail")
	}
	if len(s.bundles) != 0 {
		t.Error("bundle stored despite assemble failure")
	}
}

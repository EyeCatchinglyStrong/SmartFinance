// Package classify provides concrete infrastructure adapters for classification,
// feedback, and search use cases (in-memory quota/idempotency stores, PII scrubber,
// HMAC contributor hasher, and taxonomy lookup adapter).
package classify

import (
	"context"
	"crypto/hmac"
	"crypto/sha256"
	"errors"
	"regexp"
	"strings"
	"sync"
	"time"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports/postgres"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/uuidv7"
)

// MemoryQuotaStore is a thread-safe in-memory implementation of ports.QuotaStore.
type MemoryQuotaStore struct {
	mu     sync.Mutex
	counts map[string]int
}

// NewMemoryQuotaStore creates an empty MemoryQuotaStore.
func NewMemoryQuotaStore() *MemoryQuotaStore {
	return &MemoryQuotaStore{counts: make(map[string]int)}
}

// Consume atomically reserves n units for (subject, day) if within limit.
func (s *MemoryQuotaStore) Consume(_ context.Context, subject, day string, n, limit int) (int, bool, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	key := subject + "|" + day
	cur := s.counts[key]
	if cur+n > limit {
		rem := limit - cur
		if rem < 0 {
			rem = 0
		}
		return rem, false, nil
	}
	s.counts[key] = cur + n
	return limit - (cur + n), true, nil
}

// Release returns n previously consumed units for (subject, day).
func (s *MemoryQuotaStore) Release(_ context.Context, subject, day string, n int) error {
	s.mu.Lock()
	defer s.mu.Unlock()
	key := subject + "|" + day
	cur := s.counts[key] - n
	if cur <= 0 {
		delete(s.counts, key)
		return nil
	}
	s.counts[key] = cur
	return nil
}

type idemEntry struct {
	token     string // set while the key is locked
	rec       ports.IdempotencyRecord
	expiresAt time.Time
}

// MemoryIdempotencyStore is a thread-safe in-memory implementation of ports.IdempotencyStore.
type MemoryIdempotencyStore struct {
	mu    sync.Mutex
	items map[string]idemEntry
	now   func() time.Time
}

// NewMemoryIdempotencyStore creates an empty MemoryIdempotencyStore.
func NewMemoryIdempotencyStore() *MemoryIdempotencyStore {
	return &MemoryIdempotencyStore{
		items: make(map[string]idemEntry),
		now:   time.Now,
	}
}

// Acquire implements ports.IdempotencyStore.
func (s *MemoryIdempotencyStore) Acquire(_ context.Context, subject, key string, lockTTL time.Duration) (*ports.IdempotencyRecord, string, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	k := subject + "|" + key
	if e, ok := s.items[k]; ok && (e.expiresAt.IsZero() || !s.now().After(e.expiresAt)) {
		if e.token != "" {
			return nil, "", nil
		}
		return &ports.IdempotencyRecord{
			RequestHash: e.rec.RequestHash,
			Body:        append([]byte(nil), e.rec.Body...),
		}, "", nil
	}
	token := uuidv7.New().String()
	s.items[k] = idemEntry{token: token, expiresAt: s.now().Add(lockTTL)}
	return nil, token, nil
}

// Complete stores rec for (subject, key) with the given TTL.
func (s *MemoryIdempotencyStore) Complete(_ context.Context, subject, key string, rec ports.IdempotencyRecord, ttl time.Duration) error {
	s.mu.Lock()
	defer s.mu.Unlock()
	var exp time.Time
	if ttl > 0 {
		exp = s.now().Add(ttl)
	}
	s.items[subject+"|"+key] = idemEntry{
		rec: ports.IdempotencyRecord{
			RequestHash: rec.RequestHash,
			Body:        append([]byte(nil), rec.Body...),
		},
		expiresAt: exp,
	}
	return nil
}

// Release drops the lock on (subject, key) if token still owns it.
func (s *MemoryIdempotencyStore) Release(_ context.Context, subject, key, token string) error {
	s.mu.Lock()
	defer s.mu.Unlock()
	k := subject + "|" + key
	if e, ok := s.items[k]; ok && token != "" && e.token == token {
		delete(s.items, k)
	}
	return nil
}

var (
	reIBAN       = regexp.MustCompile(`(?i)\bIR[0-9]{24}\b`)
	reCardNumber = regexp.MustCompile(`\b[0-9]{4}[- ]?[0-9]{4}[- ]?[0-9]{4}[- ]?[0-9]{4}\b`)
	reIranPhone  = regexp.MustCompile(`(?:\+98|0098|0)9[0-9]{9}\b`)
	reLongDigits = regexp.MustCompile(`\b[0-9]{10,20}\b`)
)

// PIIScrubber removes card numbers, IBANs, phone numbers, and long account numbers
// before text leaves core-api (INV-2, FR-020).
type PIIScrubber struct{}

// NewPIIScrubber creates a PIIScrubber.
func NewPIIScrubber() *PIIScrubber { return &PIIScrubber{} }

// Scrub replaces sensitive identifiers with [REDACTED].
func (PIIScrubber) Scrub(text string) string {
	out := reIBAN.ReplaceAllString(text, "[REDACTED]")
	out = reCardNumber.ReplaceAllString(out, "[REDACTED]")
	out = reIranPhone.ReplaceAllString(out, "[REDACTED]")
	out = reLongDigits.ReplaceAllString(out, "[REDACTED]")
	return strings.TrimSpace(out)
}

// HMACContributorHasher computes keyed HMAC-SHA256 digests for anonymous feedback votes.
type HMACContributorHasher struct {
	key []byte
}

// NewHMACContributorHasher creates an HMACContributorHasher. If key is empty,
// a deterministic development fallback key is used.
func NewHMACContributorHasher(key string) *HMACContributorHasher {
	k := []byte(strings.TrimSpace(key))
	if len(k) == 0 {
		k = []byte("smartfinance-dev-feedback-hmac-key")
	}
	return &HMACContributorHasher{key: k}
}

// Sum returns HMAC-SHA256(key, id).
func (h *HMACContributorHasher) Sum(id string) []byte {
	mac := hmac.New(sha256.New, h.key)
	_, _ = mac.Write([]byte(id))
	return mac.Sum(nil)
}

// TaxonomyAdapter bridges ports.UnitOfWork to classify.TaxonomyVersions and
// classify.CategoryLookup. When uow is nil (e.g. DB-less test runs), it falls
// back to taxonomy version 1.
type TaxonomyAdapter struct {
	uow ports.UnitOfWork
}

// NewTaxonomyAdapter creates a TaxonomyAdapter.
func NewTaxonomyAdapter(uow ports.UnitOfWork) *TaxonomyAdapter {
	return &TaxonomyAdapter{uow: uow}
}

// LatestVersion returns the latest published taxonomy version.
func (a *TaxonomyAdapter) LatestVersion(ctx context.Context) (int, error) {
	if a.uow == nil {
		return 1, nil
	}
	v, err := a.uow.Factory().Taxonomy().GetLatestVersion(ctx)
	if errors.Is(err, postgres.ErrNotFound) {
		return 1, nil
	}
	if err != nil {
		return 0, err
	}
	return v.Version, nil
}

// Exists reports whether categoryID is an active category in taxonomyVersion.
func (a *TaxonomyAdapter) Exists(ctx context.Context, taxonomyVersion int, categoryID string) (bool, error) {
	if a.uow == nil {
		return categoryID != "", nil
	}
	cats, err := a.uow.Factory().Taxonomy().GetCategoriesByVersion(ctx, taxonomyVersion)
	if err != nil {
		return false, err
	}
	for _, c := range cats {
		if c.ID == categoryID && c.IsActive != 0 {
			return true, nil
		}
	}
	return false, nil
}

package entities

import (
	"time"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/uuidv7"
)

// AdminCredential stores an operator's login credentials, TOTP state, and permissions.
type AdminCredential struct {
	UserID             uuidv7.UUID
	Email              string
	PasswordHash       string
	MustChangePassword bool
	TOTPSeedEnc        []byte
	TOTPLastStep       int64
	Permissions        []string
	FailedCount        int
	LockedUntil        *time.Time
	CreatedAt          time.Time
	UpdatedAt          time.Time
}

// HasPermission reports whether the admin holds perm.
func (a *AdminCredential) HasPermission(perm string) bool {
	if a == nil {
		return false
	}
	for _, p := range a.Permissions {
		if p == perm || p == "*" {
			return true
		}
	}
	return false
}

// TemplateDraft represents an editable parser template draft in Parser Studio.
type TemplateDraft struct {
	ID             uuidv7.UUID
	BankID         string
	BaseTemplateID *string
	ProposalID     *uuidv7.UUID
	YAML           string
	Version        int
	LastTestJSON   []byte
	CreatedBy      *uuidv7.UUID
	UpdatedBy      *uuidv7.UUID
	CreatedAt      time.Time
	UpdatedAt      time.Time
	PublishedIn    *int
}

// TemplateProposal represents an AI-induced template proposal awaiting review.
type TemplateProposal struct {
	ID              uuidv7.UUID
	ClusterID       string
	BankID          string
	BaseTemplateID  *string
	CurrentPattern  *string
	ProposedPattern string
	ProposedYAML    string
	ClusterDevices  int
	ProvenanceJSON  []byte
	Status          string // open | drafted | rejected
	RejectReason    *string
	CreatedAt       time.Time
}

// TemplateParseStat records anonymous daily template match/fallback counts per device HMAC.
type TemplateParseStat struct {
	Day             time.Time
	BundleVersion   int
	TemplateID      string
	ContributorHMAC []byte
	Matched         int
	Fallback        int
}

// AdminTemplateSummary summarizes a template in the active bundle with 7-day k-anonymized stats.
type AdminTemplateSummary struct {
	TemplateID    string
	BankID        string
	BundleVersion int
	FixtureCount  int
	MatchRateBP   *int // nil when fewer than k=5 distinct devices reported in last 7 days
	OpenProposals int
	NeedsReview   bool
}

// AdminBundleSummary summarizes a published template bundle.
type AdminBundleSummary struct {
	Version         int
	TaxonomyVersion int
	KeyID           string
	SHA256          string
	PublishedAt     time.Time
}

const MaxDraftYAMLBytes = 2048

// DraftTestReport holds the result of validating a draft template.
type DraftTestReport struct {
	Valid              bool     `json:"valid"`
	Errors             []string `json:"errors,omitempty"`
	FixturesPassed     int      `json:"fixtures_passed"`
	FixturesFailed     int      `json:"fixtures_failed"`
	FailedFixtureIDs   []string `json:"failed_fixture_ids,omitempty"`
	ClusterSampleMatch int      `json:"cluster_sample_match"`
}

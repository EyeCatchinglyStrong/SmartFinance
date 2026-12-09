// Package search implements POST /v1/search/interpret (feature 007/008).
package search

import (
	"context"
	"errors"
	"fmt"
	"log/slog"
	"regexp"
	"strings"
	"unicode/utf8"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/exceptions"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports"
)

const (
	minQueryLen      = 2
	maxQueryLen      = 200
	defaultLimit     = 8
	promptVersionRef = "search.v1"
)

var reJalaliDate = regexp.MustCompile(`^1[3-4][0-9]{2}-[0-1][0-9]-[0-3][0-9]$`)

// ErrSearchUnavailable is returned when the AI knowledge service cannot answer.
var ErrSearchUnavailable = errors.New("semantic search unavailable")

// TaxonomyVersions reports the active taxonomy version.
type TaxonomyVersions interface {
	LatestVersion(ctx context.Context) (int, error)
}

// InterpretRequest matches openapi InterpretRequest.
type InterpretRequest struct {
	Query           string `json:"query"`
	Locale          string `json:"locale"`
	TodayJalali     string `json:"today_jalali"`
	TaxonomyVersion int    `json:"taxonomy_version"`
}

// InterpretMerchant matches openapi InterpretResponse.filter.merchants items.
type InterpretMerchant struct {
	MerchantKey   string  `json:"merchant_key"`
	DisplayNameFA string  `json:"display_name_fa"`
	Score         float64 `json:"score"`
	// CategoryID is the catalog's category for this merchant. Feature 022 labels a
	// transaction with it, so it must come from the merchant match itself and not from
	// Filter.CategoryIDs, which answers a different question (category phrases).
	CategoryID string `json:"category_id,omitempty"`
}

// InterpretFilter matches openapi InterpretResponse.filter.
type InterpretFilter struct {
	CategoryIDs    []string            `json:"category_ids"`
	Merchants      []InterpretMerchant `json:"merchants"`
	Direction      string              `json:"direction"`
	JalaliFrom     string              `json:"jalali_from,omitempty"`
	JalaliTo       string              `json:"jalali_to,omitempty"`
	AmountMinMinor string              `json:"amount_min_minor,omitempty"`
	AmountMaxMinor string              `json:"amount_max_minor,omitempty"`
	TextTerms      []string            `json:"text_terms"`
}

// InterpretResponse matches openapi InterpretResponse.
type InterpretResponse struct {
	Filter        InterpretFilter `json:"filter"`
	ExplanationFA string          `json:"explanation_fa"`
	Confidence    float64         `json:"confidence"`
	ModelID       string          `json:"model_id,omitempty"`
	PromptVersion string          `json:"prompt_version,omitempty"`
}

// InterpretUseCase turns a natural-language ledger query into a structured filter
// by scrubbing the query and delegating semantic matching to ports.AIKnowledge.
type InterpretUseCase struct {
	ai       ports.AIKnowledge
	scrub    ports.Scrubber
	taxonomy TaxonomyVersions
	log      *slog.Logger
}

// NewInterpretUseCase builds an InterpretUseCase.
func NewInterpretUseCase(ai ports.AIKnowledge, scrub ports.Scrubber, taxonomy TaxonomyVersions, log *slog.Logger) *InterpretUseCase {
	if log == nil {
		log = slog.New(slog.DiscardHandler)
	}
	return &InterpretUseCase{ai: ai, scrub: scrub, taxonomy: taxonomy, log: log}
}

// Execute validates and scrubs req, calls AIKnowledge.SemanticSearch, and formats
// an InterpretResponse per openapi.yaml.
func (u *InterpretUseCase) Execute(ctx context.Context, req InterpretRequest) (*InterpretResponse, error) {
	if err := validate(req); err != nil {
		return nil, err
	}
	if u.taxonomy != nil {
		latest, err := u.taxonomy.LatestVersion(ctx)
		if err != nil {
			return nil, fmt.Errorf("read taxonomy version: %w", err)
		}
		if req.TaxonomyVersion != latest {
			return nil, exceptions.NewValidationError("unsupported taxonomy_version",
				exceptions.InvalidParam{Name: "taxonomy_version", Reason: fmt.Sprintf("must match active taxonomy version %d", latest)})
		}
	}
	if u.ai == nil {
		return nil, ErrSearchUnavailable
	}

	cleaned := strings.TrimSpace(req.Query)
	if u.scrub != nil {
		cleaned = u.scrub.Scrub(cleaned)
	}

	res, err := u.ai.SemanticSearch(ctx, cleaned, defaultLimit, req.TaxonomyVersion)
	if err != nil {
		u.log.Warn("semantic search failed", slog.String("err", err.Error()))
		return nil, ErrSearchUnavailable
	}

	catIDs := make([]string, 0, len(res.Categories))
	topScore := 0
	for _, c := range res.Categories {
		catIDs = append(catIDs, c.CategoryID)
		if c.ScorePermille > topScore {
			topScore = c.ScorePermille
		}
	}
	merchants := make([]InterpretMerchant, 0, len(res.Merchants))
	for _, m := range res.Merchants {
		merchants = append(merchants, InterpretMerchant{
			MerchantKey:   m.MerchantKey,
			DisplayNameFA: m.Text,
			Score:         float64(m.ScorePermille) / 1000.0,
			CategoryID:    m.CategoryID,
		})
		if m.ScorePermille > topScore {
			topScore = m.ScorePermille
		}
	}

	terms := strings.Fields(cleaned)
	if terms == nil {
		terms = []string{}
	}

	conf := float64(topScore) / 1000.0
	if conf < 0 {
		conf = 0
	} else if conf > 1 {
		conf = 1
	}

	explanation := fmt.Sprintf("نتایج جستجو برای «%s»", cleaned)
	return &InterpretResponse{
		Filter: InterpretFilter{
			CategoryIDs: catIDs,
			Merchants:   merchants,
			Direction:   "",
			TextTerms:   terms,
		},
		ExplanationFA: explanation,
		Confidence:    conf,
		ModelID:       res.ModelID,
		PromptVersion: promptVersionRef,
	}, nil
}

func validate(req InterpretRequest) error {
	var bad []exceptions.InvalidParam
	q := strings.TrimSpace(req.Query)
	qLen := utf8.RuneCountInString(q)
	if qLen < minQueryLen || qLen > maxQueryLen {
		bad = append(bad, exceptions.InvalidParam{Name: "query", Reason: "must be between 2 and 200 characters"})
	}
	if req.Locale != "fa" && req.Locale != "en" {
		bad = append(bad, exceptions.InvalidParam{Name: "locale", Reason: "must be fa or en"})
	}
	if !reJalaliDate.MatchString(req.TodayJalali) {
		bad = append(bad, exceptions.InvalidParam{Name: "today_jalali", Reason: "must match YYYY-MM-DD Jalali format"})
	}
	if req.TaxonomyVersion < 1 {
		bad = append(bad, exceptions.InvalidParam{Name: "taxonomy_version", Reason: "must be >= 1"})
	}
	if len(bad) > 0 {
		return exceptions.NewValidationError("invalid search interpret request", bad...)
	}
	return nil
}

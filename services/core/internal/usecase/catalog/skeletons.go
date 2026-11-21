package catalog

import (
	"context"
	"crypto/hmac"
	"crypto/sha256"
	"errors"
	"fmt"
	"regexp"
	"strings"
	"sync"
	"time"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/entities"
	portpg "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports/postgres"
)

const MaxSkeletonsPerDayPerDevice = 20

var (
	ErrValidation    = errors.New("invalid telemetry payload")
	ErrRateLimited   = errors.New("daily skeleton quota exceeded")
	ErrConflict      = errors.New("duplicate parse stats for day")
	ErrAIUnavailable = errors.New("ai service unavailable")
)

var (
	digitRunRe      = regexp.MustCompile(`[0-9۰-۹٠-٩]{2,}`)
	ibanShapeRe     = regexp.MustCompile(`(?i)\bIR[0-9]{10,24}\b`)
	placeholderRe   = regexp.MustCompile(`\{([a-zA-Z0-9_]+)\}`)
	allowedPlacehld = map[string]struct{}{
		"amount":   {},
		"balance":  {},
		"date":     {},
		"time":     {},
		"card":     {},
		"account":  {},
		"merchant": {},
		"bank":     {},
	}
)

// SkeletonItem represents one anonymized SMS skeleton submitted by a consented device.
type SkeletonItem struct {
	BankID        string `json:"bank_id"`
	SkeletonText  string `json:"skeleton_text"`
	BundleVersion int    `json:"bundle_version"`
}

// ParseStatItem represents daily match/fallback counts for a template.
type ParseStatItem struct {
	TemplateID string `json:"template_id"`
	Matched    int    `json:"matched"`
	Fallback   int    `json:"fallback"`
}

// AISkeletonForwarder forwards scrubbed skeletons to the AI induction service.
type AISkeletonForwarder interface {
	SubmitSkeletons(ctx context.Context, contributorHMAC []byte, items []SkeletonItem) error
}

// TelemetryService handles /v1/catalog/skeletons and /v1/catalog/parse-stats.
type TelemetryService struct {
	repo    portpg.AdminRepository
	ai      AISkeletonForwarder
	hmacKey []byte
	now     func() time.Time

	quotaMu sync.Mutex
	daily   map[string]int // key: deviceID + "|" + YYYY-MM-DD
}

func NewTelemetryService(repo portpg.AdminRepository, ai AISkeletonForwarder, hmacKey []byte, now func() time.Time) *TelemetryService {
	if now == nil {
		now = time.Now
	}
	return &TelemetryService{
		repo:    repo,
		ai:      ai,
		hmacKey: append([]byte(nil), hmacKey...),
		now:     now,
		daily:   make(map[string]int),
	}
}

// ScrubSkeleton checks whether skeleton text passes the core PII gate (no digit runs, no IBANs, only allowed placeholders).
func ScrubSkeleton(text string) bool {
	t := strings.TrimSpace(text)
	if t == "" || len(t) > 512 {
		return false
	}
	if digitRunRe.MatchString(t) || ibanShapeRe.MatchString(t) {
		return false
	}
	for _, m := range placeholderRe.FindAllStringSubmatch(t, -1) {
		if len(m) == 2 {
			if _, ok := allowedPlacehld[m[1]]; !ok {
				return false
			}
		}
	}
	return true
}

func (s *TelemetryService) contributorHMAC(deviceID string) []byte {
	mac := hmac.New(sha256.New, s.hmacKey)
	_, _ = mac.Write([]byte(deviceID))
	return mac.Sum(nil)
}

func (s *TelemetryService) SubmitSkeletons(ctx context.Context, deviceID string, items []SkeletonItem) (accepted int, dropped int, err error) {
	if strings.TrimSpace(deviceID) == "" || len(items) == 0 || len(items) > MaxSkeletonsPerDayPerDevice {
		return 0, 0, fmt.Errorf("%w: items must be between 1 and %d", ErrValidation, MaxSkeletonsPerDayPerDevice)
	}
	today := s.now().UTC().Format("2006-01-02")
	qKey := deviceID + "|" + today

	s.quotaMu.Lock()
	used := s.daily[qKey]
	if used+len(items) > MaxSkeletonsPerDayPerDevice {
		s.quotaMu.Unlock()
		return 0, 0, ErrRateLimited
	}
	s.quotaMu.Unlock()

	clean := make([]SkeletonItem, 0, len(items))
	for _, it := range items {
		if strings.TrimSpace(it.BankID) == "" || !ScrubSkeleton(it.SkeletonText) {
			dropped++
			continue
		}
		clean = append(clean, it)
	}

	if s.ai == nil {
		return 0, dropped, ErrAIUnavailable
	}
	if len(clean) > 0 {
		if err := s.ai.SubmitSkeletons(ctx, s.contributorHMAC(deviceID), clean); err != nil {
			return 0, dropped, fmt.Errorf("%w: %v", ErrAIUnavailable, err)
		}
	}

	s.quotaMu.Lock()
	s.daily[qKey] += len(items)
	s.quotaMu.Unlock()

	return len(clean), dropped, nil
}

func (s *TelemetryService) SubmitParseStats(ctx context.Context, deviceID string, day time.Time, bundleVersion int, stats []ParseStatItem) error {
	if strings.TrimSpace(deviceID) == "" || bundleVersion <= 0 || len(stats) == 0 {
		return ErrValidation
	}
	today := s.now().UTC().Truncate(24 * time.Hour)
	targetDay := day.UTC().Truncate(24 * time.Hour)
	if targetDay.After(today) {
		return fmt.Errorf("%w: day cannot be in the future", ErrValidation)
	}
	hmacBytes := s.contributorHMAC(deviceID)
	for _, st := range stats {
		if strings.TrimSpace(st.TemplateID) == "" || st.Matched < 0 || st.Fallback < 0 {
			return ErrValidation
		}
		err := s.repo.InsertParseStat(ctx, &entities.TemplateParseStat{
			Day:             targetDay,
			BundleVersion:   bundleVersion,
			TemplateID:      st.TemplateID,
			ContributorHMAC: hmacBytes,
			Matched:         st.Matched,
			Fallback:        st.Fallback,
		})
		if errors.Is(err, portpg.ErrConflict) {
			return ErrConflict
		}
		if err != nil {
			return err
		}
	}
	return nil
}

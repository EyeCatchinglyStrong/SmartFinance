package classify

import (
	"context"
	"crypto/sha256"
	"encoding/base64"
	"encoding/hex"
	"encoding/json"
	"errors"
	"fmt"
	"log/slog"
	"strconv"
	"strings"
	"time"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/exceptions"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports"
)

// Dictionary constants (FR-024).
const (
	// DictionaryPageSize is the most entries one page of the dictionary carries.
	DictionaryPageSize = 500
	// dictionaryCacheTTL is a safety net: invalidation on dictionary.updated is
	// what normally refreshes the cache.
	dictionaryCacheTTL = time.Hour
	dictionaryGenKey   = "dict:v1:gen"
)

// ErrDictionaryUnavailable means the AI service could not supply the delta
// (down, timeout, circuit open). The controller answers 503.
var ErrDictionaryUnavailable = errors.New("merchant dictionary unavailable")

// DictionaryCache is the slice of Redis the dictionary needs. The KVStore in
// infrastructure/cache satisfies it.
type DictionaryCache interface {
	Get(ctx context.Context, key string) ([]byte, bool, error)
	Set(ctx context.Context, key string, value []byte, ttl time.Duration) error
	Del(ctx context.Context, keys ...string) error
}

// DictionaryEntry is one entry of the openapi DictionaryDelta.
type DictionaryEntry struct {
	MerchantKey string `json:"merchant_key"`
	CategoryID  string `json:"category_id"`
	Removed     bool   `json:"removed,omitempty"`
}

// DictionaryPage is the openapi DictionaryDelta.
type DictionaryPage struct {
	DictionaryVersion int64             `json:"dictionary_version"`
	NextPageToken     *string           `json:"next_page_token"`
	Entries           []DictionaryEntry `json:"entries"`
}

// DictionaryResult is what GET /v1/catalog/merchant-dictionary sends. When
// NotModified is true the body is empty and the answer is 304.
type DictionaryResult struct {
	Body        []byte
	ETag        string
	NotModified bool
}

// cachedDelta is the AI service's answer as stored in the cache.
type cachedDelta struct {
	Version int64             `json:"v"`
	Entries []DictionaryEntry `json:"e"`
}

// Dictionary serves the merchant dictionary delta to devices. It asks the AI
// service once per (dictionary generation, taxonomy version, since) and pages
// the answer itself, so a device walking 10 pages costs one gRPC call.
type Dictionary struct {
	ai       ports.AIKnowledge
	cache    DictionaryCache
	taxonomy TaxonomyVersions
	log      *slog.Logger
}

// NewDictionary builds the use case. A nil logger discards logs.
func NewDictionary(ai ports.AIKnowledge, cache DictionaryCache, taxonomy TaxonomyVersions, log *slog.Logger) *Dictionary {
	if log == nil {
		log = slog.New(slog.DiscardHandler)
	}
	return &Dictionary{ai: ai, cache: cache, taxonomy: taxonomy, log: log}
}

// Get returns one page of the delta since the given dictionary version.
// pageToken is empty for the first page. ifNoneMatch is the request's
// If-None-Match header, if any.
func (d *Dictionary) Get(ctx context.Context, since int64, pageToken, ifNoneMatch string) (*DictionaryResult, error) {
	if since < 0 {
		return nil, exceptions.NewValidationError("invalid dictionary request",
			exceptions.InvalidParam{Name: "since", Reason: "must be 0 or more"})
	}
	offset, tokenVersion, err := parsePageToken(pageToken)
	if err != nil {
		return nil, err
	}

	delta, err := d.delta(ctx, since)
	if err != nil {
		return nil, err
	}
	if pageToken != "" && tokenVersion != delta.Version {
		return nil, exceptions.NewConflictError("the dictionary changed while paging; start again from the first page")
	}
	if offset > len(delta.Entries) {
		return nil, exceptions.NewValidationError("invalid dictionary request",
			exceptions.InvalidParam{Name: "page_token", Reason: "does not match this dictionary"})
	}

	end := min(offset+DictionaryPageSize, len(delta.Entries))
	page := DictionaryPage{DictionaryVersion: delta.Version, Entries: delta.Entries[offset:end]}
	if page.Entries == nil {
		page.Entries = []DictionaryEntry{}
	}
	if end < len(delta.Entries) {
		next := makePageToken(end, delta.Version)
		page.NextPageToken = &next
	}
	body, err := json.Marshal(page)
	if err != nil {
		return nil, fmt.Errorf("encode dictionary page: %w", err)
	}
	sum := sha256.Sum256(body)
	etag := `"` + hex.EncodeToString(sum[:8]) + `"`
	if etagMatches(ifNoneMatch, etag) {
		return &DictionaryResult{ETag: etag, NotModified: true}, nil
	}
	return &DictionaryResult{Body: body, ETag: etag}, nil
}

// Invalidate drops every cached delta. It runs when the AI service announces
// dictionary.updated. Cached entries are not listed and deleted; the cache key
// carries a generation that changes here, and old keys expire by TTL.
func (d *Dictionary) Invalidate(ctx context.Context) error {
	gen := strconv.FormatInt(time.Now().UnixNano(), 36)
	if err := d.cache.Set(ctx, dictionaryGenKey, []byte(gen), 0); err != nil {
		return fmt.Errorf("invalidate dictionary cache: %w", err)
	}
	return nil
}

func (d *Dictionary) delta(ctx context.Context, since int64) (*cachedDelta, error) {
	tax, err := d.taxonomy.LatestVersion(ctx)
	if err != nil {
		return nil, fmt.Errorf("read taxonomy version: %w", err)
	}
	gen := "0"
	if b, ok, err := d.cache.Get(ctx, dictionaryGenKey); err != nil {
		d.log.Warn("dictionary cache unreadable", "error", err)
	} else if ok {
		gen = string(b)
	}
	key := fmt.Sprintf("dict:v1:%s:%d:%d", gen, tax, since)

	if b, ok, err := d.cache.Get(ctx, key); err != nil {
		d.log.Warn("dictionary cache unreadable", "error", err)
	} else if ok {
		var c cachedDelta
		if json.Unmarshal(b, &c) == nil {
			return &c, nil
		}
	}

	resp, err := d.ai.DictionaryDelta(ctx, since, tax)
	if err != nil {
		d.log.Warn("dictionary delta unavailable", "error", err, "since", since)
		return nil, fmt.Errorf("%w: %v", ErrDictionaryUnavailable, err)
	}
	c := cachedDelta{Version: resp.CurrentVersion, Entries: make([]DictionaryEntry, len(resp.Entries))}
	for i, e := range resp.Entries {
		c.Entries[i] = DictionaryEntry{MerchantKey: e.MerchantKey, CategoryID: e.CategoryID, Removed: e.Deleted}
	}
	if b, err := json.Marshal(c); err == nil {
		if err := d.cache.Set(ctx, key, b, dictionaryCacheTTL); err != nil {
			d.log.Warn("dictionary cache write failed", "error", err)
		}
	}
	return &c, nil
}

// A page token is "offset.version" in base64url. It is not secret: it only
// says where to resume and which dictionary version it was cut from.
func makePageToken(offset int, version int64) string {
	return base64.RawURLEncoding.EncodeToString([]byte(fmt.Sprintf("%d.%d", offset, version)))
}

func parsePageToken(token string) (offset int, version int64, err error) {
	if token == "" {
		return 0, 0, nil
	}
	bad := exceptions.NewValidationError("invalid dictionary request",
		exceptions.InvalidParam{Name: "page_token", Reason: "not a token from this endpoint"})
	raw, decErr := base64.RawURLEncoding.DecodeString(token)
	if decErr != nil {
		return 0, 0, bad
	}
	offStr, verStr, ok := strings.Cut(string(raw), ".")
	if !ok {
		return 0, 0, bad
	}
	off, offErr := strconv.Atoi(offStr)
	ver, verErr := strconv.ParseInt(verStr, 10, 64)
	if offErr != nil || verErr != nil || off < 0 || ver < 0 {
		return 0, 0, bad
	}
	return off, ver, nil
}

// etagMatches implements If-None-Match for GET: a list of tags, weak
// validators compare equal to strong ones, "*" matches anything.
func etagMatches(header, etag string) bool {
	for _, t := range strings.Split(header, ",") {
		t = strings.TrimPrefix(strings.TrimSpace(t), "W/")
		if t == "*" || t == etag {
			return true
		}
	}
	return false
}

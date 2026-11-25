package classify

import (
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"testing"
	"time"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/exceptions"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports"
)

type fakeKnowledge struct {
	delta *ports.DictionaryDelta
	err   error
	calls []int64 // since versions requested
}

func (f *fakeKnowledge) DictionaryDelta(_ context.Context, since int64, _ int) (*ports.DictionaryDelta, error) {
	f.calls = append(f.calls, since)
	if f.err != nil {
		return nil, f.err
	}
	return f.delta, nil
}

func (f *fakeKnowledge) SemanticSearch(context.Context, string, int, int) (*ports.SemanticSearchResult, error) {
	return nil, errors.New("not used")
}

type mapCache struct {
	m   map[string][]byte
	del int
}

func newMapCache() *mapCache { return &mapCache{m: map[string][]byte{}} }

func (c *mapCache) Get(_ context.Context, k string) ([]byte, bool, error) {
	v, ok := c.m[k]
	return v, ok, nil
}

func (c *mapCache) Set(_ context.Context, k string, v []byte, _ time.Duration) error {
	c.m[k] = v
	return nil
}

func (c *mapCache) Del(_ context.Context, keys ...string) error {
	for _, k := range keys {
		delete(c.m, k)
		c.del++
	}
	return nil
}

type fixedTaxonomy int

func (f fixedTaxonomy) LatestVersion(context.Context) (int, error) { return int(f), nil }

func entries(n int) []ports.DictionaryEntry {
	out := make([]ports.DictionaryEntry, n)
	for i := range out {
		out[i] = ports.DictionaryEntry{MerchantKey: fmt.Sprintf("merchant-%04d", i), CategoryID: "food.groceries", Version: 5}
	}
	return out
}

func newDict(f *fakeKnowledge) (*Dictionary, *mapCache) {
	c := newMapCache()
	return NewDictionary(f, c, fixedTaxonomy(1), nil), c
}

func decodePage(t *testing.T, body []byte) DictionaryPage {
	t.Helper()
	var p DictionaryPage
	if err := json.Unmarshal(body, &p); err != nil {
		t.Fatalf("decode %s: %v", body, err)
	}
	return p
}

func TestDictionaryMapsEntriesAndVersion(t *testing.T) {
	f := &fakeKnowledge{delta: &ports.DictionaryDelta{CurrentVersion: 5, Entries: []ports.DictionaryEntry{
		{MerchantKey: "snapp", CategoryID: "transport.taxi", Version: 5},
		{MerchantKey: "old", Version: 5, Deleted: true},
	}}}
	d, _ := newDict(f)

	res, err := d.Get(context.Background(), 2, "", "")
	if err != nil {
		t.Fatalf("Get: %v", err)
	}
	if f.calls[0] != 2 {
		t.Errorf("since passed to AI = %d", f.calls[0])
	}
	p := decodePage(t, res.Body)
	if p.DictionaryVersion != 5 || p.NextPageToken != nil || len(p.Entries) != 2 {
		t.Fatalf("page = %+v", p)
	}
	if p.Entries[0].MerchantKey != "snapp" || p.Entries[0].CategoryID != "transport.taxi" || p.Entries[0].Removed {
		t.Errorf("entry 0 = %+v", p.Entries[0])
	}
	if !p.Entries[1].Removed {
		t.Errorf("entry 1 = %+v, want removed", p.Entries[1])
	}
	if res.ETag == "" || res.NotModified {
		t.Errorf("etag = %q, notModified = %v", res.ETag, res.NotModified)
	}
}

func TestDictionaryEmptyDeltaEncodesEmptyArray(t *testing.T) {
	d, _ := newDict(&fakeKnowledge{delta: &ports.DictionaryDelta{CurrentVersion: 5}})
	res, err := d.Get(context.Background(), 5, "", "")
	if err != nil {
		t.Fatalf("Get: %v", err)
	}
	var raw map[string]json.RawMessage
	_ = json.Unmarshal(res.Body, &raw)
	if string(raw["entries"]) != "[]" {
		t.Errorf("entries = %s, want []", raw["entries"])
	}
}

func TestDictionaryCachesPerSinceVersion(t *testing.T) {
	f := &fakeKnowledge{delta: &ports.DictionaryDelta{CurrentVersion: 5, Entries: entries(3)}}
	d, _ := newDict(f)
	ctx := context.Background()

	for i := 0; i < 3; i++ {
		if _, err := d.Get(ctx, 2, "", ""); err != nil {
			t.Fatalf("Get: %v", err)
		}
	}
	if len(f.calls) != 1 {
		t.Fatalf("AI calls = %v, want one for the same since", f.calls)
	}
	if _, err := d.Get(ctx, 3, "", ""); err != nil {
		t.Fatalf("Get: %v", err)
	}
	if len(f.calls) != 2 {
		t.Errorf("AI calls = %v, want a second for another since", f.calls)
	}
}

func TestDictionaryInvalidateForcesRefetch(t *testing.T) {
	f := &fakeKnowledge{delta: &ports.DictionaryDelta{CurrentVersion: 5, Entries: entries(1)}}
	d, _ := newDict(f)
	ctx := context.Background()

	_, _ = d.Get(ctx, 2, "", "")
	f.delta = &ports.DictionaryDelta{CurrentVersion: 6, Entries: entries(2)}
	if err := d.Invalidate(ctx); err != nil {
		t.Fatalf("Invalidate: %v", err)
	}
	res, err := d.Get(ctx, 2, "", "")
	if err != nil {
		t.Fatalf("Get: %v", err)
	}
	if len(f.calls) != 2 {
		t.Fatalf("AI calls = %v, want a refetch after invalidation", f.calls)
	}
	if p := decodePage(t, res.Body); p.DictionaryVersion != 6 || len(p.Entries) != 2 {
		t.Errorf("page = %+v", p)
	}
}

func TestDictionaryPagesLargeDeltaFromOneAICall(t *testing.T) {
	f := &fakeKnowledge{delta: &ports.DictionaryDelta{CurrentVersion: 5, Entries: entries(1200)}}
	d, _ := newDict(f)
	ctx := context.Background()

	var seen []string
	token := ""
	pages := 0
	for {
		res, err := d.Get(ctx, 0, token, "")
		if err != nil {
			t.Fatalf("page %d: %v", pages, err)
		}
		p := decodePage(t, res.Body)
		pages++
		if len(p.Entries) > DictionaryPageSize {
			t.Fatalf("page %d has %d entries", pages, len(p.Entries))
		}
		for _, e := range p.Entries {
			seen = append(seen, e.MerchantKey)
		}
		if p.NextPageToken == nil {
			break
		}
		token = *p.NextPageToken
	}
	if pages != 3 || len(seen) != 1200 || seen[0] != "merchant-0000" || seen[1199] != "merchant-1199" {
		t.Errorf("pages = %d, entries = %d", pages, len(seen))
	}
	if len(f.calls) != 1 {
		t.Errorf("AI calls = %v, want one for the whole walk", f.calls)
	}
}

func TestDictionaryPageTokenFromOlderVersionConflicts(t *testing.T) {
	f := &fakeKnowledge{delta: &ports.DictionaryDelta{CurrentVersion: 5, Entries: entries(600)}}
	d, _ := newDict(f)
	ctx := context.Background()

	first, _ := d.Get(ctx, 0, "", "")
	token := *decodePage(t, first.Body).NextPageToken

	f.delta = &ports.DictionaryDelta{CurrentVersion: 6, Entries: entries(600)}
	_ = d.Invalidate(ctx)
	_, err := d.Get(ctx, 0, token, "")
	var conflict *exceptions.ConflictError
	if !errors.As(err, &conflict) {
		t.Fatalf("err = %v, want a conflict so the device restarts from the first page", err)
	}
}

func TestDictionaryRejectsBadInput(t *testing.T) {
	d, _ := newDict(&fakeKnowledge{delta: &ports.DictionaryDelta{CurrentVersion: 5}})
	for name, call := range map[string]func() error{
		"negative since": func() error { _, err := d.Get(context.Background(), -1, "", ""); return err },
		"garbage token":  func() error { _, err := d.Get(context.Background(), 0, "!!!", ""); return err },
	} {
		var v *exceptions.ValidationError
		if err := call(); !errors.As(err, &v) {
			t.Errorf("%s: err = %v, want a validation error", name, err)
		}
	}
}

func TestDictionaryAIFailureIsUnavailableAndNotCached(t *testing.T) {
	f := &fakeKnowledge{err: errors.New("circuit open")}
	d, c := newDict(f)
	_, err := d.Get(context.Background(), 0, "", "")
	if !errors.Is(err, ErrDictionaryUnavailable) {
		t.Fatalf("err = %v, want ErrDictionaryUnavailable", err)
	}
	for k := range c.m {
		if k != dictionaryGenKey {
			t.Errorf("cached %q after a failed call", k)
		}
	}
	f.err = nil
	f.delta = &ports.DictionaryDelta{CurrentVersion: 1}
	if _, err := d.Get(context.Background(), 0, "", ""); err != nil {
		t.Errorf("retry after recovery: %v", err)
	}
}

func TestDictionaryETagMatchIsNotModified(t *testing.T) {
	d, _ := newDict(&fakeKnowledge{delta: &ports.DictionaryDelta{CurrentVersion: 5, Entries: entries(2)}})
	ctx := context.Background()
	first, _ := d.Get(ctx, 0, "", "")

	again, err := d.Get(ctx, 0, "", first.ETag)
	if err != nil || !again.NotModified || again.ETag != first.ETag {
		t.Fatalf("res = %+v, err = %v", again, err)
	}
	weak, _ := d.Get(ctx, 0, "", "W/"+first.ETag)
	if !weak.NotModified {
		t.Error("a weak validator for the same tag should match")
	}
	other, _ := d.Get(ctx, 0, "", `"nope"`)
	if other.NotModified {
		t.Error("a different tag must not match")
	}
}

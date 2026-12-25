package search_test

import (
	"context"
	"errors"
	"testing"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/exceptions"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/usecase/search"
)

type fakeAI struct {
	res      *ports.SemanticSearchResult
	err      error
	gotQuery string
}

func (f *fakeAI) DictionaryDelta(context.Context, int64, int) (*ports.DictionaryDelta, error) {
	return nil, nil
}

func (f *fakeAI) SemanticSearch(_ context.Context, query string, _, _ int) (*ports.SemanticSearchResult, error) {
	f.gotQuery = query
	return f.res, f.err
}

type fakeScrubber struct{}

func (fakeScrubber) Scrub(s string) string { return "scrubbed:" + s }

type fakeTax struct{ v int }

func (f fakeTax) LatestVersion(context.Context) (int, error) { return f.v, nil }

func TestInterpretUseCase_Success(t *testing.T) {
	ai := &fakeAI{
		res: &ports.SemanticSearchResult{
			ModelID:    "e5-small-v1",
			Categories: []ports.CategoryMatch{{CategoryID: "food.cafe", ScorePermille: 860}},
			Merchants:  []ports.MerchantMatch{{MerchantKey: "lamiz", Text: "کافه لمیز", CategoryID: "food.cafe", ScorePermille: 820}},
		},
	}
	uc := search.NewInterpretUseCase(ai, fakeScrubber{}, fakeTax{v: 1}, nil)
	resp, err := uc.Execute(context.Background(), search.InterpretRequest{
		Query:           "قهوه",
		Locale:          "fa",
		TodayJalali:     "1405-08-15",
		TaxonomyVersion: 1,
	})
	if err != nil {
		t.Fatalf("unexpected error: %v", err)
	}
	if ai.gotQuery != "scrubbed:قهوه" {
		t.Fatalf("expected scrubbed query, got %q", ai.gotQuery)
	}
	if len(resp.Filter.CategoryIDs) != 1 || resp.Filter.CategoryIDs[0] != "food.cafe" {
		t.Fatalf("unexpected categories: %+v", resp.Filter.CategoryIDs)
	}
	if resp.ModelID != "e5-small-v1" || resp.Confidence != 0.86 {
		t.Fatalf("unexpected provenance: %+v", resp)
	}
	// Feature 022 labels a transaction with the resolved merchant, so the merchant's own
	// category has to survive the mapping instead of being inferred from CategoryIDs.
	if len(resp.Filter.Merchants) != 1 {
		t.Fatalf("expected one merchant, got %+v", resp.Filter.Merchants)
	}
	m := resp.Filter.Merchants[0]
	if m.MerchantKey != "lamiz" || m.DisplayNameFA != "کافه لمیز" || m.CategoryID != "food.cafe" {
		t.Fatalf("unexpected merchant mapping: %+v", m)
	}
}

func TestInterpretUseCase_ValidationAndUnavailable(t *testing.T) {
	uc := search.NewInterpretUseCase(&fakeAI{err: errors.New("down")}, nil, fakeTax{v: 1}, nil)

	_, err := uc.Execute(context.Background(), search.InterpretRequest{
		Query:           "x",
		Locale:          "de",
		TodayJalali:     "bad",
		TaxonomyVersion: 0,
	})
	var valErr *exceptions.ValidationError
	if !errors.As(err, &valErr) {
		t.Fatalf("expected ValidationError, got %T %v", err, err)
	}

	_, err = uc.Execute(context.Background(), search.InterpretRequest{
		Query:           "کافه",
		Locale:          "fa",
		TodayJalali:     "1405-08-15",
		TaxonomyVersion: 1,
	})
	if !errors.Is(err, search.ErrSearchUnavailable) {
		t.Fatalf("expected ErrSearchUnavailable, got %v", err)
	}
}

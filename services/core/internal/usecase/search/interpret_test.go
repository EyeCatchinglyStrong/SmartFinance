package search_test

import (
	"context"
	"encoding/json"
	"errors"
	"reflect"
	"strings"
	"testing"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/exceptions"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports"
	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/usecase/search"
)

type fakeAI struct {
	res *ports.LedgerInterpretation
	err error
	got ports.LedgerQuery
}

func (f *fakeAI) InterpretLedgerQuery(_ context.Context, q ports.LedgerQuery) (*ports.LedgerInterpretation, error) {
	f.got = q
	return f.res, f.err
}

type fakeScrubber struct{}

func (fakeScrubber) Scrub(s string) string { return "scrubbed:" + s }

type fakeTax struct{ v int }

func (f fakeTax) LatestVersion(context.Context) (int, error) { return f.v, nil }

func request(query string) search.InterpretRequest {
	return search.InterpretRequest{Query: query, Locale: "fa", TodayJalali: "1405-08-15", TaxonomyVersion: 1}
}

func TestInterpretReturnsTheWholeFilter(t *testing.T) {
	ai := &fakeAI{res: &ports.LedgerInterpretation{
		CategoryIDs:        []string{"food.cafe"},
		Merchants:          []ports.MerchantMatch{{MerchantKey: "lamiz", Text: "کافه لمیز", CategoryID: "food.cafe", ScorePermille: 820}},
		Direction:          "debit",
		JalaliFrom:         "1405-07-01",
		JalaliTo:           "1405-07-30",
		AmountMinMinor:     2_000_000,
		AmountMaxMinor:     90_000_000,
		TextTerms:          []string{"شیدا"},
		ExplanationFA:      "کافه و کافی‌شاپ، مهر ۱۴۰۵",
		ConfidencePermille: 900,
		ModelID:            "gpt-5.4-mini",
		PromptVersion:      "search@1.0.0",
	}}
	uc := search.NewInterpretUseCase(ai, fakeScrubber{}, fakeTax{v: 1}, nil)

	got, err := uc.Execute(context.Background(), request(" قهوه‌های ماه پیش "))
	if err != nil {
		t.Fatalf("Execute: %v", err)
	}
	// The device's day decides what "last month" means, so it has to reach the AI service.
	wantQuery := ports.LedgerQuery{Text: "scrubbed:قهوه‌های ماه پیش", Locale: "fa", TodayJalali: "1405-08-15", TaxonomyVersion: 1}
	if ai.got != wantQuery {
		t.Errorf("sent %+v, want %+v", ai.got, wantQuery)
	}
	want := &search.InterpretResponse{
		Filter: search.InterpretFilter{
			CategoryIDs: []string{"food.cafe"},
			// Feature 022 labels a transaction with the merchant's own category.
			Merchants:      []search.InterpretMerchant{{MerchantKey: "lamiz", DisplayNameFA: "کافه لمیز", Score: 0.82, CategoryID: "food.cafe"}},
			Direction:      "debit",
			JalaliFrom:     "1405-07-01",
			JalaliTo:       "1405-07-30",
			AmountMinMinor: "2000000",
			AmountMaxMinor: "90000000",
			TextTerms:      []string{"شیدا"},
		},
		ExplanationFA: "کافه و کافی‌شاپ، مهر ۱۴۰۵",
		Confidence:    0.9,
		ModelID:       "gpt-5.4-mini",
		PromptVersion: "search@1.0.0",
	}
	if !reflect.DeepEqual(got, want) {
		t.Errorf("got  %+v\nwant %+v", got, want)
	}
}

func TestInterpretAddsNothingOfItsOwn(t *testing.T) {
	// A row has to pass every part of the filter. The words of the query used to come back as
	// text to search for, and hid every row that does not repeat them.
	ai := &fakeAI{res: &ports.LedgerInterpretation{CategoryIDs: []string{"food.cafe"}}}
	uc := search.NewInterpretUseCase(ai, nil, fakeTax{v: 1}, nil)

	got, err := uc.Execute(context.Background(), request("قهوه کجا خوردم"))
	if err != nil {
		t.Fatalf("Execute: %v", err)
	}
	body, err := json.Marshal(got.Filter)
	if err != nil {
		t.Fatalf("Marshal: %v", err)
	}
	// Empty lists and not null, and no limit where none was asked for.
	if want := `{"category_ids":["food.cafe"],"merchants":[],"direction":"","text_terms":[]}`; string(body) != want {
		t.Errorf("filter = %s, want %s", body, want)
	}
}

func TestInterpretRefusesAnInvalidRequest(t *testing.T) {
	ai := &fakeAI{}
	uc := search.NewInterpretUseCase(ai, nil, fakeTax{v: 1}, nil)
	for name, req := range map[string]search.InterpretRequest{
		"short query": {Query: "x", Locale: "fa", TodayJalali: "1405-08-15", TaxonomyVersion: 1},
		"long query":  {Query: strings.Repeat("ق", 201), Locale: "fa", TodayJalali: "1405-08-15", TaxonomyVersion: 1},
		"locale":      {Query: "قهوه", Locale: "de", TodayJalali: "1405-08-15", TaxonomyVersion: 1},
		"day":         {Query: "قهوه", Locale: "fa", TodayJalali: "2026-11-06", TaxonomyVersion: 1},
		"taxonomy":    {Query: "قهوه", Locale: "fa", TodayJalali: "1405-08-15", TaxonomyVersion: 2},
	} {
		t.Run(name, func(t *testing.T) {
			_, err := uc.Execute(context.Background(), req)
			var invalid *exceptions.ValidationError
			if !errors.As(err, &invalid) {
				t.Errorf("err = %v, want a ValidationError", err)
			}
		})
	}
	if ai.got != (ports.LedgerQuery{}) {
		t.Errorf("an invalid request reached the AI service: %+v", ai.got)
	}
}

func TestInterpretIsUnavailableWithoutTheAIService(t *testing.T) {
	for name, ai := range map[string]ports.AILedgerSearch{"down": &fakeAI{err: errors.New("down")}, "not configured": nil} {
		t.Run(name, func(t *testing.T) {
			_, err := search.NewInterpretUseCase(ai, nil, fakeTax{v: 1}, nil).Execute(context.Background(), request("قهوه"))
			if !errors.Is(err, search.ErrSearchUnavailable) {
				t.Errorf("err = %v, want ErrSearchUnavailable", err)
			}
		})
	}
}

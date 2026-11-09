package uuidv7_test

import (
	"testing"
	"time"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/kernel/uuidv7"
)

func TestUUIDv7Monotonicity(t *testing.T) {
	const count = 10000
	uuids := make([]uuidv7.UUID, count)
	for i := 0; i < count; i++ {
		uuids[i] = uuidv7.New()
	}

	for i := 1; i < count; i++ {
		prev := uuids[i-1].String()
		curr := uuids[i].String()
		if curr <= prev {
			t.Fatalf("monotonicity violation at index %d: %s <= %s", i, curr, prev)
		}
	}
}

func TestUUIDv7TimeExtraction(t *testing.T) {
	before := time.Now().Truncate(time.Millisecond)
	id := uuidv7.New()
	after := time.Now().Add(time.Millisecond)

	extracted := id.Time()
	if extracted.Before(before.Add(-time.Second)) || extracted.After(after.Add(time.Second)) {
		t.Fatalf("extracted time %v not within 1s of creation time %v", extracted, before)
	}
}

func TestUUIDv7StringRoundtripAndParsing(t *testing.T) {
	original := uuidv7.New()
	str := original.String()

	parsed, err := uuidv7.Parse(str)
	if err != nil {
		t.Fatalf("parse error: %v", err)
	}
	if parsed != original {
		t.Fatalf("expected %v, got %v", original, parsed)
	}

	invalidUUIDs := []string{
		"",
		"not-a-uuid",
		"018c1b2f-7f32-7000-8000-00000000000",   // too short
		"018c1b2f-7f32-7000-8000-0000000000000", // too long
		"018c1b2f-7f32-8000-8000-000000000000",  // version 8, not 7
	}
	for _, inv := range invalidUUIDs {
		_, err := uuidv7.Parse(inv)
		if err == nil {
			t.Errorf("expected error for invalid UUID %q, got nil", inv)
		}
	}
}

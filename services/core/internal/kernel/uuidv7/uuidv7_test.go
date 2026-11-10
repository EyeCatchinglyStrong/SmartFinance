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

func TestUUIDv7ValuerScannerAndText(t *testing.T) {
	var zero uuidv7.UUID
	if !zero.IsNil() {
		t.Errorf("expected zero UUID to be nil")
	}
	val, err := zero.Value()
	if err != nil || val != nil {
		t.Errorf("expected nil value for zero UUID, got %v, %v", val, err)
	}

	id := uuidv7.New()
	if id.IsNil() {
		t.Errorf("expected new UUID to not be nil")
	}
	val, err = id.Value()
	if err != nil || val != id.String() {
		t.Errorf("expected string value %s, got %v, %v", id.String(), val, err)
	}

	// Scan string
	var scanned uuidv7.UUID
	if err := scanned.Scan(id.String()); err != nil || scanned != id {
		t.Errorf("scan string failed: got %v, err: %v", scanned, err)
	}

	// Scan []byte
	var scannedBytes uuidv7.UUID
	if err := scannedBytes.Scan([]byte(id.String())); err != nil || scannedBytes != id {
		t.Errorf("scan []byte failed: got %v, err: %v", scannedBytes, err)
	}

	// Scan nil
	if err := scanned.Scan(nil); err != nil || !scanned.IsNil() {
		t.Errorf("scan nil failed: got %v, err: %v", scanned, err)
	}

	// Scan invalid type
	if err := scanned.Scan(12345); err == nil {
		t.Errorf("expected error scanning int, got nil")
	}

	// Text marshaling
	text, err := id.MarshalText()
	if err != nil || string(text) != id.String() {
		t.Errorf("marshal text failed: got %q, err: %v", string(text), err)
	}

	var unmarshaled uuidv7.UUID
	if err := unmarshaled.UnmarshalText(text); err != nil || unmarshaled != id {
		t.Errorf("unmarshal text failed: got %v, err: %v", unmarshaled, err)
	}
	if err := unmarshaled.UnmarshalText([]byte("invalid")); err == nil {
		t.Errorf("expected error unmarshaling invalid text")
	}
}

func TestUUIDv7_Helpers(t *testing.T) {
	id := uuidv7.New()

	// ParseAny with v7
	parsedAny, err := uuidv7.ParseAny(id.String())
	if err != nil || parsedAny != id {
		t.Errorf("expected ParseAny to parse v7 UUID: %v", err)
	}

	// ParseAny with v4
	v4Str := "a0eebc99-9c0b-4ef8-bb6d-6bb9bd380a11"
	parsedV4, err := uuidv7.ParseAny(v4Str)
	if err != nil || parsedV4.String() != v4Str {
		t.Errorf("expected ParseAny to parse v4 UUID: %v", err)
	}

	// ParseAny invalid
	if _, err := uuidv7.ParseAny("invalid"); err == nil {
		t.Errorf("expected ParseAny to fail on invalid string")
	}

	// Google UUID conversion
	gUUID := id.ToGoogleUUID()
	fromG := uuidv7.FromGoogleUUID(gUUID)
	if fromG != id {
		t.Errorf("expected FromGoogleUUID roundtrip to match: got %v, want %v", fromG, id)
	}

	// Bytes conversion
	b := id.Bytes()
	fromB, err := uuidv7.FromBytes(b)
	if err != nil || fromB != id {
		t.Errorf("expected FromBytes roundtrip to match: got %v, want %v, err: %v", fromB, id, err)
	}

	// Invalid bytes
	if _, err := uuidv7.FromBytes([]byte{1, 2, 3}); err == nil {
		t.Errorf("expected FromBytes to fail on short byte slice")
	}
}


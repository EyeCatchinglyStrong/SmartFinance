package postgres

import "testing"

func TestCanonicalBundleRestoresTheSignedBytes(t *testing.T) {
	// What the publisher signs (JCS: sorted keys, no spaces, shortest numbers).
	signed := `{"a":[1,2],"b":{"x":"é","y":true},"bundle_version":2}`
	// What jsonb prints back: spaces after separators, keys by length then name.
	fromJSONB := `{"a": [1, 2], "b": {"x": "é", "y": true}, "bundle_version": 2}`

	got, err := canonicalBundle([]byte(fromJSONB))
	if err != nil {
		t.Fatalf("canonicalBundle: %v", err)
	}
	if string(got) != signed {
		t.Errorf("got  %s\nwant %s", got, signed)
	}
}

func TestCanonicalBundleIsIdempotent(t *testing.T) {
	signed := []byte(`{"bundle_version":2,"templates":[{"id":"t1","priority":10}]}`)
	got, err := canonicalBundle(signed)
	if err != nil || string(got) != string(signed) {
		t.Errorf("got %s, %v; canonical input must come back unchanged", got, err)
	}
}

func TestCanonicalBundleRejectsInvalidJSON(t *testing.T) {
	if _, err := canonicalBundle([]byte(`{not json`)); err == nil {
		t.Error("want an error for invalid JSON")
	}
}

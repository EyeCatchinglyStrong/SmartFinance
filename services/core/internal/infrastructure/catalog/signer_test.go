package catalog

import (
	"crypto/ed25519"
	"crypto/rand"
	"encoding/base64"
	"strings"
	"testing"
)

func TestCanonicalizeIsJCS(t *testing.T) {
	// RFC 8785: keys sorted by UTF-16 code unit, no whitespace, numbers in
	// shortest form. Struct field order and map order must not matter.
	type in struct {
		B int            `json:"b"`
		A string         `json:"a"`
		M map[string]int `json:"m"`
	}
	got, err := Canonicalize(in{B: 2, A: "x", M: map[string]int{"z": 1, "y": 2}})
	if err != nil {
		t.Fatalf("Canonicalize: %v", err)
	}
	want := `{"a":"x","b":2,"m":{"y":2,"z":1}}`
	if string(got) != want {
		t.Errorf("got %s, want %s", got, want)
	}
}

func TestCanonicalizeIsStable(t *testing.T) {
	a, _ := Canonicalize(map[string]any{"k": []int{1, 2}, "a": "ب"})
	b, _ := Canonicalize(map[string]any{"a": "ب", "k": []int{1, 2}})
	if string(a) != string(b) {
		t.Errorf("same value canonicalized differently: %s vs %s", a, b)
	}
}

func newTestSigner(t *testing.T) (*Signer, ed25519.PublicKey) {
	t.Helper()
	pub, priv, err := ed25519.GenerateKey(rand.Reader)
	if err != nil {
		t.Fatal(err)
	}
	s, err := NewSigner("k1", priv)
	if err != nil {
		t.Fatalf("NewSigner: %v", err)
	}
	return s, pub
}

func TestSignAndVerify(t *testing.T) {
	s, pub := newTestSigner(t)
	msg := []byte(`{"a":1}`)
	sig := s.Sign(msg)

	if !Verify(pub, msg, sig) {
		t.Fatal("valid signature rejected")
	}
	tampered := []byte(`{"a":2}`)
	if Verify(pub, tampered, sig) {
		t.Error("tampered message accepted")
	}
	sig[0] ^= 0xff
	if Verify(pub, msg, sig) {
		t.Error("tampered signature accepted")
	}
	if Verify(pub, msg, sig[:10]) {
		t.Error("short signature accepted")
	}
	if Verify(ed25519.PublicKey("short"), msg, sig) {
		t.Error("bad public key accepted")
	}
	if got := s.KeyID(); got != "k1" {
		t.Errorf("KeyID = %q", got)
	}
	if !s.PublicKey().Equal(pub) {
		t.Error("PublicKey mismatch")
	}
}

func TestNewSignerRejectsBadInput(t *testing.T) {
	_, priv, _ := ed25519.GenerateKey(rand.Reader)
	if _, err := NewSigner("", priv); err == nil {
		t.Error("empty key id must fail")
	}
	if _, err := NewSigner("k", ed25519.PrivateKey("short")); err == nil {
		t.Error("short key must fail")
	}
}

func TestParsePrivateKey(t *testing.T) {
	_, priv, _ := ed25519.GenerateKey(rand.Reader)
	seed := priv.Seed()
	cases := map[string][]byte{
		"seed std":   []byte(base64.StdEncoding.EncodeToString(seed) + "\n"),
		"seed url":   []byte(base64.RawURLEncoding.EncodeToString(seed)),
		"full key":   []byte(base64.StdEncoding.EncodeToString(priv)),
		"with space": []byte("  " + base64.StdEncoding.EncodeToString(seed) + "  \n"),
	}
	for name, in := range cases {
		t.Run(name, func(t *testing.T) {
			got, err := ParsePrivateKey(in)
			if err != nil {
				t.Fatalf("ParsePrivateKey: %v", err)
			}
			if !got.Equal(priv) {
				t.Error("parsed key differs")
			}
		})
	}
	for _, bad := range []string{"", "!!!notbase64!!!", base64.StdEncoding.EncodeToString([]byte("too short"))} {
		if _, err := ParsePrivateKey([]byte(bad)); err == nil {
			t.Errorf("input %q must fail", bad)
		} else if strings.Contains(err.Error(), bad) && bad != "" {
			t.Errorf("error leaks key material: %v", err)
		}
	}
}

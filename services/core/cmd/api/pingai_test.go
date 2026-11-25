package main

import (
	"bytes"
	"context"
	"errors"
	"strings"
	"testing"

	aiv1 "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/grpc/gen/smartfinance/ai/v1"
)

type fakePinger struct {
	resp *aiv1.PingResponse
	err  error
}

func (f fakePinger) Ping(context.Context, string) (*aiv1.PingResponse, error) { return f.resp, f.err }

func TestParsePingAIArgs(t *testing.T) {
	id, msg, err := parsePingAIArgs(nil)
	if err != nil || id != "demo-req-0001" || msg != "ping" {
		t.Fatalf("defaults: %q %q %v", id, msg, err)
	}
	id, _, err = parsePingAIArgs([]string{"--request-id", "abc-12345"})
	if err != nil || id != "abc-12345" {
		t.Fatalf("custom id: %q %v", id, err)
	}
	for _, bad := range [][]string{{"--request-id", ""}, {"extra"}, {"--nope"}} {
		if _, _, err := parsePingAIArgs(bad); err == nil {
			t.Errorf("args %v must fail", bad)
		}
	}
}

func TestRunPingAI(t *testing.T) {
	cases := []struct {
		name     string
		p        fakePinger
		wantCode int
		wantErr  string
	}{
		{"propagated", fakePinger{resp: &aiv1.PingResponse{ServiceVersion: "1.0", ObservedRequestId: "rid-1"}}, 0, ""},
		{"not propagated", fakePinger{resp: &aiv1.PingResponse{ObservedRequestId: "other"}}, 1, "not propagated"},
		{"rpc error", fakePinger{err: errors.New("unavailable")}, 1, "ping failed"},
	}
	for _, c := range cases {
		t.Run(c.name, func(t *testing.T) {
			var out, errb bytes.Buffer
			if got := runPingAI(context.Background(), c.p, "rid-1", "ping", &out, &errb); got != c.wantCode {
				t.Fatalf("exit = %d, want %d (stderr %q)", got, c.wantCode, errb.String())
			}
			if !strings.Contains(errb.String(), c.wantErr) {
				t.Errorf("stderr %q lacks %q", errb.String(), c.wantErr)
			}
		})
	}
}

func TestRunPingAICommandBadArgs(t *testing.T) {
	var out, errb bytes.Buffer
	if got := runPingAICommand(context.Background(), []string{"x"}, func(string) string { return "" }, &out, &errb); got != 2 {
		t.Fatalf("exit = %d, want 2", got)
	}
}

package main

import (
	"context"
	"errors"
	"flag"
	"fmt"
	"io"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/bootstrap"
	aigrpc "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/grpc"
	aiv1 "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/grpc/gen/smartfinance/ai/v1"
)

const pingAIUsage = `usage: api ping-ai [--request-id ID] [--message TEXT]

Calls the AI service's DiagnosticsService.Ping and prints what it saw. Use it to
check connectivity and x-request-id propagation. Reads AI_GRPC_ADDR.
`

// pinger is the part of the gRPC client the command needs.
type pinger interface {
	Ping(ctx context.Context, message string) (*aiv1.PingResponse, error)
}

// runPingAI sends one Ping and reports whether the AI service echoed the
// request id. It returns the process exit code.
func runPingAI(ctx context.Context, p pinger, requestID, message string, stdout, stderr io.Writer) int {
	resp, err := p.Ping(aigrpc.WithRequestID(ctx, requestID), message)
	if err != nil {
		_, _ = fmt.Fprintf(stderr, "ping failed: %v\n", err)
		return 1
	}
	_, _ = fmt.Fprintf(stdout, "ai service version %s, observed request id %q\n", resp.GetServiceVersion(), resp.GetObservedRequestId())
	if resp.GetObservedRequestId() != requestID {
		_, _ = fmt.Fprintf(stderr, "request id was not propagated: sent %q\n", requestID)
		return 1
	}
	return 0
}

// parsePingAIArgs parses the flags of `api ping-ai`.
func parsePingAIArgs(args []string) (requestID, message string, err error) {
	fs := flag.NewFlagSet("ping-ai", flag.ContinueOnError)
	fs.SetOutput(io.Discard)
	id := fs.String("request-id", "demo-req-0001", "request id to send as x-request-id")
	msg := fs.String("message", "ping", "message to echo (no personal data)")
	if err := fs.Parse(args); err != nil {
		return "", "", err
	}
	if fs.NArg() != 0 {
		return "", "", fmt.Errorf("unexpected argument %q", fs.Arg(0))
	}
	if *id == "" {
		return "", "", errors.New("--request-id must not be empty")
	}
	return *id, *msg, nil
}

// runPingAICommand handles `api ping-ai ...`. args excludes the program name
// and the word "ping-ai".
func runPingAICommand(ctx context.Context, args []string, getenv func(string) string, stdout, stderr io.Writer) int {
	id, msg, err := parsePingAIArgs(args)
	if err != nil {
		_, _ = fmt.Fprintf(stderr, "%v\n\n%s", err, pingAIUsage)
		return 2
	}
	addr := getenv("AI_GRPC_ADDR")
	if addr == "" {
		addr = bootstrap.DefaultAIGRPCAddr
	}
	client, err := aigrpc.Dial(aigrpc.Config{Target: addr})
	if err != nil {
		_, _ = fmt.Fprintf(stderr, "ai client: %v\n", err)
		return 1
	}
	defer func() { _ = client.Close() }()
	return runPingAI(ctx, client, id, msg, stdout, stderr)
}

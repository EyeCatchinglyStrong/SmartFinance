package grpc

import (
	"context"
	"net"
	"testing"
	"time"

	"go.opentelemetry.io/otel/trace"
	"google.golang.org/grpc"
	"google.golang.org/grpc/codes"
	"google.golang.org/grpc/credentials/insecure"
	"google.golang.org/grpc/health"
	healthpb "google.golang.org/grpc/health/grpc_health_v1"
	"google.golang.org/grpc/metadata"
	"google.golang.org/grpc/status"
	"google.golang.org/grpc/test/bufconn"
	"google.golang.org/protobuf/types/known/timestamppb"

	aiv1 "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/grpc/gen/smartfinance/ai/v1"
)

const testTraceparent = "00-4bf92f3577b34da6a3ce929d0e0e4736-00f067aa0ba902b7-01"

// fakeDiagnostics records the incoming metadata and deadline of each Ping.
type fakeDiagnostics struct {
	aiv1.UnimplementedDiagnosticsServiceServer
	md       metadata.MD
	deadline time.Time
	hasDL    bool
	delay    time.Duration
	err      error
}

func (f *fakeDiagnostics) Ping(ctx context.Context, in *aiv1.PingRequest) (*aiv1.PingResponse, error) {
	f.md, _ = metadata.FromIncomingContext(ctx)
	f.deadline, f.hasDL = ctx.Deadline()
	if f.delay > 0 {
		select {
		case <-time.After(f.delay):
		case <-ctx.Done():
			return nil, status.FromContextError(ctx.Err()).Err()
		}
	}
	if f.err != nil {
		return nil, f.err
	}
	obs := ""
	if v := f.md.Get(MetadataRequestID); len(v) > 0 {
		obs = v[0]
	}
	return &aiv1.PingResponse{
		Message:           in.GetMessage(),
		ServiceVersion:    "test",
		ServerTime:        timestamppb.Now(),
		ObservedRequestId: obs,
	}, nil
}

// startFake serves the fake on a bufconn listener and returns a Client wired to it.
func startFake(t *testing.T, fake *fakeDiagnostics, cfg Config) (*Client, *health.Server) {
	t.Helper()
	lis := bufconn.Listen(1 << 20)
	srv := grpc.NewServer()
	aiv1.RegisterDiagnosticsServiceServer(srv, fake)
	hs := health.NewServer()
	healthpb.RegisterHealthServer(srv, hs)
	go func() { _ = srv.Serve(lis) }()
	t.Cleanup(srv.Stop)

	cfg.Target = "passthrough:///bufnet"
	cfg.ExtraDialOptions = append(cfg.ExtraDialOptions,
		grpc.WithContextDialer(func(context.Context, string) (net.Conn, error) { return lis.Dial() }),
	)
	c, err := Dial(cfg)
	if err != nil {
		t.Fatalf("Dial: %v", err)
	}
	t.Cleanup(func() { _ = c.Close() })
	return c, hs
}

func ctxWithTrace(t *testing.T) context.Context {
	t.Helper()
	tid, _ := trace.TraceIDFromHex("4bf92f3577b34da6a3ce929d0e0e4736")
	sid, _ := trace.SpanIDFromHex("00f067aa0ba902b7")
	sc := trace.NewSpanContext(trace.SpanContextConfig{TraceID: tid, SpanID: sid, TraceFlags: trace.FlagsSampled})
	return trace.ContextWithSpanContext(context.Background(), sc)
}

func TestPingForwardsRequestIDAndTraceparent(t *testing.T) {
	fake := &fakeDiagnostics{}
	c, _ := startFake(t, fake, Config{})

	ctx := WithRequestID(ctxWithTrace(t), "req-12345678")
	resp, err := c.Ping(ctx, "hello")
	if err != nil {
		t.Fatalf("Ping: %v", err)
	}
	if resp.GetMessage() != "hello" {
		t.Errorf("message = %q", resp.GetMessage())
	}
	if got := fake.md.Get(MetadataRequestID); len(got) != 1 || got[0] != "req-12345678" {
		t.Errorf("x-request-id = %v", got)
	}
	if resp.GetObservedRequestId() != "req-12345678" {
		t.Errorf("observed request id = %q", resp.GetObservedRequestId())
	}
	if got := fake.md.Get("traceparent"); len(got) != 1 || got[0] != testTraceparent {
		t.Errorf("traceparent = %v, want %s", got, testTraceparent)
	}
}

func TestPingWithoutContextValuesSendsNoHeaders(t *testing.T) {
	fake := &fakeDiagnostics{}
	c, _ := startFake(t, fake, Config{})

	if _, err := c.Ping(context.Background(), "x"); err != nil {
		t.Fatalf("Ping: %v", err)
	}
	if len(fake.md.Get(MetadataRequestID)) != 0 || len(fake.md.Get("traceparent")) != 0 {
		t.Errorf("unexpected metadata: %v", fake.md)
	}
}

func TestPingAppliesDefaultThreeSecondDeadline(t *testing.T) {
	fake := &fakeDiagnostics{}
	c, _ := startFake(t, fake, Config{})

	start := time.Now()
	if _, err := c.Ping(context.Background(), "x"); err != nil {
		t.Fatalf("Ping: %v", err)
	}
	if !fake.hasDL {
		t.Fatal("server saw no deadline")
	}
	if d := fake.deadline.Sub(start); d < 2*time.Second || d > 3*time.Second+500*time.Millisecond {
		t.Errorf("deadline in %v, want about 3s", d)
	}
}

func TestPingKeepsShorterCallerDeadline(t *testing.T) {
	fake := &fakeDiagnostics{}
	c, _ := startFake(t, fake, Config{})

	ctx, cancel := context.WithTimeout(context.Background(), 500*time.Millisecond)
	defer cancel()
	start := time.Now()
	if _, err := c.Ping(ctx, "x"); err != nil {
		t.Fatalf("Ping: %v", err)
	}
	if d := fake.deadline.Sub(start); d > time.Second {
		t.Errorf("caller's 500ms deadline was extended to %v", d)
	}
}

func TestPingTimesOutAtConfiguredDeadline(t *testing.T) {
	fake := &fakeDiagnostics{delay: 2 * time.Second}
	c, _ := startFake(t, fake, Config{Timeout: 100 * time.Millisecond})

	_, err := c.Ping(context.Background(), "x")
	if got := status.Code(err); got != codes.DeadlineExceeded {
		t.Fatalf("code = %v (err %v), want DeadlineExceeded", got, err)
	}
}

func TestHealthReportsServingAndNotServing(t *testing.T) {
	c, hs := startFake(t, &fakeDiagnostics{}, Config{})

	hs.SetServingStatus("", healthpb.HealthCheckResponse_SERVING)
	if err := c.Health(context.Background()); err != nil {
		t.Errorf("serving: %v", err)
	}
	hs.SetServingStatus("", healthpb.HealthCheckResponse_NOT_SERVING)
	if err := c.Health(context.Background()); err == nil {
		t.Error("NOT_SERVING must return an error")
	}
}

func TestDialRequiresTarget(t *testing.T) {
	if _, err := Dial(Config{}); err == nil {
		t.Fatal("empty target must fail")
	}
}

func TestDialUsesCallerTransportCredentials(t *testing.T) {
	// The TLS hook (feature 002): a caller-supplied credentials option replaces
	// the local-only insecure default.
	c, err := Dial(Config{Target: "passthrough:///x", TransportCredentials: insecure.NewCredentials()})
	if err != nil {
		t.Fatalf("Dial: %v", err)
	}
	_ = c.Close()
}

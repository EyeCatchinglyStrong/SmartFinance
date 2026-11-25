package grpc

import (
	"context"
	"errors"
	"fmt"
	"time"

	"google.golang.org/grpc"
	"google.golang.org/grpc/credentials"
	"google.golang.org/grpc/credentials/insecure"
	healthpb "google.golang.org/grpc/health/grpc_health_v1"

	aiv1 "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/grpc/gen/smartfinance/ai/v1"
)

// DefaultTimeout is the per-call deadline for AI service calls (FR-051,
// backend-architecture §8.1).
const DefaultTimeout = 3 * time.Second

// Config configures a Client.
type Config struct {
	// Target is the AI service address, for example "ai:50051". Required.
	Target string
	// Timeout bounds every call. Default 3 s.
	Timeout time.Duration
	// TransportCredentials secures the connection. When nil the client uses
	// insecure transport, which is for local development only. Feature 002
	// supplies TLS credentials through this field.
	TransportCredentials credentials.TransportCredentials
	// ExtraDialOptions are appended last; tests use them to inject a bufconn dialer.
	ExtraDialOptions []grpc.DialOption
}

// Client is the core-api adapter for the AI service's DiagnosticsService and
// standard health service.
type Client struct {
	conn    *grpc.ClientConn
	diag    aiv1.DiagnosticsServiceClient
	health  healthpb.HealthClient
	timeout time.Duration
}

// Dial creates a Client. The connection is established lazily, so Dial does not
// fail when the AI service is down; the first call reports the error.
func Dial(cfg Config) (*Client, error) {
	if cfg.Target == "" {
		return nil, errors.New("grpc: target is required")
	}
	timeout := cfg.Timeout
	if timeout <= 0 {
		timeout = DefaultTimeout
	}
	creds := cfg.TransportCredentials
	if creds == nil {
		creds = insecure.NewCredentials()
	}
	opts := []grpc.DialOption{
		grpc.WithTransportCredentials(creds),
		grpc.WithChainUnaryInterceptor(propagationInterceptor(), deadlineInterceptor(timeout)),
	}
	opts = append(opts, cfg.ExtraDialOptions...)

	conn, err := grpc.NewClient(cfg.Target, opts...)
	if err != nil {
		return nil, fmt.Errorf("grpc: dial %s: %w", cfg.Target, err)
	}
	return &Client{
		conn:    conn,
		diag:    aiv1.NewDiagnosticsServiceClient(conn),
		health:  healthpb.NewHealthClient(conn),
		timeout: timeout,
	}, nil
}

// Close releases the connection.
func (c *Client) Close() error { return c.conn.Close() }

// Conn exposes the connection so other service clients (classifier, knowledge)
// can share the interceptors, deadline and transport settings.
func (c *Client) Conn() grpc.ClientConnInterface { return c.conn }

// Ping calls DiagnosticsService.Ping. The message must not contain PII.
func (c *Client) Ping(ctx context.Context, message string) (*aiv1.PingResponse, error) {
	return c.diag.Ping(ctx, &aiv1.PingRequest{Message: message})
}

// Health checks the AI service's overall health. It returns nil only for SERVING.
func (c *Client) Health(ctx context.Context) error {
	resp, err := c.health.Check(ctx, &healthpb.HealthCheckRequest{})
	if err != nil {
		return err
	}
	if resp.GetStatus() != healthpb.HealthCheckResponse_SERVING {
		return fmt.Errorf("ai service is %s", resp.GetStatus())
	}
	return nil
}

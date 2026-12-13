package logger

import (
	"context"
	"io"
	"log/slog"
	"strings"

	aigrpc "github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/grpc"
)

type traceIDKey struct{}

// WithTraceID attaches a trace_id to ctx for structured log correlation.
func WithTraceID(ctx context.Context, traceID string) context.Context {
	return context.WithValue(ctx, traceIDKey{}, strings.TrimSpace(traceID))
}

// TraceIDFromContext returns the trace_id stored in ctx, if any.
func TraceIDFromContext(ctx context.Context) string {
	if ctx == nil {
		return ""
	}
	v, _ := ctx.Value(traceIDKey{}).(string)
	return v
}

// New constructs a JSON slog.Logger with service/env fields, context correlation
// (request_id, trace_id), and automatic PII/secret redaction (001 T086).
func New(w io.Writer, service, env string, level slog.Level) *slog.Logger {
	base := slog.NewJSONHandler(w, &slog.HandlerOptions{
		Level:       level,
		ReplaceAttr: RedactAttr,
	})
	h := &contextHandler{
		next:    base.WithAttrs([]slog.Attr{slog.String("service", service), slog.String("env", env)}),
		service: service,
		env:     env,
	}
	return slog.New(h)
}

type contextHandler struct {
	next    slog.Handler
	service string
	env     string
}

func (h *contextHandler) Enabled(ctx context.Context, level slog.Level) bool {
	return h.next.Enabled(ctx, level)
}

func (h *contextHandler) Handle(ctx context.Context, r slog.Record) error {
	reqID := aigrpc.RequestIDFromContext(ctx)
	traceID := TraceIDFromContext(ctx)
	if reqID != "" || traceID != "" {
		clone := r.Clone()
		if reqID != "" {
			clone.AddAttrs(slog.String("request_id", reqID))
		}
		if traceID != "" {
			clone.AddAttrs(slog.String("trace_id", traceID))
		}
		return h.next.Handle(ctx, clone)
	}
	return h.next.Handle(ctx, r)
}

func (h *contextHandler) WithAttrs(attrs []slog.Attr) slog.Handler {
	return &contextHandler{next: h.next.WithAttrs(attrs), service: h.service, env: h.env}
}

func (h *contextHandler) WithGroup(name string) slog.Handler {
	return &contextHandler{next: h.next.WithGroup(name), service: h.service, env: h.env}
}

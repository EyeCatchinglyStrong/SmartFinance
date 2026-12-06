// Package fake provides a deterministic, no-PII-logging OTP provider for
// local/ci/demo environments (005/T017, FR-042).
package fake

import (
	"context"
	"log/slog"
	"strings"
	"sync"
)

// Provider records sent OTP codes in memory and logs only masked phone numbers (INV-2).
type Provider struct {
	logger   *slog.Logger
	mu       sync.RWMutex
	lastCode map[string]string
}

// NewProvider constructs a fake OTP Provider.
func NewProvider(logger *slog.Logger) *Provider {
	if logger == nil {
		logger = slog.Default()
	}
	return &Provider{
		logger:   logger,
		lastCode: make(map[string]string),
	}
}

// Send records the code in memory and logs only the masked phone + channel.
func (p *Provider) Send(_ context.Context, phone, channel, code string) error {
	p.mu.Lock()
	p.lastCode[phone] = code
	p.mu.Unlock()

	p.logger.Info("otp.fake.sent",
		slog.String("masked_phone", maskPhone(phone)),
		slog.String("channel", channel),
	)
	return nil
}

// LastCode returns the most recent code dispatched to phone (for CI/test verification).
func (p *Provider) LastCode(phone string) (string, bool) {
	p.mu.RLock()
	defer p.mu.RUnlock()
	code, ok := p.lastCode[phone]
	return code, ok
}

func maskPhone(e164 string) string {
	if len(e164) != 13 || !strings.HasPrefix(e164, "+989") {
		return "***"
	}
	local := "0" + e164[3:]
	return local[:4] + "***" + local[7:]
}

// Package ferz implements the Ferz (ferzz.ir) OTP delivery adapter (005/T018, FR-042, FR-043).
//
// Endpoint contract (docs.ferzz.ir Go reference):
//
//	POST https://gateway.ferzz.ir/send
//	Content-Type: application/json
//	{"token":"...","destination":"989123456789","action":"sms","payload":{"code":"12345"}}
//	{"token":"...","destination":"989123456789","action":"sam","payload":{"messenger_type":"bale","code":"12345"}}
package ferz

import (
	"bytes"
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"log/slog"
	"net/http"
	"strings"
	"time"
)

const (
	// DefaultBaseURL is the production Ferz gateway base URL.
	DefaultBaseURL = "https://gateway.ferzz.ir"
	// DefaultTimeout is the per-attempt HTTP timeout mandated by FR-042.
	DefaultTimeout = 3 * time.Second

	maxResponseBytes = 4096
)

var (
	// ErrDeliveryRejected indicates a non-retryable 4xx or invalid-request rejection from Ferz.
	ErrDeliveryRejected = errors.New("ferz: delivery rejected")
	// ErrDeliveryUnavailable indicates Ferz returned 5xx or timed out after retrying once.
	ErrDeliveryUnavailable = errors.New("ferz: delivery unavailable")
)

// Config configures the Ferz OTP provider.
type Config struct {
	BaseURL    string
	Token      string
	Timeout    time.Duration
	HTTPClient *http.Client
	Logger     *slog.Logger
}

// Provider delivers 5-digit OTP codes via the Ferz HTTP gateway.
type Provider struct {
	baseURL string
	token   string
	client  *http.Client
	logger  *slog.Logger
}

type sendRequest struct {
	Token       string         `json:"token"`
	Destination string         `json:"destination"`
	Action      string         `json:"action"`
	Payload     map[string]any `json:"payload"`
}

type sendResponse struct {
	Status    int    `json:"status"`
	Code      string `json:"code"`
	Message   string `json:"message"`
	RequestID string `json:"request_id"`
	TrackID   string `json:"track_id"`
}

// NewProvider constructs a validated Ferz OTP Provider.
func NewProvider(cfg Config) (*Provider, error) {
	token := strings.TrimSpace(cfg.Token)
	if token == "" {
		return nil, errors.New("ferz: access token is required")
	}

	baseURL := strings.TrimRight(strings.TrimSpace(cfg.BaseURL), "/")
	if baseURL == "" {
		baseURL = DefaultBaseURL
	}

	timeout := cfg.Timeout
	if timeout <= 0 {
		timeout = DefaultTimeout
	}

	client := cfg.HTTPClient
	if client == nil {
		client = &http.Client{Timeout: timeout}
	}

	logger := cfg.Logger
	if logger == nil {
		logger = slog.Default()
	}

	return &Provider{
		baseURL: baseURL,
		token:   token,
		client:  client,
		logger:  logger,
	}, nil
}

// Send dispatches a 5-digit OTP code via Ferz for the "sms" or "bale" channel.
// 4xx responses fail immediately with ErrDeliveryRejected; 5xx or transport/timeout
// errors retry once before returning ErrDeliveryUnavailable.
func (p *Provider) Send(ctx context.Context, phoneE164, channel, code string) error {
	action, payload, err := buildActionPayload(channel, code)
	if err != nil {
		return err
	}

	reqBody, err := json.Marshal(sendRequest{
		Token:       p.token,
		Destination: strings.TrimPrefix(strings.TrimSpace(phoneE164), "+"),
		Action:      action,
		Payload:     payload,
	})
	if err != nil {
		return fmt.Errorf("ferz: marshal request: %w", err)
	}

	endpoint := p.baseURL + "/send"
	masked := maskPhone(phoneE164)

	var lastErr error
	for attempt := 0; attempt < 2; attempt++ {
		if attempt > 0 && ctx.Err() != nil {
			return fmt.Errorf("ferz: context cancelled before retry: %w", ErrDeliveryUnavailable)
		}

		retryable, trackID, callErr := p.sendOnce(ctx, endpoint, reqBody)
		if callErr == nil {
			p.logger.Info("otp.ferz.sent",
				slog.String("masked_phone", masked),
				slog.String("channel", channel),
				slog.String("track_id", trackID),
			)
			return nil
		}

		lastErr = callErr
		if !retryable {
			p.logger.Warn("otp.ferz.rejected",
				slog.String("masked_phone", masked),
				slog.String("channel", channel),
				slog.String("error", lastErr.Error()),
			)
			return lastErr
		}
	}

	p.logger.Error("otp.ferz.unavailable",
		slog.String("masked_phone", masked),
		slog.String("channel", channel),
		slog.String("error", lastErr.Error()),
	)
	return lastErr
}

func (p *Provider) sendOnce(ctx context.Context, endpoint string, body []byte) (retryable bool, trackID string, err error) {
	req, err := http.NewRequestWithContext(ctx, http.MethodPost, endpoint, bytes.NewReader(body))
	if err != nil {
		return false, "", fmt.Errorf("ferz: build request: %w", err)
	}
	req.Header.Set("Content-Type", "application/json")

	resp, err := p.client.Do(req)
	if err != nil {
		return true, "", fmt.Errorf("ferz: request failed (%v): %w", err, ErrDeliveryUnavailable)
	}
	defer func() {
		_, _ = io.Copy(io.Discard, resp.Body)
		_ = resp.Body.Close()
	}()

	respBytes, _ := io.ReadAll(io.LimitReader(resp.Body, maxResponseBytes))

	if resp.StatusCode >= 200 && resp.StatusCode < 300 {
		var parsed sendResponse
		_ = json.Unmarshal(respBytes, &parsed)
		id := parsed.RequestID
		if id == "" {
			id = parsed.TrackID
		}
		return false, id, nil
	}

	if resp.StatusCode >= 400 && resp.StatusCode < 500 {
		return false, "", fmt.Errorf("ferz: status %d: %w", resp.StatusCode, ErrDeliveryRejected)
	}

	return true, "", fmt.Errorf("ferz: status %d: %w", resp.StatusCode, ErrDeliveryUnavailable)
}

func buildActionPayload(channel, code string) (string, map[string]any, error) {
	switch strings.ToLower(strings.TrimSpace(channel)) {
	case "sms":
		return "sms", map[string]any{
			"code": code,
		}, nil
	case "bale":
		return "sam", map[string]any{
			"messenger_type": "bale",
			"code":           code,
		}, nil
	default:
		return "", nil, fmt.Errorf("ferz: unsupported channel %q: %w", channel, ErrDeliveryRejected)
	}
}

func maskPhone(e164 string) string {
	if len(e164) != 13 || !strings.HasPrefix(e164, "+989") {
		return "***"
	}
	local := "0" + e164[3:]
	return local[:4] + "***" + local[7:]
}

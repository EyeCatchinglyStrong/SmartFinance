package ferz

import (
	"bytes"
	"context"
	"encoding/json"
	"errors"
	"io"
	"log/slog"
	"net/http"
	"net/http/httptest"
	"strings"
	"sync/atomic"
	"testing"
	"time"
)

func TestNewProvider_RequiresToken(t *testing.T) {
	if _, err := NewProvider(Config{}); err == nil {
		t.Fatal("expected error when token is empty")
	}
}

func TestProvider_Send_SMSAndBaleContract(t *testing.T) {
	tests := []struct {
		name           string
		phone          string
		channel        string
		code           string
		wantDest       string
		wantAction     string
		wantCode       string
		wantMessenger  string
		wantMaskedLog  string
		forbidInLogStr []string
	}{
		{
			name:           "sms channel strips plus and sends code payload",
			phone:          "+989123456789",
			channel:        "sms",
			code:           "12345",
			wantDest:       "989123456789",
			wantAction:     "sms",
			wantCode:       "12345",
			wantMaskedLog:  "0912***6789",
			forbidInLogStr: []string{"9123456789", "12345", "secret-ferz-token"},
		},
		{
			name:           "bale channel uses sam action with messenger_type bale",
			phone:          "+989351112233",
			channel:        "bale",
			code:           "67890",
			wantDest:       "989351112233",
			wantAction:     "sam",
			wantCode:       "67890",
			wantMessenger:  "bale",
			wantMaskedLog:  "0935***2233",
			forbidInLogStr: []string{"9351112233", "67890", "secret-ferz-token"},
		},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			var gotMethod, gotPath, gotContentType string
			var gotReq sendRequest

			srv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
				gotMethod = r.Method
				gotPath = r.URL.Path
				gotContentType = r.Header.Get("Content-Type")
				body, err := io.ReadAll(r.Body)
				if err != nil {
					t.Errorf("read body: %v", err)
				}
				if err := json.Unmarshal(body, &gotReq); err != nil {
					t.Errorf("unmarshal body: %v", err)
				}
				w.Header().Set("Content-Type", "application/json")
				w.WriteHeader(http.StatusOK)
				_, _ = w.Write([]byte(`{"status":200,"message":"Success","track_id":"cdd18c14-5ef8-407a-b2b0-d08877a718a7"}`))
			}))
			defer srv.Close()

			var logBuf bytes.Buffer
			logger := slog.New(slog.NewJSONHandler(&logBuf, nil))

			p, err := NewProvider(Config{
				BaseURL: srv.URL,
				Token:   "secret-ferz-token",
				Timeout: 3 * time.Second,
				Logger:  logger,
			})
			if err != nil {
				t.Fatalf("NewProvider: %v", err)
			}

			if err := p.Send(context.Background(), tt.phone, tt.channel, tt.code); err != nil {
				t.Fatalf("Send: %v", err)
			}

			if gotMethod != http.MethodPost {
				t.Fatalf("method = %q, want POST", gotMethod)
			}
			if gotPath != "/send" {
				t.Fatalf("path = %q, want /send", gotPath)
			}
			if !strings.HasPrefix(gotContentType, "application/json") {
				t.Fatalf("content-type = %q, want application/json", gotContentType)
			}
			if gotReq.Token != "secret-ferz-token" {
				t.Fatalf("token = %q, want secret-ferz-token", gotReq.Token)
			}
			if gotReq.Destination != tt.wantDest {
				t.Fatalf("destination = %q, want %q", gotReq.Destination, tt.wantDest)
			}
			if gotReq.Action != tt.wantAction {
				t.Fatalf("action = %q, want %q", gotReq.Action, tt.wantAction)
			}
			if gotReq.Payload["code"] != tt.wantCode {
				t.Fatalf("payload.code = %v, want %q", gotReq.Payload["code"], tt.wantCode)
			}
			if tt.wantMessenger != "" {
				if gotReq.Payload["messenger_type"] != tt.wantMessenger {
					t.Fatalf("payload.messenger_type = %v, want %q", gotReq.Payload["messenger_type"], tt.wantMessenger)
				}
			}

			logged := logBuf.String()
			if !strings.Contains(logged, tt.wantMaskedLog) {
				t.Fatalf("expected masked phone %q in log: %s", tt.wantMaskedLog, logged)
			}
			if !strings.Contains(logged, "cdd18c14-5ef8-407a-b2b0-d08877a718a7") {
				t.Fatalf("expected track_id in log: %s", logged)
			}
			for _, forbidden := range tt.forbidInLogStr {
				if strings.Contains(logged, forbidden) {
					t.Fatalf("forbidden secret/PII %q leaked into log: %s", forbidden, logged)
				}
			}
		})
	}
}

func TestProvider_Send_4xxDoesNotRetry(t *testing.T) {
	var attempts atomic.Int32
	srv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, _ *http.Request) {
		attempts.Add(1)
		w.WriteHeader(http.StatusBadRequest)
		_, _ = w.Write([]byte(`{"status":400,"message":"Invalid token"}`))
	}))
	defer srv.Close()

	p, err := NewProvider(Config{BaseURL: srv.URL, Token: "tok"})
	if err != nil {
		t.Fatalf("NewProvider: %v", err)
	}

	err = p.Send(context.Background(), "+989123456789", "sms", "12345")
	if !errors.Is(err, ErrDeliveryRejected) {
		t.Fatalf("expected ErrDeliveryRejected, got %v", err)
	}
	if got := attempts.Load(); got != 1 {
		t.Fatalf("expected 1 attempt on 4xx, got %d", got)
	}
}

func TestProvider_Send_5xxRetriesOnce(t *testing.T) {
	t.Run("succeeds on retry", func(t *testing.T) {
		var attempts atomic.Int32
		srv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, _ *http.Request) {
			if attempts.Add(1) == 1 {
				w.WriteHeader(http.StatusBadGateway)
				return
			}
			w.WriteHeader(http.StatusOK)
			_, _ = w.Write([]byte(`{"status":200,"message":"Success","track_id":"retry-ok"}`))
		}))
		defer srv.Close()

		p, err := NewProvider(Config{BaseURL: srv.URL, Token: "tok"})
		if err != nil {
			t.Fatalf("NewProvider: %v", err)
		}

		if err := p.Send(context.Background(), "+989123456789", "sms", "12345"); err != nil {
			t.Fatalf("expected success on second attempt, got %v", err)
		}
		if got := attempts.Load(); got != 2 {
			t.Fatalf("expected 2 attempts, got %d", got)
		}
	})

	t.Run("fails with ErrDeliveryUnavailable after retry", func(t *testing.T) {
		var attempts atomic.Int32
		srv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, _ *http.Request) {
			attempts.Add(1)
			w.WriteHeader(http.StatusServiceUnavailable)
		}))
		defer srv.Close()

		p, err := NewProvider(Config{BaseURL: srv.URL, Token: "tok"})
		if err != nil {
			t.Fatalf("NewProvider: %v", err)
		}

		err = p.Send(context.Background(), "+989123456789", "sms", "12345")
		if !errors.Is(err, ErrDeliveryUnavailable) {
			t.Fatalf("expected ErrDeliveryUnavailable, got %v", err)
		}
		if got := attempts.Load(); got != 2 {
			t.Fatalf("expected 2 attempts, got %d", got)
		}
	})
}

func TestProvider_Send_TimeoutRetriesOnceAndFails(t *testing.T) {
	var attempts atomic.Int32
	srv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		attempts.Add(1)
		select {
		case <-time.After(200 * time.Millisecond):
			w.WriteHeader(http.StatusOK)
		case <-r.Context().Done():
		}
	}))
	defer srv.Close()

	p, err := NewProvider(Config{
		BaseURL: srv.URL,
		Token:   "tok",
		Timeout: 40 * time.Millisecond,
	})
	if err != nil {
		t.Fatalf("NewProvider: %v", err)
	}

	err = p.Send(context.Background(), "+989123456789", "sms", "12345")
	if !errors.Is(err, ErrDeliveryUnavailable) {
		t.Fatalf("expected ErrDeliveryUnavailable on timeout, got %v", err)
	}
	if got := attempts.Load(); got != 2 {
		t.Fatalf("expected 2 attempts on timeout, got %d", got)
	}
}

func TestProvider_Send_UnsupportedChannelRejectedWithoutHTTP(t *testing.T) {
	var attempts atomic.Int32
	srv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, _ *http.Request) {
		attempts.Add(1)
		w.WriteHeader(http.StatusOK)
	}))
	defer srv.Close()

	p, err := NewProvider(Config{BaseURL: srv.URL, Token: "tok"})
	if err != nil {
		t.Fatalf("NewProvider: %v", err)
	}

	err = p.Send(context.Background(), "+989123456789", "carrier-pigeon", "12345")
	if !errors.Is(err, ErrDeliveryRejected) {
		t.Fatalf("expected ErrDeliveryRejected, got %v", err)
	}
	if got := attempts.Load(); got != 0 {
		t.Fatalf("expected 0 HTTP attempts for unsupported channel, got %d", got)
	}
}

func TestProvider_Send_LiveFerzResponseShapes(t *testing.T) {
	t.Run("200 accepted with request_id logs request_id", func(t *testing.T) {
		srv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, _ *http.Request) {
			w.Header().Set("Content-Type", "application/json")
			w.WriteHeader(http.StatusOK)
			_, _ = w.Write([]byte(`{"status":200,"request_id":"bdbadd2a-51bd-457d-bcc5-56bb9d0dd047","code":"ACCEPTED"}`))
		}))
		defer srv.Close()

		var logBuf bytes.Buffer
		logger := slog.New(slog.NewJSONHandler(&logBuf, nil))
		p, err := NewProvider(Config{BaseURL: srv.URL, Token: "tok", Logger: logger})
		if err != nil {
			t.Fatalf("NewProvider: %v", err)
		}

		if err := p.Send(context.Background(), "+989123456789", "sms", "12345"); err != nil {
			t.Fatalf("Send: %v", err)
		}
		if !strings.Contains(logBuf.String(), "bdbadd2a-51bd-457d-bcc5-56bb9d0dd047") {
			t.Fatalf("expected log to contain request_id, got %s", logBuf.String())
		}
	})

	errorCases := []struct {
		name   string
		status int
		body   string
	}{
		{
			name:   "400 D01 invalid destination does not retry",
			status: http.StatusBadRequest,
			body:   `{"message":"invalid","status":400,"track_id":"12709927-a80a-44a6-a50a-f5273741054c","error":{"code":"D01","detail":"Invalid phone number format"}}`,
		},
		{
			name:   "403 T02 invalid token does not retry",
			status: http.StatusForbidden,
			body:   `{"message":"forbidden","status":403,"track_id":"acc8d679-6ad3-46c5-9d81-db686c2bd9e7","error":{"code":"T02","detail":"Token is not usable"}}`,
		},
	}

	for _, tc := range errorCases {
		t.Run(tc.name, func(t *testing.T) {
			var attempts atomic.Int32
			srv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, _ *http.Request) {
				attempts.Add(1)
				w.Header().Set("Content-Type", "application/json")
				w.WriteHeader(tc.status)
				_, _ = w.Write([]byte(tc.body))
			}))
			defer srv.Close()

			p, err := NewProvider(Config{BaseURL: srv.URL, Token: "tok"})
			if err != nil {
				t.Fatalf("NewProvider: %v", err)
			}

			err = p.Send(context.Background(), "+989123456789", "sms", "12345")
			if !errors.Is(err, ErrDeliveryRejected) {
				t.Fatalf("expected ErrDeliveryRejected, got %v", err)
			}
			if got := attempts.Load(); got != 1 {
				t.Fatalf("expected 1 attempt, got %d", got)
			}
		})
	}
}

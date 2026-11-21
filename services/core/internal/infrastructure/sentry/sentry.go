// Package sentry wires the optional Sentry error tracker (FR-053, FR-056).
//
// The tracker is off unless SENTRY_DSN is set; every function here is safe to
// call when it is off. Events never carry request data (bodies, headers,
// cookies, query strings), and every string that remains goes through the same
// redaction as the logs.
package sentry

import (
	"fmt"
	"time"

	sentrygo "github.com/getsentry/sentry-go"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/infrastructure/crypto"
)

const flushTimeout = 2 * time.Second

// Options configures Init.
type Options struct {
	// DSN is the Sentry DSN. Empty disables error tracking.
	DSN string
	// Environment is the APP_ENV value (local, ci, staging, production).
	Environment string
	// Service distinguishes backend events from AI and mobile ones
	// (for example "core-api" or "core-worker").
	Service string
}

// Init starts the Sentry client when a DSN is configured. It returns a flush
// function to call before exit; the function is never nil. An error means the
// DSN was rejected and the service should keep running without tracking.
func Init(opts Options) (flush func(), err error) {
	noop := func() {}
	if opts.DSN == "" {
		return noop, nil
	}
	if err := sentrygo.Init(clientOptions(opts)); err != nil {
		return noop, fmt.Errorf("sentry init: %w", err)
	}
	sentrygo.ConfigureScope(func(scope *sentrygo.Scope) {
		scope.SetTag("service", opts.Service)
	})
	return func() { sentrygo.Flush(flushTimeout) }, nil
}

// clientOptions leaves the SDK's PII collection at its default (off) and
// relies on ScrubEvent as the second line of defence.
func clientOptions(opts Options) sentrygo.ClientOptions {
	return sentrygo.ClientOptions{
		Dsn:              opts.DSN,
		Environment:      opts.Environment,
		AttachStacktrace: true,
		BeforeSend:       ScrubEvent,
	}
}

// ScrubEvent is the BeforeSend hook. It drops all request data, the server
// name and everything on the user except the ID, and redacts the free-text
// parts of the event. It never discards the event itself.
func ScrubEvent(event *sentrygo.Event, _ *sentrygo.EventHint) *sentrygo.Event {
	if event == nil {
		return nil
	}
	event.Request = nil
	event.ServerName = ""
	event.User = sentrygo.User{ID: event.User.ID}

	event.Message = crypto.RedactCryptoAddresses(event.Message)
	for i := range event.Exception {
		event.Exception[i].Value = crypto.RedactCryptoAddresses(event.Exception[i].Value)
	}
	for _, c := range event.Contexts {
		for k, v := range c {
			c[k] = redactValue(v)
		}
	}
	for k, v := range event.Tags {
		event.Tags[k] = crypto.RedactCryptoAddresses(v)
	}
	for _, b := range event.Breadcrumbs {
		if b == nil {
			continue
		}
		b.Message = crypto.RedactCryptoAddresses(b.Message)
		for k, v := range b.Data {
			b.Data[k] = redactValue(v)
		}
	}
	return event
}

func redactValue(v any) any {
	switch val := v.(type) {
	case string:
		return crypto.RedactCryptoAddresses(val)
	case map[string]any:
		out := make(map[string]any, len(val))
		for k, item := range val {
			out[k] = redactValue(item)
		}
		return out
	case []any:
		out := make([]any, len(val))
		for i, item := range val {
			out[i] = redactValue(item)
		}
		return out
	case []string:
		out := make([]string, len(val))
		for i, item := range val {
			out[i] = crypto.RedactCryptoAddresses(item)
		}
		return out
	default:
		return v
	}
}

// ReportPanic reports a recovered 5xx panic. requestID and route (the URL
// template such as /v1/items/:id, never the concrete URL) become tags. It does
// nothing when error tracking is off.
func ReportPanic(rec any, requestID, route string) {
	reportPanic(sentrygo.CurrentHub().Clone(), rec, requestID, route)
}

func reportPanic(hub *sentrygo.Hub, rec any, requestID, route string) {
	if hub == nil || hub.Client() == nil {
		return
	}
	hub.WithScope(func(scope *sentrygo.Scope) {
		scope.SetTag("request_id", requestID)
		scope.SetTag("route", route)
		hub.Recover(rec)
	})
}

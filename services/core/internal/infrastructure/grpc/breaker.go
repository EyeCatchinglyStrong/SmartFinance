// Package grpc holds the outbound gRPC adapters of core-api. This file is the
// circuit breaker that guards calls to the AI service (feature 007, T018).
package grpc

import (
	"context"
	"errors"
	"time"

	"github.com/sony/gobreaker/v2"
)

// ErrCircuitOpen is returned without calling the AI service while the breaker
// is open or while a half-open probe is already in flight. Callers map it to
// `level=none` so the client falls back to on-device classification.
var ErrCircuitOpen = errors.New("ai circuit breaker is open")

const (
	// DefaultMaxConsecutiveFailures is the number of failures in a row that
	// opens the breaker (007 T018: 5 failures).
	DefaultMaxConsecutiveFailures = 5
	// DefaultOpenTimeout is how long the breaker stays open before it lets a
	// single probe through (007 T018: 30 s).
	DefaultOpenTimeout = 30 * time.Second
)

// State is the breaker state. The numeric values are what the `ai_circuit_state`
// gauge exports: 0 closed, 1 half-open, 2 open.
type State int

// Breaker states.
const (
	StateClosed   State = 0
	StateHalfOpen State = 1
	StateOpen     State = 2
)

func (s State) String() string {
	switch s {
	case StateClosed:
		return "closed"
	case StateHalfOpen:
		return "half-open"
	case StateOpen:
		return "open"
	default:
		return "unknown"
	}
}

// BreakerConfig configures a Breaker. Zero values select the defaults above.
type BreakerConfig struct {
	// Name identifies the breaker in state-change callbacks.
	Name string
	// MaxConsecutiveFailures opens the breaker. Default 5.
	MaxConsecutiveFailures uint32
	// OpenTimeout is the time spent open before probing. Default 30 s.
	OpenTimeout time.Duration
	// IsFailure decides whether an error counts against the AI service. The
	// default counts every error except context cancellation, because a caller
	// that gave up says nothing about the service's health. Pass a function
	// that only counts gRPC Unavailable and DeadlineExceeded to ignore
	// application errors such as InvalidArgument.
	IsFailure func(err error) bool
	// OnStateChange is called on every transition, for the ai_circuit_state
	// gauge and logging. It must not block.
	OnStateChange func(name string, from, to State)
}

// Breaker wraps a call to the AI service with a circuit breaker.
type Breaker struct {
	cb *gobreaker.CircuitBreaker[any]
}

// NewBreaker builds a Breaker from cfg.
func NewBreaker(cfg BreakerConfig) *Breaker {
	maxFails := cfg.MaxConsecutiveFailures
	if maxFails == 0 {
		maxFails = DefaultMaxConsecutiveFailures
	}
	timeout := cfg.OpenTimeout
	if timeout <= 0 {
		timeout = DefaultOpenTimeout
	}
	isFailure := cfg.IsFailure
	if isFailure == nil {
		isFailure = defaultIsFailure
	}

	b := &Breaker{}
	b.cb = gobreaker.NewCircuitBreaker[any](gobreaker.Settings{
		Name:        cfg.Name,
		MaxRequests: 1, // one probe while half-open
		Timeout:     timeout,
		ReadyToTrip: func(c gobreaker.Counts) bool {
			return c.ConsecutiveFailures >= maxFails
		},
		IsSuccessful: func(err error) bool {
			return err == nil || !isFailure(err)
		},
		OnStateChange: func(name string, from, to gobreaker.State) {
			if cfg.OnStateChange != nil {
				cfg.OnStateChange(name, fromGobreaker(from), fromGobreaker(to))
			}
		},
	})
	return b
}

// Execute runs fn unless the breaker is open. While open (and during an
// in-flight half-open probe) it returns ErrCircuitOpen without calling fn.
// fn's own error is returned unchanged.
func (b *Breaker) Execute(ctx context.Context, fn func(ctx context.Context) error) error {
	_, err := b.cb.Execute(func() (any, error) {
		return nil, fn(ctx)
	})
	if errors.Is(err, gobreaker.ErrOpenState) || errors.Is(err, gobreaker.ErrTooManyRequests) {
		return ErrCircuitOpen
	}
	return err
}

// State returns the current state (for the ai_circuit_state gauge).
func (b *Breaker) State() State {
	return fromGobreaker(b.cb.State())
}

func defaultIsFailure(err error) bool {
	return !errors.Is(err, context.Canceled)
}

func fromGobreaker(s gobreaker.State) State {
	switch s {
	case gobreaker.StateClosed:
		return StateClosed
	case gobreaker.StateHalfOpen:
		return StateHalfOpen
	default:
		return StateOpen
	}
}

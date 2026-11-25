package grpc

import (
	"context"
	"errors"
	"sync"
	"testing"
	"time"
)

var errBoom = errors.New("boom")

func fail(context.Context) error { return errBoom }
func ok(context.Context) error   { return nil }

func TestBreaker_OpensAfterFiveConsecutiveFailures(t *testing.T) {
	b := NewBreaker(BreakerConfig{Name: "ai"})
	calls := 0
	failing := func(ctx context.Context) error { calls++; return fail(ctx) }

	for i := 0; i < 4; i++ {
		if err := b.Execute(context.Background(), failing); !errors.Is(err, errBoom) {
			t.Fatalf("call %d: want errBoom, got %v", i, err)
		}
	}
	if b.State() != StateClosed {
		t.Fatalf("after 4 failures state = %s, want closed", b.State())
	}

	if err := b.Execute(context.Background(), failing); !errors.Is(err, errBoom) {
		t.Fatalf("5th call: want errBoom, got %v", err)
	}
	if b.State() != StateOpen {
		t.Fatalf("after 5 failures state = %s, want open", b.State())
	}

	err := b.Execute(context.Background(), failing)
	if !errors.Is(err, ErrCircuitOpen) {
		t.Fatalf("open breaker: want ErrCircuitOpen, got %v", err)
	}
	if calls != 5 {
		t.Fatalf("fn must not run while open: calls = %d, want 5", calls)
	}
}

func TestBreaker_SuccessResetsTheFailureStreak(t *testing.T) {
	b := NewBreaker(BreakerConfig{Name: "ai"})
	for round := 0; round < 3; round++ {
		for i := 0; i < 4; i++ {
			_ = b.Execute(context.Background(), fail)
		}
		if err := b.Execute(context.Background(), ok); err != nil {
			t.Fatalf("success call returned %v", err)
		}
	}
	if b.State() != StateClosed {
		t.Fatalf("state = %s, want closed (failures were never consecutive)", b.State())
	}
}

func TestBreaker_HalfOpenProbeClosesOnSuccess(t *testing.T) {
	b := NewBreaker(BreakerConfig{Name: "ai", MaxConsecutiveFailures: 2, OpenTimeout: 40 * time.Millisecond})
	_ = b.Execute(context.Background(), fail)
	_ = b.Execute(context.Background(), fail)
	if b.State() != StateOpen {
		t.Fatalf("state = %s, want open", b.State())
	}

	time.Sleep(80 * time.Millisecond)
	if b.State() != StateHalfOpen {
		t.Fatalf("after timeout state = %s, want half-open", b.State())
	}
	if err := b.Execute(context.Background(), ok); err != nil {
		t.Fatalf("probe returned %v", err)
	}
	if b.State() != StateClosed {
		t.Fatalf("after good probe state = %s, want closed", b.State())
	}
}

func TestBreaker_HalfOpenProbeFailureReopens(t *testing.T) {
	b := NewBreaker(BreakerConfig{Name: "ai", MaxConsecutiveFailures: 2, OpenTimeout: 40 * time.Millisecond})
	_ = b.Execute(context.Background(), fail)
	_ = b.Execute(context.Background(), fail)
	time.Sleep(80 * time.Millisecond)

	if err := b.Execute(context.Background(), fail); !errors.Is(err, errBoom) {
		t.Fatalf("probe: want errBoom, got %v", err)
	}
	if b.State() != StateOpen {
		t.Fatalf("after failed probe state = %s, want open", b.State())
	}
}

func TestBreaker_OnlyOneProbeWhileHalfOpen(t *testing.T) {
	b := NewBreaker(BreakerConfig{Name: "ai", MaxConsecutiveFailures: 1, OpenTimeout: 40 * time.Millisecond})
	_ = b.Execute(context.Background(), fail)
	time.Sleep(80 * time.Millisecond)

	started := make(chan struct{})
	release := make(chan struct{})
	var wg sync.WaitGroup
	wg.Add(1)
	go func() {
		defer wg.Done()
		_ = b.Execute(context.Background(), func(context.Context) error {
			close(started)
			<-release
			return nil
		})
	}()
	<-started

	err := b.Execute(context.Background(), ok)
	if !errors.Is(err, ErrCircuitOpen) {
		t.Errorf("second caller during probe: want ErrCircuitOpen, got %v", err)
	}
	close(release)
	wg.Wait()
}

func TestBreaker_CancelledCallsDoNotCount(t *testing.T) {
	b := NewBreaker(BreakerConfig{Name: "ai", MaxConsecutiveFailures: 2})
	cancelled := func(context.Context) error { return context.Canceled }
	for i := 0; i < 10; i++ {
		if err := b.Execute(context.Background(), cancelled); !errors.Is(err, context.Canceled) {
			t.Fatalf("want context.Canceled, got %v", err)
		}
	}
	if b.State() != StateClosed {
		t.Fatalf("state = %s, want closed", b.State())
	}
}

func TestBreaker_CustomIsFailure(t *testing.T) {
	errApp := errors.New("invalid argument")
	b := NewBreaker(BreakerConfig{
		Name:                   "ai",
		MaxConsecutiveFailures: 2,
		IsFailure:              func(err error) bool { return !errors.Is(err, errApp) },
	})
	for i := 0; i < 5; i++ {
		_ = b.Execute(context.Background(), func(context.Context) error { return errApp })
	}
	if b.State() != StateClosed {
		t.Fatalf("application errors must not open the breaker, state = %s", b.State())
	}
}

func TestBreaker_OnStateChangeReportsTransitions(t *testing.T) {
	type tr struct {
		name     string
		from, to State
	}
	var mu sync.Mutex
	var got []tr
	b := NewBreaker(BreakerConfig{
		Name:                   "ai",
		MaxConsecutiveFailures: 1,
		OpenTimeout:            40 * time.Millisecond,
		OnStateChange: func(name string, from, to State) {
			mu.Lock()
			defer mu.Unlock()
			got = append(got, tr{name, from, to})
		},
	})
	_ = b.Execute(context.Background(), fail)
	time.Sleep(80 * time.Millisecond)
	_ = b.Execute(context.Background(), ok)

	mu.Lock()
	defer mu.Unlock()
	want := []tr{
		{"ai", StateClosed, StateOpen},
		{"ai", StateOpen, StateHalfOpen},
		{"ai", StateHalfOpen, StateClosed},
	}
	if len(got) != len(want) {
		t.Fatalf("transitions = %v, want %v", got, want)
	}
	for i := range want {
		if got[i] != want[i] {
			t.Errorf("transition %d = %v, want %v", i, got[i], want[i])
		}
	}
}

func TestState_StringAndGaugeValues(t *testing.T) {
	cases := map[State]struct {
		s string
		n int
	}{
		StateClosed:   {"closed", 0},
		StateHalfOpen: {"half-open", 1},
		StateOpen:     {"open", 2},
	}
	for st, want := range cases {
		if st.String() != want.s || int(st) != want.n {
			t.Errorf("state %d: String=%q value=%d, want %q/%d", st, st.String(), int(st), want.s, want.n)
		}
	}
	if State(9).String() != "unknown" {
		t.Error("unknown state should print unknown")
	}
}

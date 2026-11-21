package persistence

import (
	"context"
	"database/sql"
	"errors"
	"testing"
	"time"

	"github.com/jackc/pgx/v5/pgconn"

	"github.com/EyeCatchinglyStrong/SmartFinance/services/core/internal/domain/ports"
)

type stubUoW struct {
	isolations []sql.IsolationLevel
	fn         func(sql.IsolationLevel) error
	curLevel   sql.IsolationLevel
}

func (s *stubUoW) Factory() ports.RepositoryFactory { return nil }

func (s *stubUoW) WithIsolation(level sql.IsolationLevel) ports.UnitOfWork {
	cp := *s
	cp.curLevel = level
	return &cp
}

func (s *stubUoW) WithTransaction(fn func(ports.RepositoryFactory) error) error {
	s.isolations = append(s.isolations, s.curLevel)
	if s.fn != nil {
		return s.fn(s.curLevel)
	}
	return fn(nil)
}

func TestRunInTx_SuccessAndIsolation(t *testing.T) {
	u := &stubUoW{}
	var seen []sql.IsolationLevel
	base := &stubUoW{
		fn: func(lvl sql.IsolationLevel) error {
			seen = append(seen, lvl)
			return nil
		},
	}
	_ = u

	err := RunInTx(context.Background(), base, TxOptions{
		Isolation: sql.LevelRepeatableRead,
		BaseDelay: time.Millisecond,
	}, func(ports.RepositoryFactory) error {
		return nil
	})
	if err != nil {
		t.Fatalf("unexpected error: %v", err)
	}
	if len(seen) != 1 || seen[0] != sql.LevelRepeatableRead {
		t.Fatalf("expected 1 call at RepeatableRead, got %+v", seen)
	}
}

func TestRunInTx_RetriesSerializationAndDeadlock(t *testing.T) {
	for _, code := range []string{"40001", "40P01"} {
		t.Run(code, func(t *testing.T) {
			attempts := 0
			u := &stubUoW{
				fn: func(sql.IsolationLevel) error {
					attempts++
					if attempts < 3 {
						return &pgconn.PgError{Code: code}
					}
					return nil
				},
			}
			err := RunInTx(context.Background(), u, TxOptions{
				Isolation:  sql.LevelRepeatableRead,
				MaxRetries: 3,
				BaseDelay:  time.Millisecond,
			}, func(ports.RepositoryFactory) error { return nil })
			if err != nil {
				t.Fatalf("expected success after retries for %s, got %v", code, err)
			}
			if attempts != 3 {
				t.Fatalf("expected 3 attempts, got %d", attempts)
			}
		})
	}
}

func TestRunInTx_ExhaustsRetries(t *testing.T) {
	attempts := 0
	u := &stubUoW{
		fn: func(sql.IsolationLevel) error {
			attempts++
			return &pgconn.PgError{Code: "40001"}
		},
	}
	err := RunInTx(context.Background(), u, TxOptions{
		MaxRetries: 3,
		BaseDelay:  time.Millisecond,
	}, func(ports.RepositoryFactory) error { return nil })
	if err == nil {
		t.Fatal("expected error after exhausting retries")
	}
	if attempts != 4 { // 1 initial + 3 retries
		t.Fatalf("expected 4 total attempts, got %d", attempts)
	}
}

func TestRunInTx_DoesNotRetryNonRetryableError(t *testing.T) {
	for _, tc := range []struct {
		name string
		err  error
	}{
		{"unique_violation", &pgconn.PgError{Code: "23505"}},
		{"generic_error", errors.New("boom")},
	} {
		t.Run(tc.name, func(t *testing.T) {
			attempts := 0
			u := &stubUoW{
				fn: func(sql.IsolationLevel) error {
					attempts++
					return tc.err
				},
			}
			err := RunInTx(context.Background(), u, TxOptions{
				MaxRetries: 3,
				BaseDelay:  time.Millisecond,
			}, func(ports.RepositoryFactory) error { return nil })
			if !errors.Is(err, tc.err) {
				t.Fatalf("expected %v, got %v", tc.err, err)
			}
			if attempts != 1 {
				t.Fatalf("expected 1 attempt (no retry), got %d", attempts)
			}
		})
	}
}

func TestRunInTx_ContextCancelledDuringBackoff(t *testing.T) {
	ctx, cancel := context.WithCancel(context.Background())
	attempts := 0
	u := &stubUoW{
		fn: func(sql.IsolationLevel) error {
			attempts++
			cancel()
			return &pgconn.PgError{Code: "40001"}
		},
	}
	err := RunInTx(ctx, u, TxOptions{
		MaxRetries: 3,
		BaseDelay:  50 * time.Millisecond,
	}, func(ports.RepositoryFactory) error { return nil })
	if !errors.Is(err, context.Canceled) {
		t.Fatalf("expected context.Canceled, got %v", err)
	}
	if attempts != 1 {
		t.Fatalf("expected 1 attempt before cancel, got %d", attempts)
	}
}

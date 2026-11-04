"""Circuit breaker and token budget used by the gateway."""

import threading
import time
from collections.abc import Callable
from datetime import UTC, date, datetime
from enum import StrEnum

Clock = Callable[[], float]


class BreakerState(StrEnum):
    CLOSED = "closed"
    OPEN = "open"
    HALF_OPEN = "half_open"


class CircuitBreaker:
    """Stops calling a failing provider for ``open_s`` after ``failure_threshold``
    consecutive failures, then lets one trial call through (half-open)."""

    def __init__(
        self, failure_threshold: int, open_s: float, clock: Clock = time.monotonic
    ) -> None:
        self._threshold = failure_threshold
        self._open_s = open_s
        self._clock = clock
        self._failures = 0
        self._opened_at: float | None = None
        self._trial_in_flight = False
        self._lock = threading.Lock()

    @property
    def state(self) -> BreakerState:
        if self._opened_at is None:
            return BreakerState.CLOSED
        if self._clock() - self._opened_at >= self._open_s:
            return BreakerState.HALF_OPEN
        return BreakerState.OPEN

    def allow(self) -> bool:
        with self._lock:
            state = self.state
            if state is BreakerState.CLOSED:
                return True
            if state is BreakerState.HALF_OPEN and not self._trial_in_flight:
                self._trial_in_flight = True
                return True
            return False

    def record_success(self) -> None:
        with self._lock:
            self._failures = 0
            self._opened_at = None
            self._trial_in_flight = False

    def record_failure(self) -> None:
        with self._lock:
            self._trial_in_flight = False
            if self._opened_at is not None:
                self._opened_at = self._clock()  # failed trial: stay open longer
                return
            self._failures += 1
            if self._failures >= self._threshold:
                self._opened_at = self._clock()


def _utc_today() -> date:
    return datetime.now(UTC).date()


class TokenBudget:
    """Daily token cap (UTC days). Reserve before a call, settle after it.

    Reserving the estimate up front means concurrent calls cannot overshoot the cap
    by more than one estimate's error. A budget of 0 disables the LLM entirely.
    """

    def __init__(self, daily_tokens: int, today: Callable[[], date] = _utc_today) -> None:
        self._daily = daily_tokens
        self._today = today
        self._day = today()
        self._used = 0
        self._lock = threading.Lock()

    @property
    def used(self) -> int:
        with self._lock:
            self._roll()
            return self._used

    @property
    def remaining(self) -> int:
        return max(0, self._daily - self.used)

    def _roll(self) -> None:
        today = self._today()
        if today != self._day:
            self._day, self._used = today, 0

    def try_reserve(self, tokens: int) -> bool:
        with self._lock:
            self._roll()
            if self._used + tokens > self._daily:
                return False
            self._used += tokens
            return True

    def settle(self, reserved: int, actual: int) -> None:
        """Replace a reservation with the real usage (or release it with actual=0)."""
        with self._lock:
            self._roll()
            self._used = max(0, self._used - reserved + actual)

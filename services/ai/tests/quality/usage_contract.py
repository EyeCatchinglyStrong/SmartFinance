"""What a call log has to answer for the quality dashboard. Run on the in-memory store and on
Postgres."""

from datetime import UTC, datetime, timedelta

import pytest

from smartfinance_ai.pipeline.call_log import (
    CallLogEntry,
    CallLogStore,
    FeedbackEntry,
    LlmCallEntry,
    LogRow,
    RequestEntry,
    Usage,
)

HOUR = datetime(2027, 1, 1, 12, tzinfo=UTC)
NOW = HOUR + timedelta(minutes=30)
BOUNDS = (0.80, 0.95)


def answer(
    level: str = "dictionary",
    confidence: float = 0.97,
    *,
    decision: str = "auto_accept",
    at: datetime = HOUR,
) -> CallLogEntry:
    return CallLogEntry(
        at, "x", "x", "debit", None, "", "", "", "", decision, level, "", confidence, "", ""
    )


def one_of_each(at: datetime) -> list[LogRow]:
    return [
        answer(at=at),
        RequestEntry(at, 24),
        LlmCallEntry(at, "transaction_categories", "model-x", 1_000, 50, 97_500),
        FeedbackEntry(at, "llm", confirmed=True),
        FeedbackEntry(at, "llm", confirmed=False),
    ]


class UsageContract:
    @pytest.fixture
    def log(self) -> CallLogStore:
        raise NotImplementedError

    def test_an_empty_log_has_nothing_to_tell(self, log: CallLogStore) -> None:
        assert log.usage(HOUR, NOW, BOUNDS) == Usage((0, 0, 0), 0, 0, 0, 0)

    def test_it_counts_what_is_in_the_window(self, log: CallLogStore) -> None:
        since = HOUR - timedelta(hours=24)
        for at in (since - timedelta(hours=1), since, HOUR, HOUR + timedelta(hours=1)):
            log.write(one_of_each(at))

        assert log.usage(since, NOW, BOUNDS) == Usage(
            confidence=(0, 0, 2), p95_ms=24, llm_micro_cents=195_000, confirmed=2, corrected=2
        )

    def test_a_bound_belongs_to_the_bucket_above_it(self, log: CallLogStore) -> None:
        log.write([answer(confidence=c) for c in (0.0, 0.79, 0.80, 0.90, 0.94, 0.95, 1.0)])

        assert log.usage(HOUR, NOW, BOUNDS).confidence == (2, 3, 2)

    @pytest.mark.parametrize(("calls", "p95"), [(1, 1), (19, 19), (20, 19), (21, 20), (100, 95)])
    def test_p95_is_what_19_of_20_calls_stayed_within(
        self, log: CallLogStore, calls: int, p95: int
    ) -> None:
        log.write([RequestEntry(HOUR, ms) for ms in range(calls, 0, -1)])

        assert log.usage(HOUR, NOW, BOUNDS).p95_ms == p95

    def test_the_cost_is_exact_where_a_float_would_not_be(self, log: CallLogStore) -> None:
        most = 2**53
        log.write([LlmCallEntry(HOUR, "p", "m", 1, 1, cost) for cost in (most, 1)])

        assert log.usage(HOUR, NOW, BOUNDS).llm_micro_cents == most + 1

    def test_old_rows_of_every_kind_are_purged(self, log: CallLogStore) -> None:
        old = HOUR - timedelta(hours=1)
        log.write([*one_of_each(old), *one_of_each(HOUR)])

        assert log.purge_before(HOUR) == 5

        assert log.usage(old, NOW, BOUNDS) == log.usage(HOUR, NOW, BOUNDS)
        assert log.purge_before(HOUR) == 0

"""The 30-day log of classification calls (architecture §9.1).

One row per item the cascade classified: the input after the PII gate, and the answer with
its provenance. It is what makes a bad answer debuggable after the fact, and the raw
material for the next labeled dataset.

It stays user-agnostic, like the service (G1). A row has no item, request, job, or trace id,
and its time is cut to the hour, so rows of one request cannot be told apart from rows of
others and joined back into one person's spending. ``user.deleted`` has nothing to erase:
no row can be connected to a contributor.

Logging never affects classification. The request path only appends to a bounded buffer,
and a background task writes it. Entries that do not fit, or whose write fails, are dropped
and counted, not retried: losing a few rows is better than holding memory during an outage.
"""

import asyncio
import logging
import threading
from collections import Counter
from collections.abc import Iterable, Sequence
from dataclasses import dataclass
from datetime import UTC, datetime
from typing import Protocol

from smartfinance_ai.observability.metrics import CALL_LOG_ENTRIES
from smartfinance_ai.pipeline.types import Decision, Level, Prediction, PreparedItem
from smartfinance_ai.privacy import redact

logger = logging.getLogger(__name__)

# Free-form fields core passes through. Real values are short ("bank-melli", "fa-IR").
_MAX_LABEL_CHARS = 64
_MAX_INT4 = 2**31 - 1


@dataclass(frozen=True, slots=True)
class CallLogEntry:
    logged_at: datetime  # to the hour, see above
    merchant_text: str  # after the PII gate
    merchant_key: str
    direction: str
    amount_bucket: int | None
    bank_id: str
    transaction_type: str
    channel: str
    locale: str
    decision: str
    level: str
    category_id: str
    confidence: float
    model_id: str
    prompt_version: str


@dataclass(frozen=True, slots=True)
class Tally:
    """How many items one level answered with one decision, over some window.

    The grouping a store can do cheaply; the rates come from ``quality.report``.
    ``confidence_sum`` is summed, not averaged, so windows can be added together.
    """

    level: str
    decision: str
    items: int
    confidence_sum: float


@dataclass(frozen=True, slots=True)
class LabelCandidate:
    """One merchant key worth a human label, and what the cascade made of it.

    ``reason`` is the most valuable one that applies to any of the key's rows, per
    ``REASONS``. The descriptive fields are the most common value seen for that key,
    since one merchant can be answered by different levels on different days.
    """

    merchant_key: str
    merchant_text: str
    occurrences: int
    reason: str
    direction: str
    transaction_type: str
    category_id: str  # what the cascade settled on, "" when it had nothing
    mean_confidence: float


class CallLogStore(Protocol):
    def write(self, entries: Sequence[CallLogEntry]) -> None: ...

    def purge_before(self, cutoff: datetime) -> int: ...

    def tally(self, since: datetime, until: datetime) -> list[Tally]:
        """Group ``[since, until)`` by level and decision. At most one row per pair."""
        ...

    def label_candidates(
        self, since: datetime, until: datetime, *, min_occurrences: int, limit: int
    ) -> list[LabelCandidate]:
        """Merchant keys in ``[since, until)`` the cascade did not answer for free.

        Everything the dictionary or cache auto-accepted is already known, so only
        uncategorized items, suggestions, and LLM answers come back. Most frequent first.
        """
        ...


class InMemoryCallLogStore:
    """For tests and local runs. ``storage.PostgresCallLog`` is the production one."""

    def __init__(self) -> None:
        self.entries: list[CallLogEntry] = []

    def write(self, entries: Sequence[CallLogEntry]) -> None:
        self.entries.extend(entries)

    def purge_before(self, cutoff: datetime) -> int:
        kept = [e for e in self.entries if e.logged_at >= cutoff]
        purged = len(self.entries) - len(kept)
        self.entries = kept
        return purged

    def tally(self, since: datetime, until: datetime) -> list[Tally]:
        grouped: dict[tuple[str, str], list[float]] = {}
        for entry in self.entries:
            if since <= entry.logged_at < until:
                grouped.setdefault((entry.level, entry.decision), []).append(entry.confidence)
        return [
            Tally(level, decision, len(scores), sum(scores))
            for (level, decision), scores in grouped.items()
        ]

    def label_candidates(
        self, since: datetime, until: datetime, *, min_occurrences: int, limit: int
    ) -> list[LabelCandidate]:
        grouped: dict[str, list[tuple[CallLogEntry, str]]] = {}
        for entry in self.entries:
            reason = needs_label(entry.decision, entry.level)
            if reason is not None and since <= entry.logged_at < until:
                grouped.setdefault(entry.merchant_key, []).append((entry, reason))
        candidates = [
            LabelCandidate(
                merchant_key=key,
                merchant_text=_most_common(e.merchant_text for e, _ in rows),
                occurrences=len(rows),
                reason=_best_reason(reason for _, reason in rows),
                direction=_most_common(e.direction for e, _ in rows),
                transaction_type=_most_common(e.transaction_type for e, _ in rows),
                category_id=_most_common(e.category_id for e, _ in rows),
                mean_confidence=sum(e.confidence for e, _ in rows) / len(rows),
            )
            for key, rows in grouped.items()
            if len(rows) >= min_occurrences
        ]
        candidates.sort(key=lambda c: (-c.occurrences, c.merchant_key))
        return candidates[:limit]


# Why an answer is worth a human label, most valuable to the labeller first. A key that
# matches several takes the first: a merchant that was sometimes uncategorized is a
# coverage gap even if the LLM later guessed it.
#
# 1. uncategorized  the cascade had no answer at all, a coverage gap.
# 2. llm            answered, but paying for tokens every time. A label makes it a
#                   dictionary entry, which serves the FS target of < 10% LLM share.
# 3. suggest        answered below t_auto, so the user has to confirm it by hand.
#
# A dictionary or cache auto-accept is already known and free, so it is never a candidate.
REASONS = ("uncategorized", "llm", "suggest")


def needs_label(decision: str, level: str) -> str | None:
    """Which of ``REASONS`` applies to one logged answer, or ``None`` if it was free."""
    if decision == Decision.UNCATEGORIZED:
        return "uncategorized"
    if level == Level.LLM:
        return "llm"
    if decision == Decision.SUGGEST:
        return "suggest"
    return None


def _best_reason(reasons: Iterable[str]) -> str:
    return min(reasons, key=REASONS.index)


def _most_common(values: Iterable[str]) -> str:
    return Counter(values).most_common(1)[0][0]


def _storable(text: str) -> str:
    """Postgres text refuses NUL and lone surrogates, and one such row loses its whole batch."""
    return text.replace("\x00", "").encode("utf-8", "replace").decode("utf-8")


def _label(value: str) -> str:
    """These never went through the gate, because no level reads them. This table keeps them."""
    return _storable(redact(value[:_MAX_LABEL_CHARS]).text) if value else ""


def _entry(prepared: PreparedItem, prediction: Prediction, at: datetime) -> CallLogEntry:
    item = prepared.item
    bucket = item.amount_bucket
    return CallLogEntry(
        logged_at=at,
        merchant_text=_storable(prepared.merchant_text),
        merchant_key=_storable(prepared.merchant_key),
        direction=str(item.direction),
        amount_bucket=bucket if bucket is not None and abs(bucket) <= _MAX_INT4 else None,
        bank_id=_label(item.bank_id),
        transaction_type=str(item.transaction_type),
        channel=str(item.channel),
        locale=_label(item.locale),
        decision=str(prediction.decision),
        level=str(prediction.level),
        category_id=prediction.category_id,
        confidence=prediction.confidence,
        model_id=prediction.model_id,
        prompt_version=prediction.prompt_version,
    )


class CallLog:
    def __init__(self, store: CallLogStore, *, max_buffered: int = 10_000) -> None:
        self._store = store
        self._max_buffered = max_buffered
        self._buffer: list[CallLogEntry] = []
        self._lock = threading.Lock()

    def record(self, prepared: Sequence[PreparedItem], predictions: Sequence[Prediction]) -> None:
        """Called on the request path. Never raises and never blocks on the database."""
        try:
            at = datetime.now(UTC).replace(minute=0, second=0, microsecond=0)
            entries = [_entry(p, r, at) for p, r in zip(prepared, predictions, strict=True)]
            with self._lock:
                kept = entries[: self._max_buffered - len(self._buffer)]
                self._buffer.extend(kept)
            dropped = len(entries) - len(kept)
        except Exception:
            dropped = len(predictions)
            logger.exception("call log entry not recorded")
        if dropped:
            CALL_LOG_ENTRIES.labels("dropped").inc(dropped)

    def flush(self) -> int:
        """Write what is buffered. Blocking; run it off the event loop. Returns rows written."""
        with self._lock:
            batch, self._buffer = self._buffer, []
        if not batch:
            return 0
        try:
            self._store.write(batch)
        except Exception as exc:
            CALL_LOG_ENTRIES.labels("dropped").inc(len(batch))
            # The type only: a database error can quote the row it failed on.
            logger.error(
                "call log write failed",
                extra={"entries": len(batch), "error": type(exc).__name__},
            )
            return 0
        CALL_LOG_ENTRIES.labels("written").inc(len(batch))
        return len(batch)


async def run_call_log_flusher(log: CallLog, every_s: float) -> None:
    while True:
        await asyncio.sleep(every_s)
        await asyncio.to_thread(log.flush)

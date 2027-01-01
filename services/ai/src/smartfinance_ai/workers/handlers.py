"""What ``ai-worker`` does with each event. Knows nothing about the broker.

Failures have two meanings: ``InvalidEventError`` can never succeed and goes to the
dead-letter queue at once, anything else is assumed transient and retried with backoff.

Delivery is at least once, the effect is exactly once. Slow work, which is asking the
cascade, comes first and changes nothing. Then one transaction holds the mark that the
event was handled, what it changed, and the events it caused. A crash before the commit
leaves no trace and the redelivery starts over; after it, the redelivery is skipped and
the relay publishes (``outbox_relay``).
"""

import asyncio
import logging
from collections.abc import Callable, Sequence
from contextlib import AbstractContextManager, nullcontext
from datetime import UTC, datetime, timedelta
from typing import Protocol

from smartfinance.events.v1 import events_pb2
from smartfinance_ai.induction.store import SkeletonStore
from smartfinance_ai.learning import Feedback, FeedbackAggregator, Outcome
from smartfinance_ai.pipeline import Cascade, InvalidBatchError, Item, Level, Prediction
from smartfinance_ai.pipeline.call_log import CallLogStore, FeedbackEntry, hour_of
from smartfinance_ai.server.convert import item_from_proto, prediction_to_proto
from smartfinance_ai.workers.events import (
    CLASSIFY_JOB_COMPLETED,
    CLASSIFY_JOB_REQUESTED,
    DICTIONARY_UPDATED,
    FEEDBACK_SUBMITTED,
    USER_DELETED,
    CloudEvent,
    InvalidEventError,
    new_event,
    read_payload,
)
from smartfinance_ai.workers.outbox_relay import Outbox

logger = logging.getLogger(__name__)

MAX_JOB_ITEMS = 500  # events.proto; core enforces it too
BATCH_SIZE = 50

# An HMAC-SHA256 is 32 bytes. The range allows another hash, and refuses a phone number or
# a user id, so a core bug cannot put an identifier into this schema (INV-2).
_HMAC_BYTES = range(16, 65)

_ANSWERING_LEVELS = frozenset(Level) - {Level.NONE}

# What an event changes, run inside the transaction. Returns the events it causes.
Change = Callable[[], Sequence[CloudEvent]]


class ProcessedEvents(Protocol):
    def seen(self, event_id: str) -> bool: ...

    def mark(self, event_id: str) -> bool:
        """Returns False when it was marked before."""
        ...

    def purge_before(self, cutoff: datetime) -> int: ...


class InMemoryProcessedEvents:
    def __init__(self) -> None:
        self._ids: dict[str, datetime] = {}

    def seen(self, event_id: str) -> bool:
        return event_id in self._ids

    def mark(self, event_id: str) -> bool:
        if event_id in self._ids:
            return False
        self._ids[event_id] = datetime.now(UTC)
        return True

    def purge_before(self, cutoff: datetime) -> int:
        old = [i for i, at in self._ids.items() if at < cutoff]
        for event_id in old:
            del self._ids[event_id]
        return len(old)


class Handlers:
    def __init__(
        self,
        cascade: Cascade,
        aggregator: FeedbackAggregator,
        skeletons: SkeletonStore,
        processed: ProcessedEvents,
        outbox: Outbox,
        *,
        transaction: Callable[[], AbstractContextManager[None]] = nullcontext,
        vote_retention_days: int = 180,
        skeleton_retention_days: int = 90,
        processed_retention_days: int = 30,
        outbox_retention_days: int = 7,
        call_log: CallLogStore | None = None,
        call_log_retention_days: int = 30,
    ) -> None:
        self._cascade = cascade
        self._aggregator = aggregator
        self._skeletons = skeletons
        self._processed = processed
        self.outbox = outbox
        self._transaction = transaction
        self._vote_retention = timedelta(days=vote_retention_days)
        self._skeleton_retention = timedelta(days=skeleton_retention_days)
        self._processed_retention = timedelta(days=processed_retention_days)
        self._outbox_retention = timedelta(days=outbox_retention_days)
        self._call_log = call_log
        self._call_log_retention = timedelta(days=call_log_retention_days)

    async def handle(self, event: CloudEvent) -> bool:
        """Do what ``event`` asks for, once. Returns False when it was handled before."""
        if await asyncio.to_thread(self._processed.seen, event.id):
            logger.info("duplicate event skipped", extra={"event_type": event.type})
            return False
        match event.type:
            case "classify.job.requested":
                change = await self._classify_job(event)
            case "feedback.submitted":
                change = self._feedback(event)
            case "user.deleted":
                change = self._user_deleted(event)
            case _:
                raise InvalidEventError(f"unknown event type {event.type!r}")
        return await asyncio.to_thread(self._commit, event, change)

    def _commit(self, event: CloudEvent, change: Change) -> bool:
        with self._transaction():
            if not self._processed.mark(event.id):
                return False  # another worker committed it while this one was working
            self.outbox.add(change())
        return True

    def purge_expired(self, now: datetime | None = None) -> dict[str, int]:
        """Retention (§9.1). Blocking; run it off the event loop."""
        now = now or datetime.now(UTC)
        purged = {
            "votes": self._aggregator.purge_before(now - self._vote_retention),
            "skeletons": self._skeletons.purge_before(now - self._skeleton_retention),
            "processed_events": self._processed.purge_before(now - self._processed_retention),
            "outbox_events": self.outbox.purge_published_before(now - self._outbox_retention),
        }
        if self._call_log is not None:
            purged["call_log"] = self._call_log.purge_before(now - self._call_log_retention)
        return purged

    # ------------------------------------------------------------------ events

    async def _classify_job(self, event: CloudEvent) -> Change:
        job = read_payload(event, events_pb2.ClassifyJobRequested())
        if not job.job_id:
            raise InvalidEventError("a job needs a job_id")
        if len(job.items) > MAX_JOB_ITEMS:
            raise InvalidEventError(f"at most {MAX_JOB_ITEMS} items per job")
        items = [item_from_proto(item) for item in job.items]
        ids = {item.item_id for item in items}
        if "" in ids or len(ids) != len(items):
            # The cascade checks this too, but only within one batch.
            raise InvalidEventError("every item needs its own item_id")

        predictions = await self._classify(items, allow_llm=job.allow_llm)
        completed = events_pb2.ClassifyJobCompleted(
            job_id=job.job_id, predictions=[prediction_to_proto(p) for p in predictions]
        )
        return lambda: [new_event(CLASSIFY_JOB_COMPLETED, completed, cause=event)]

    async def _classify(self, items: Sequence[Item], *, allow_llm: bool) -> list[Prediction]:
        predictions: list[Prediction] = []
        try:
            for start in range(0, len(items), BATCH_SIZE):
                batch = items[start : start + BATCH_SIZE]
                predictions += await self._cascade.classify(batch, allow_llm=allow_llm)
        except InvalidBatchError as exc:
            raise InvalidEventError(str(exc)) from exc
        return predictions

    def _feedback(self, event: CloudEvent) -> Change:
        payload = read_payload(event, events_pb2.FeedbackSubmitted())
        if not payload.merchant_text or not payload.to_category_id:
            raise InvalidEventError("feedback needs a merchant_text and a to_category_id")
        feedback = Feedback(
            merchant_text=payload.merchant_text,
            to_category=payload.to_category_id,
            contributor=_contributor(payload.contributor_hmac),
        )
        verdict = _verdict(payload)

        def change() -> Sequence[CloudEvent]:
            result = self._aggregator.submit(feedback)
            logger.info("feedback processed", extra={"outcome": str(result.outcome)})
            if self._call_log is not None and verdict and result.outcome is not Outcome.IGNORED:
                self._call_log.write([verdict])
            if result.change is None:
                return []
            updated = events_pb2.DictionaryUpdated(dictionary_version=result.change.entry.version)
            return [new_event(DICTIONARY_UPDATED, updated, cause=event)]

        return change

    def _user_deleted(self, event: CloudEvent) -> Change:
        payload = read_payload(event, events_pb2.UserDeleted())
        contributor = _contributor(payload.contributor_hmac)

        def change() -> Sequence[CloudEvent]:
            erased = self._aggregator.forget_contributor(contributor)
            logger.info("contributor erased", extra={"votes": erased})
            return []

        return change


def _verdict(feedback: events_pb2.FeedbackSubmitted) -> FeedbackEntry | None:
    """What the user made of the cascade's answer. None when it was not the cascade's: the
    device's own rules, a category the user had picked, or no category at all."""
    if not feedback.from_category_id or feedback.from_level not in _ANSWERING_LEVELS:
        return None
    return FeedbackEntry(
        logged_at=hour_of(datetime.now(UTC)),
        level=feedback.from_level,
        confirmed=feedback.from_category_id == feedback.to_category_id,
    )


def _contributor(hmac: bytes) -> str:
    """The form votes are stored under. The wire has raw bytes, the table hex."""
    if len(hmac) not in _HMAC_BYTES:
        raise InvalidEventError("contributor_hmac is not an HMAC")
    return hmac.hex()


__all__: Sequence[str] = (
    "CLASSIFY_JOB_REQUESTED",
    "FEEDBACK_SUBMITTED",
    "USER_DELETED",
    "Handlers",
    "InMemoryProcessedEvents",
    "ProcessedEvents",
)

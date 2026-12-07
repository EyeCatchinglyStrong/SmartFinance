"""What ``ai-worker`` does with each event. Knows nothing about the broker.

Handlers receive a validated event and return the events to publish. Failures have two
meanings: ``InvalidEventError`` can never succeed and goes to the dead-letter queue at
once, anything else is assumed transient and retried with backoff.

Delivery is at least once. ``handle`` skips events already processed; the mark is made
only after the outputs are published, so a crash in between redoes the work. Redoing
is safe: votes are upserts, classification is repeatable, and output event ids are
derived from the input, so consumers drop the duplicate.
"""

import asyncio
import base64
import binascii
import logging
from collections.abc import Iterable, Mapping, Sequence
from dataclasses import asdict
from datetime import UTC, datetime, timedelta
from typing import Any, Protocol

from smartfinance_ai.induction import TemplateInducer
from smartfinance_ai.knowledge.dictionary import DictionaryStore
from smartfinance_ai.learning import Feedback, FeedbackAggregator
from smartfinance_ai.pipeline import (
    Cascade,
    Channel,
    Direction,
    InvalidBatchError,
    Item,
    Prediction,
    TransactionType,
)
from smartfinance_ai.pipeline.call_log import CallLogStore
from smartfinance_ai.workers.events import (
    CLASSIFY_JOB_COMPLETED,
    CLASSIFY_JOB_REQUESTED,
    DICTIONARY_UPDATED,
    FEEDBACK_SUBMITTED,
    SAMPLE_RECEIVED,
    TEMPLATE_PROPOSED,
    USER_DELETED,
    CloudEvent,
    InvalidEventError,
    caused_by,
)

logger = logging.getLogger(__name__)

# A backfill is 300-1000 items after device-side dedupe at most (§7.3).
MAX_JOB_ITEMS = 2000
BATCH_SIZE = 50


class ProcessedEvents(Protocol):
    def seen(self, event_id: str) -> bool: ...

    def mark(self, event_id: str) -> None: ...

    def purge_before(self, cutoff: datetime) -> int: ...


class InMemoryProcessedEvents:
    def __init__(self) -> None:
        self._ids: dict[str, datetime] = {}

    def seen(self, event_id: str) -> bool:
        return event_id in self._ids

    def mark(self, event_id: str) -> None:
        self._ids[event_id] = datetime.now(UTC)

    def purge_before(self, cutoff: datetime) -> int:
        old = [i for i, at in self._ids.items() if at < cutoff]
        for event_id in old:
            del self._ids[event_id]
        return len(old)


def _item_from(raw: Mapping[str, Any]) -> Item:
    bucket = raw.get("amount_bucket")
    return Item(
        item_id=str(raw["item_id"]),
        merchant_text=str(raw["merchant_text"]),
        direction=Direction(raw.get("direction", "unspecified")),
        amount_bucket=int(bucket) if bucket is not None else None,
        bank_id=str(raw.get("bank_id", "")),
        transaction_type=TransactionType(raw.get("transaction_type", "unspecified")),
        channel=Channel(raw.get("channel", "unspecified")),
        locale=str(raw.get("locale", "")),
    )


def _prediction_to(prediction: Prediction) -> dict[str, Any]:
    return {
        "item_id": prediction.item_id,
        "category_id": prediction.category_id,
        "confidence": prediction.confidence,
        "decision": str(prediction.decision),
        "level": str(prediction.level),
        "model_id": prediction.model_id,
        "prompt_version": prediction.prompt_version,
        "merchant_key": prediction.merchant_key,
        "alternatives": [asdict(a) for a in prediction.alternatives],
    }


def _require(data: Mapping[str, Any], *fields: str) -> None:
    missing = [name for name in fields if name not in data]
    if missing:
        raise InvalidEventError(f"missing fields: {', '.join(missing)}")


class Handlers:
    def __init__(
        self,
        cascade: Cascade,
        aggregator: FeedbackAggregator,
        inducer: TemplateInducer,
        dictionary: DictionaryStore,
        processed: ProcessedEvents,
        *,
        vote_retention_days: int = 180,
        skeleton_retention_days: int = 90,
        processed_retention_days: int = 30,
        call_log: CallLogStore | None = None,
        call_log_retention_days: int = 30,
    ) -> None:
        self._cascade = cascade
        self._aggregator = aggregator
        self._inducer = inducer
        self._dictionary = dictionary
        self._processed = processed
        self._vote_retention = timedelta(days=vote_retention_days)
        self._skeleton_retention = timedelta(days=skeleton_retention_days)
        self._processed_retention = timedelta(days=processed_retention_days)
        self._call_log = call_log
        self._call_log_retention = timedelta(days=call_log_retention_days)

    async def outputs_of(self, event: CloudEvent) -> list[CloudEvent]:
        """The events to publish for ``event``; [] when it was handled before."""
        if await asyncio.to_thread(self._processed.seen, event.id):
            logger.info("duplicate event skipped", extra={"event_type": event.type})
            return []
        match event.type:
            case "classify.job.requested":
                return await self._classify_job(event)
            case "feedback.submitted":
                return await self._feedback(event)
            case "sample.received":
                return await self._sample(event)
            case "user.deleted":
                return await self._user_deleted(event)
        raise InvalidEventError(f"unknown event type {event.type!r}")

    async def mark_done(self, event: CloudEvent) -> None:
        await asyncio.to_thread(self._processed.mark, event.id)

    def purge_expired(self, now: datetime | None = None) -> dict[str, int]:
        """Retention (§9.1). Blocking; run it off the event loop."""
        now = now or datetime.now(UTC)
        purged = {
            "votes": self._aggregator.purge_before(now - self._vote_retention),
            "skeletons": self._inducer.purge_before(now - self._skeleton_retention),
            "processed_events": self._processed.purge_before(now - self._processed_retention),
        }
        if self._call_log is not None:
            purged["classification_log"] = self._call_log.purge_before(
                now - self._call_log_retention
            )
        return purged

    # ------------------------------------------------------------------ events

    async def _classify_job(self, event: CloudEvent) -> list[CloudEvent]:
        _require(event.data, "job_id", "items")
        raw_items = event.data["items"]
        if not isinstance(raw_items, list) or len(raw_items) > MAX_JOB_ITEMS:
            raise InvalidEventError(f"items must be a list of at most {MAX_JOB_ITEMS}")
        try:
            items = [_item_from(raw) for raw in raw_items]
        except (KeyError, TypeError, ValueError) as exc:
            raise InvalidEventError(f"bad item: {type(exc).__name__}") from exc

        predictions: list[Prediction] = []
        try:
            for start in _batches(len(items)):
                predictions += await self._cascade.classify(items[start : start + BATCH_SIZE])
        except InvalidBatchError as exc:
            raise InvalidEventError(str(exc)) from exc

        data = {
            "job_id": event.data["job_id"],
            "taxonomy_version": self._cascade.taxonomy.version,
            "predictions": [_prediction_to(p) for p in predictions],
        }
        return [caused_by(event, CLASSIFY_JOB_COMPLETED, data)]

    async def _feedback(self, event: CloudEvent) -> list[CloudEvent]:
        data = event.data
        merchant_text = data.get("merchant_text") or data.get("merchantText")
        to_category = data.get("to") or data.get("to_category_id") or data.get("toCategoryId")
        contributor = data.get("contributor_hmac") or data.get("contributorHmac")
        missing = [
            name
            for name, value in (
                ("merchant_text", merchant_text),
                ("to", to_category),
                ("contributor_hmac", contributor),
            )
            if not value
        ]
        if missing:
            raise InvalidEventError(f"missing fields: {', '.join(missing)}")
        contributor_str = str(contributor)
        if not all(c in "0123456789abcdefABCDEF" for c in contributor_str):
            try:
                decoded = base64.b64decode(contributor_str, validate=True)
            except (binascii.Error, ValueError):
                decoded = b""
            if 16 <= len(decoded) <= 64:
                contributor_str = decoded.hex()
        feedback = Feedback(
            merchant_text=str(merchant_text),
            to_category=str(to_category),
            contributor=contributor_str,
        )
        result = await asyncio.to_thread(self._aggregator.submit, feedback)
        logger.info("feedback processed", extra={"outcome": str(result.outcome)})
        # Sent on a redelivery too: if the worker died between changing the dictionary and
        # publishing, this is the only chance to announce it. A repeat is harmless.
        if result.change is None and not event.data.get("_redelivered"):
            return []
        version = await asyncio.to_thread(lambda: self._dictionary.version)
        return [caused_by(event, DICTIONARY_UPDATED, {"version": version})]

    async def _sample(self, event: CloudEvent) -> list[CloudEvent]:
        _require(event.data, "sender_id", "skeleton")
        proposal = await self._inducer.on_sample(
            str(event.data["sender_id"]),
            str(event.data["skeleton"]),
            int(event.data.get("bundle_version", 0)),
        )
        if proposal is None:
            return []
        logger.info("template proposed", extra={"cluster_size": proposal.cluster_size})
        return [caused_by(event, TEMPLATE_PROPOSED, asdict(proposal))]

    async def _user_deleted(self, event: CloudEvent) -> list[CloudEvent]:
        _require(event.data, "contributor_hmac")
        erased = await asyncio.to_thread(
            self._aggregator.forget_contributor, str(event.data["contributor_hmac"])
        )
        logger.info("contributor erased", extra={"votes": erased})
        return []


def _batches(total: int) -> Iterable[int]:
    return range(0, total, BATCH_SIZE)


__all__: Sequence[str] = (
    "CLASSIFY_JOB_REQUESTED",
    "FEEDBACK_SUBMITTED",
    "SAMPLE_RECEIVED",
    "USER_DELETED",
    "Handlers",
    "InMemoryProcessedEvents",
    "ProcessedEvents",
)

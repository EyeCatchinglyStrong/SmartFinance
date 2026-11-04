"""CloudEvents 1.0 envelope (structured JSON mode) and the event contract (§10.3).

Event ids of what this service publishes are derived from the event that caused them.
A redelivered input therefore republishes under the same id, and the consumer's
``processed_events`` table drops the duplicate.
"""

import json
import uuid
from collections.abc import Mapping
from dataclasses import dataclass, field
from datetime import UTC, datetime
from typing import Any

from smartfinance_ai.observability.tracing import current_traceparent

SOURCE = "smartfinance/ai-worker"
CONTENT_TYPE = "application/cloudevents+json"

CLASSIFY_JOB_REQUESTED = "classify.job.requested"
CLASSIFY_JOB_COMPLETED = "classify.job.completed"
FEEDBACK_SUBMITTED = "feedback.submitted"
SAMPLE_RECEIVED = "sample.received"
TEMPLATE_PROPOSED = "template.proposed"
DICTIONARY_UPDATED = "dictionary.updated"
USER_DELETED = "user.deleted"

CONSUMED = (CLASSIFY_JOB_REQUESTED, FEEDBACK_SUBMITTED, SAMPLE_RECEIVED, USER_DELETED)

_NAMESPACE = uuid.UUID("6f1d4f8e-3f52-5d3a-9a55-0d6c2f6b7a10")


class InvalidEventError(ValueError):
    """The message can never be processed. It goes straight to the dead-letter queue."""


@dataclass(frozen=True, slots=True)
class CloudEvent:
    id: str
    source: str
    type: str
    data: Mapping[str, Any]
    time: str = field(default_factory=lambda: datetime.now(UTC).isoformat())
    traceparent: str | None = None

    def to_json(self) -> bytes:
        body: dict[str, Any] = {
            "specversion": "1.0",
            "id": self.id,
            "source": self.source,
            "type": self.type,
            "time": self.time,
            "datacontenttype": "application/json",
            "data": self.data,
        }
        if self.traceparent:
            body["traceparent"] = self.traceparent
        return json.dumps(body, ensure_ascii=False).encode()


def parse_event(raw: bytes) -> CloudEvent:
    try:
        body = json.loads(raw)
        event = CloudEvent(
            id=str(body["id"]),
            source=str(body["source"]),
            type=str(body["type"]),
            data=body["data"],
            time=str(body.get("time", "")),
            traceparent=body.get("traceparent"),
        )
    except (ValueError, KeyError, TypeError) as exc:
        raise InvalidEventError(f"not a CloudEvent: {type(exc).__name__}") from exc
    if body.get("specversion") != "1.0":
        raise InvalidEventError("unsupported specversion")
    if not event.id or not isinstance(event.data, Mapping):
        raise InvalidEventError("event needs an id and object data")
    return event


def caused_by(cause: CloudEvent, event_type: str, data: Mapping[str, Any]) -> CloudEvent:
    """An output event with an id stable across redeliveries of ``cause``.

    It continues the trace from the span handling ``cause``. With no active span, as when
    tracing is not set up, the incoming trace context passes through unchanged.
    """
    return CloudEvent(
        id=str(uuid.uuid5(_NAMESPACE, f"{cause.id}:{event_type}")),
        source=SOURCE,
        type=event_type,
        data=data,
        traceparent=current_traceparent() or cause.traceparent,
    )

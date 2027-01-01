"""CloudEvents 1.0 envelope (structured JSON mode) and the event contract (§10.3).

``data`` is the protojson form of a message in ``proto/smartfinance/events/v1``, on both
sides: core writes the JSON by hand, so reading it any other way means guessing.
"""

import json
import secrets
import time
import uuid
from collections.abc import Mapping
from dataclasses import dataclass, field
from datetime import UTC, datetime
from typing import Any

from google.protobuf.json_format import MessageToDict, ParseDict, ParseError
from google.protobuf.message import Message

from smartfinance_ai.observability.tracing import current_traceparent

EXCHANGE = "sf.events"
SOURCE = "smartfinance/ai-worker"
CONTENT_TYPE = "application/cloudevents+json"

CLASSIFY_JOB_REQUESTED = "classify.job.requested"
CLASSIFY_JOB_COMPLETED = "classify.job.completed"
FEEDBACK_SUBMITTED = "feedback.submitted"
DICTIONARY_UPDATED = "dictionary.updated"
TEMPLATE_PROPOSED = "template.proposed"
USER_DELETED = "user.deleted"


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


def read_payload[M: Message](event: CloudEvent, message: M) -> M:
    """``event.data`` as its contract message.

    Fields and enum values this version does not know are ignored: the contract only ever
    grows (INV-10), and core may be deployed first.
    """
    try:
        return ParseDict(dict(event.data), message, ignore_unknown_fields=True)
    except (ParseError, TypeError, ValueError, AttributeError) as exc:
        # The parser quotes the value it choked on. That can be merchant text.
        raise InvalidEventError(f"{event.type}: data does not fit the contract") from exc


def new_event(event_type: str, payload: Message, *, cause: CloudEvent | None = None) -> CloudEvent:
    """An event to publish. It continues the trace of the span that is handling ``cause``;
    with tracing off, the trace context of ``cause`` passes through unchanged."""
    return CloudEvent(
        id=str(uuid7()),
        source=SOURCE,
        type=event_type,
        data=MessageToDict(payload),
        traceparent=current_traceparent() or (cause.traceparent if cause else None),
    )


def uuid7(unix_ms: int | None = None) -> uuid.UUID:
    """RFC 9562 version 7, which is what core accepts as an id. In the standard library
    from Python 3.14."""
    ms = time.time_ns() // 1_000_000 if unix_ms is None else unix_ms
    return uuid.UUID(
        int=ms << 80 | 0x7 << 76 | secrets.randbits(12) << 64 | 0b10 << 62 | secrets.randbits(62)
    )

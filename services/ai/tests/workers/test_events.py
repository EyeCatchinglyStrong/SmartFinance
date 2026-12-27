"""The envelope, and the payloads exactly as core writes and reads them."""

import json
import uuid
from typing import Any

import pytest

from smartfinance.events.v1 import events_pb2
from smartfinance_ai.workers.events import (
    CLASSIFY_JOB_COMPLETED,
    DICTIONARY_UPDATED,
    CloudEvent,
    InvalidEventError,
    new_event,
    parse_event,
    read_payload,
    uuid7,
)


def _event(event_type: str, data: dict[str, Any]) -> CloudEvent:
    return CloudEvent("e1", "core", event_type, data, traceparent="00-abc-def-01")


class TestEnvelope:
    def test_round_trip(self) -> None:
        event = _event("user.deleted", {"contributorHmac": "eA=="})

        parsed = parse_event(event.to_json())

        assert (parsed.id, parsed.type, parsed.traceparent) == (
            "e1",
            "user.deleted",
            event.traceparent,
        )
        assert json.loads(event.to_json())["specversion"] == "1.0"

    @pytest.mark.parametrize(
        "raw",
        [
            b"not json",
            b"[]",
            b'{"specversion": "1.0"}',
            b'{"specversion": "0.3", "id": "1", "source": "s", "type": "t", "data": {}}',
            b'{"specversion": "1.0", "id": "", "source": "s", "type": "t", "data": {}}',
            b'{"specversion": "1.0", "id": "1", "source": "s", "type": "t", "data": []}',
        ],
    )
    def test_malformed_is_invalid(self, raw: bytes) -> None:
        with pytest.raises(InvalidEventError):
            parse_event(raw)


class TestPayloads:
    def test_reads_what_core_writes(self) -> None:
        # The JSON of core's usecase/classify/jobs.go, field for field.
        data = {
            "jobId": "0198f2a4-7c1e-7b3a-9d55-0a1b2c3d4e5f",
            "items": [
                {
                    "itemId": "k1",
                    "merchantText": "اسنپ",
                    "direction": "DIRECTION_DEBIT",
                    "amountBucket": 6,
                    "bankId": "bank-melli",
                    "transactionType": "TRANSACTION_TYPE_PURCHASE",
                    "locale": "fa-IR",
                },
                {"itemId": "k2", "merchantText": "x", "amountBucket": None},
            ],
            "taxonomyVersion": 1,
            "allowLlm": False,
        }

        job = read_payload(
            _event("classify.job.requested", data), events_pb2.ClassifyJobRequested()
        )

        assert job.job_id == "0198f2a4-7c1e-7b3a-9d55-0a1b2c3d4e5f"
        assert [i.item_id for i in job.items] == ["k1", "k2"]
        assert job.items[0].amount_bucket == 6
        assert not job.items[1].HasField("amount_bucket")
        assert not job.allow_llm

    def test_a_newer_producer_is_understood(self) -> None:
        data = {
            "jobId": "j",
            "items": [{"itemId": "1", "merchantText": "x", "direction": "DIRECTION_SIDEWAYS"}],
            "priority": "high",
        }

        job = read_payload(
            _event("classify.job.requested", data), events_pb2.ClassifyJobRequested()
        )

        assert job.items[0].direction == 0

    def test_a_payload_of_the_wrong_shape_is_invalid_and_not_quoted(self) -> None:
        data = {"jobId": {"merchant": "کافه خصوصی"}, "items": "nope"}

        with pytest.raises(InvalidEventError) as exc:
            read_payload(_event("classify.job.requested", data), events_pb2.ClassifyJobRequested())

        assert "کافه" not in str(exc.value)


class TestNewEvents:
    def test_data_is_protojson(self) -> None:
        event = new_event(DICTIONARY_UPDATED, events_pb2.DictionaryUpdated(dictionary_version=7))

        assert json.loads(event.to_json())["data"] == {"dictionaryVersion": 7}
        assert event.source == "smartfinance/ai-worker"

    def test_ids_are_version_7(self) -> None:
        """Core refuses any other version (services/core/internal/kernel/uuidv7)."""
        completed = events_pb2.ClassifyJobCompleted(job_id="j")

        first, second = (uuid.UUID(new_event(CLASSIFY_JOB_COMPLETED, completed).id) for _ in "ab")

        assert first.version == second.version == 7
        assert first.variant == uuid.RFC_4122
        assert first != second

    def test_uuid7_sorts_by_time(self) -> None:
        early, late = uuid7(unix_ms=1_700_000_000_000), uuid7(unix_ms=1_700_000_000_001)

        assert early < late
        assert early.int >> 80 == 1_700_000_000_000

import hashlib
import json
from datetime import UTC, datetime, timedelta
from typing import Any

import pytest

from smartfinance_ai.config import Settings
from smartfinance_ai.knowledge.dictionary import EntrySource
from smartfinance_ai.llm import LlmGateway, ScriptedProvider, TokenBudget
from smartfinance_ai.normalization import merchant_key
from smartfinance_ai.pipeline import Level
from smartfinance_ai.server.app import Components
from smartfinance_ai.workers.app import build_handlers
from smartfinance_ai.workers.consumer import MAX_ATTEMPTS, RETRY_TIERS, retry_queue
from smartfinance_ai.workers.events import (
    CLASSIFY_JOB_COMPLETED,
    DICTIONARY_UPDATED,
    TEMPLATE_PROPOSED,
    CloudEvent,
    InvalidEventError,
    caused_by,
    parse_event,
)
from smartfinance_ai.workers.handlers import Handlers
from tests.retrieval.fakes import TrigramEmbedder

SETTINGS = Settings(_env_file=None, induction_min_cluster=2)
SKELETON = "برداشت <AMOUNT> ریال از کارت <CARD4>"


def _who(n: int) -> str:
    return hashlib.sha256(str(n).encode()).hexdigest()


def _event(event_type: str, data: dict[str, Any], event_id: str = "e1") -> CloudEvent:
    return CloudEvent(event_id, "core", event_type, data, traceparent="00-abc-def-01")


def _rig(*outcomes: dict[str, Any]) -> tuple[Handlers, Components, ScriptedProvider]:
    provider = ScriptedProvider(outcomes, model_id="model-x")
    gateway = LlmGateway([provider], TokenBudget(10_000_000), backoff_s=0)
    handlers, components = build_handlers(SETTINGS, gateway, TrigramEmbedder())
    return handlers, components, provider


class TestEnvelope:
    def test_round_trip(self) -> None:
        event = _event("user.deleted", {"contributor_hmac": "x"})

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

    def test_output_id_is_stable_across_redeliveries(self) -> None:
        cause = _event("classify.job.requested", {})

        first = caused_by(cause, CLASSIFY_JOB_COMPLETED, {"job_id": "1"})
        second = caused_by(cause, CLASSIFY_JOB_COMPLETED, {"job_id": "1"})

        assert first.id == second.id
        assert first.traceparent == cause.traceparent
        assert first.id != caused_by(cause, TEMPLATE_PROPOSED, {}).id


class TestRetryPolicy:
    def test_backoff_then_dead_letter(self) -> None:
        tiers = [name for name, _ in RETRY_TIERS]

        path = [retry_queue(n) for n in range(1, MAX_ATTEMPTS + 1)]

        assert path == [tiers[0], tiers[1], tiers[2], tiers[2], None]


class TestClassifyJob:
    async def test_large_job_is_batched_and_keeps_order(self) -> None:
        handlers, _, _ = _rig()
        items = [
            {"item_id": str(n), "merchant_text": "اسنپ", "direction": "debit"} for n in range(120)
        ]

        (output,) = await handlers.outputs_of(
            _event("classify.job.requested", {"job_id": "j1", "items": items})
        )

        assert output.type == CLASSIFY_JOB_COMPLETED
        assert output.data["job_id"] == "j1"
        assert [p["item_id"] for p in output.data["predictions"]] == [str(n) for n in range(120)]
        assert {p["level"] for p in output.data["predictions"]} == {str(Level.DICTIONARY)}
        assert output.data["predictions"][0]["category_id"] == "transport.ride_hailing"

    @pytest.mark.parametrize(
        "data",
        [
            {"items": []},
            {"job_id": "j"},
            {"job_id": "j", "items": "nope"},
            {"job_id": "j", "items": [{"merchant_text": "no id"}]},
            {"job_id": "j", "items": [{"item_id": "1", "merchant_text": "x", "direction": "up"}]},
            {"job_id": "j", "items": [{"item_id": "1", "merchant_text": "x"}] * 2},
            {
                "job_id": "j",
                "items": [{"item_id": str(n), "merchant_text": "x"} for n in range(3000)],
            },
        ],
    )
    async def test_invalid_jobs_never_retry(self, data: dict[str, Any]) -> None:
        handlers, _, _ = _rig()

        with pytest.raises(InvalidEventError):
            await handlers.outputs_of(_event("classify.job.requested", data))

    async def test_pii_in_a_job_never_reaches_the_llm(self) -> None:
        answer = {"results": [{"ref": "0", "category_id": "food.cafe", "confidence": 1.0}]}
        handlers, _, provider = _rig(answer)
        items = [{"item_id": "1", "merchant_text": "کافه جدید 6037 9912 3456 7890"}]

        await handlers.outputs_of(_event("classify.job.requested", {"job_id": "j", "items": items}))

        assert "6037" not in provider.requests[0].messages[1].content


class TestFeedback:
    def _vote(self, n: int) -> CloudEvent:
        return _event(
            "feedback.submitted",
            {"merchant_text": "کافه نادری", "to": "food.cafe", "contributor_hmac": _who(n)},
            event_id=f"f{n}",
        )

    async def test_promotion_announces_a_dictionary_update_and_serves_at_once(self) -> None:
        handlers, components, _ = _rig()
        version_before = components.dictionary.version

        for n in range(4):
            assert await handlers.outputs_of(self._vote(n)) == []
        (output,) = await handlers.outputs_of(self._vote(4))

        assert output.type == DICTIONARY_UPDATED
        assert output.data["version"] == version_before + 1
        key = merchant_key("کافه نادری")
        assert components.dictionary.lookup(key) == "food.cafe"
        assert components.dictionary.entry(key).source is EntrySource.PROMOTED  # type: ignore[union-attr]

    async def test_accepts_core_camel_case_feedback_payload(self) -> None:
        import base64

        handlers, components, _ = _rig()
        for n in range(5):
            hmac_b64 = base64.b64encode(bytes.fromhex(_who(50 + n))).decode()
            event = _event(
                "feedback.submitted",
                {
                    "merchantKey": "foroshgah-bahar",
                    "merchantText": "فروشگاه بهار",
                    "toCategoryId": "food.groceries",
                    "contributorHmac": hmac_b64,
                    "taxonomyVersion": 1,
                },
                event_id=f"f-camel-{n}",
            )
            outputs = await handlers.outputs_of(event)
            if n < 4:
                assert outputs == []
            else:
                assert len(outputs) == 1
                assert outputs[0].type == DICTIONARY_UPDATED
        assert components.dictionary.lookup(merchant_key("فروشگاه بهار")) == "food.groceries"

    async def test_redelivery_re_announces_an_unconfirmed_change(self) -> None:
        handlers, _, _ = _rig()
        event = self._vote(0)

        assert await handlers.outputs_of(event) == []
        (output,) = await handlers.outputs_of(
            CloudEvent(event.id, event.source, event.type, {**event.data, "_redelivered": True})
        )

        assert output.type == DICTIONARY_UPDATED

    @pytest.mark.parametrize(
        "data", [{}, {"merchant_text": "x"}, {"merchant_text": "x", "to": "food"}]
    )
    async def test_incomplete_feedback_never_retries(self, data: dict[str, Any]) -> None:
        handlers, _, _ = _rig()

        with pytest.raises(InvalidEventError):
            await handlers.outputs_of(_event("feedback.submitted", data))


class TestOthers:
    async def test_sample_cluster_produces_a_proposal(self) -> None:
        answer = {"is_transaction": True, "transaction_type": "purchase", "direction": "debit"}
        handlers, _, _ = _rig(answer)
        data = {"sender_id": "BMI", "skeleton": SKELETON, "bundle_version": 42}

        assert await handlers.outputs_of(_event("sample.received", data, "s1")) == []
        (output,) = await handlers.outputs_of(_event("sample.received", data, "s2"))

        assert output.type == TEMPLATE_PROPOSED
        assert "(?P<amount>" in output.data["pattern"]
        assert output.data["bundle_version"] == 42
        json.dumps(output.data)  # must serialize, fixtures included

    async def test_user_deleted_erases_votes(self) -> None:
        handlers, _, _ = _rig()
        await handlers.outputs_of(
            _event(
                "feedback.submitted",
                {"merchant_text": "کافه", "to": "food.cafe", "contributor_hmac": _who(1)},
            )
        )

        outputs = await handlers.outputs_of(
            _event("user.deleted", {"contributor_hmac": _who(1)}, "d1")
        )

        assert outputs == []

    async def test_unknown_type_is_invalid(self) -> None:
        handlers, _, _ = _rig()

        with pytest.raises(InvalidEventError):
            await handlers.outputs_of(_event("something.else", {}))


class TestIdempotency:
    async def test_marked_event_is_skipped(self) -> None:
        handlers, _, _ = _rig()
        event = _event("classify.job.requested", {"job_id": "j", "items": []})

        assert len(await handlers.outputs_of(event)) == 1
        await handlers.mark_done(event)

        assert await handlers.outputs_of(event) == []

    async def test_retention_purge(self) -> None:
        handlers, _, _ = _rig()
        event = _event("classify.job.requested", {"job_id": "j", "items": []})
        await handlers.mark_done(event)

        purged = handlers.purge_expired(datetime.now(UTC) + timedelta(days=31))

        assert purged["processed_events"] == 1

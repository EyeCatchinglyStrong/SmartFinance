import base64
import hashlib
from datetime import UTC, datetime, timedelta
from typing import Any

import pytest

from smartfinance_ai.config import Settings
from smartfinance_ai.knowledge.dictionary import EntrySource
from smartfinance_ai.llm import LlmGateway, ScriptedProvider, TokenBudget
from smartfinance_ai.normalization import merchant_key
from smartfinance_ai.pipeline.call_log import FeedbackEntry, InMemoryCallLogStore
from smartfinance_ai.server.app import Components
from smartfinance_ai.workers.app import build_handlers
from smartfinance_ai.workers.events import (
    CLASSIFY_JOB_COMPLETED,
    CLASSIFY_JOB_REQUESTED,
    DICTIONARY_UPDATED,
    FEEDBACK_SUBMITTED,
    USER_DELETED,
    CloudEvent,
    InvalidEventError,
)
from smartfinance_ai.workers.handlers import Handlers
from smartfinance_ai.workers.outbox_relay import InMemoryOutbox
from tests.retrieval.fakes import TrigramEmbedder

SETTINGS = Settings(_env_file=None)
CAFE = "کافه نادری"


def _who(n: int) -> str:
    """A contributor as core sends it: the raw HMAC, base64 in JSON."""
    return base64.b64encode(hashlib.sha256(str(n).encode()).digest()).decode()


def _event(event_type: str, data: dict[str, Any], event_id: str = "e1") -> CloudEvent:
    return CloudEvent(event_id, "core", event_type, data, traceparent="00-abc-def-01")


def _rig(*outcomes: dict[str, Any]) -> tuple[Handlers, Components, ScriptedProvider]:
    provider = ScriptedProvider(outcomes, model_id="model-x")
    gateway = LlmGateway([provider], TokenBudget(10_000_000), backoff_s=0)
    handlers, components = build_handlers(SETTINGS, gateway, TrigramEmbedder())
    return handlers, components, provider


async def _outputs(handlers: Handlers, event: CloudEvent) -> list[CloudEvent]:
    outbox = handlers.outbox
    assert isinstance(outbox, InMemoryOutbox)
    before = len(outbox.pending)
    await handlers.handle(event)
    return outbox.pending[before:]


def _item(item_id: str, text: str = "اسنپ", **extra: Any) -> dict[str, Any]:
    return {"itemId": item_id, "merchantText": text, "direction": "DIRECTION_DEBIT", **extra}


class TestClassifyJob:
    async def test_the_answer_is_what_core_reads(self) -> None:
        handlers, _, _ = _rig()

        (output,) = await _outputs(
            handlers, _event(CLASSIFY_JOB_REQUESTED, {"jobId": "j1", "items": [_item("k1")]})
        )

        # The fields of core's completedPayload (usecase/classify/jobs.go).
        assert output.type == CLASSIFY_JOB_COMPLETED
        assert output.data["jobId"] == "j1"
        (prediction,) = output.data["predictions"]
        assert prediction["itemId"] == "k1"
        assert prediction["categoryId"] == "transport.ride_hailing"
        assert prediction["level"] == "LEVEL_DICTIONARY"
        assert prediction["confidence"] == pytest.approx(0.97)

    async def test_large_job_is_batched_and_keeps_order(self) -> None:
        handlers, _, _ = _rig()
        items = [_item(str(n), "اسنپ" if n % 2 else f"کافه {n}") for n in range(120)]

        (output,) = await _outputs(
            handlers, _event(CLASSIFY_JOB_REQUESTED, {"jobId": "j1", "items": items})
        )

        assert [p["itemId"] for p in output.data["predictions"]] == [str(n) for n in range(120)]

    @pytest.mark.parametrize(
        "data",
        [
            {"items": []},
            {"jobId": "j", "items": "nope"},
            {"jobId": "j", "items": [{"merchantText": "no id"}]},
            {"jobId": "j", "items": [_item("1"), _item("1", "x")]},
            {"jobId": "j", "items": [_item(str(n)) for n in range(501)]},
        ],
    )
    async def test_invalid_jobs_never_retry(self, data: dict[str, Any]) -> None:
        handlers, _, _ = _rig()

        with pytest.raises(InvalidEventError):
            await handlers.handle(_event(CLASSIFY_JOB_REQUESTED, data))

    async def test_pii_in_a_job_never_reaches_the_llm(self) -> None:
        handlers, _, provider = _rig()
        items = [_item("1", "کافه جدید 6037 9912 3456 7893"), _item("2")]

        (output,) = await _outputs(
            handlers,
            _event(CLASSIFY_JOB_REQUESTED, {"jobId": "j", "items": items, "allowLlm": True}),
        )

        blocked, clean = output.data["predictions"]
        assert (blocked["itemId"], blocked["level"]) == ("1", "LEVEL_NONE")
        assert blocked["piiGateBlocked"] is True
        assert clean["level"] == "LEVEL_DICTIONARY"
        assert provider.requests == []
        assert "6037" not in str(output)

    @pytest.mark.parametrize("extra", [{}, {"allowLlm": False}])
    async def test_core_decides_whether_a_job_may_spend_llm_budget(
        self, extra: dict[str, Any]
    ) -> None:
        handlers, _, provider = _rig()
        job = {"jobId": "j", "items": [_item("1", "فروشگاه ناشناس زرین")], **extra}

        (output,) = await _outputs(handlers, _event(CLASSIFY_JOB_REQUESTED, job))

        assert provider.requests == []
        assert output.data["predictions"][0]["level"] == "LEVEL_NONE"

    async def test_the_same_question_is_asked_once(self) -> None:
        answer = {"results": [{"ref": "0", "category_id": "food.cafe", "confidence": 1.0}]}
        handlers, _, provider = _rig(answer)
        items = [_item(str(n), "فروشگاه ناشناس زرین") for n in range(3)]

        (output,) = await _outputs(
            handlers,
            _event(CLASSIFY_JOB_REQUESTED, {"jobId": "j", "items": items, "allowLlm": True}),
        )

        (request,) = provider.requests
        assert request.messages[1].content.count("زرین") == 1
        assert [p["itemId"] for p in output.data["predictions"]] == ["0", "1", "2"]
        assert {p["categoryId"] for p in output.data["predictions"]} == {"food.cafe"}


class TestFeedback:
    def _vote(self, n: int) -> CloudEvent:
        # The JSON of core's usecase/classify/feedback.go.
        data = {
            "contributorHmac": _who(n),
            "merchantKey": "kafe-naderi",
            "merchantText": CAFE,
            "fromCategoryId": "food.restaurant",
            "toCategoryId": "food.cafe",
            "fromLevel": "dictionary",
            "modelRef": "",
            "taxonomyVersion": 1,
        }
        return _event(FEEDBACK_SUBMITTED, data, event_id=f"f{n}")

    async def test_promotion_announces_a_dictionary_update_and_serves_at_once(self) -> None:
        handlers, components, _ = _rig()
        version_before = components.dictionary.version

        for n in range(4):
            assert await _outputs(handlers, self._vote(n)) == []
        (output,) = await _outputs(handlers, self._vote(4))

        assert output.type == DICTIONARY_UPDATED
        assert output.data == {"dictionaryVersion": version_before + 1}
        key = merchant_key(CAFE)
        assert components.dictionary.lookup(key) == "food.cafe"
        assert components.dictionary.entry(key).source is EntrySource.PROMOTED  # type: ignore[union-attr]

    @pytest.mark.parametrize("missing", ["contributorHmac", "merchantText", "toCategoryId"])
    async def test_incomplete_feedback_never_retries(self, missing: str) -> None:
        handlers, _, _ = _rig()
        data = {k: v for k, v in self._vote(1).data.items() if k != missing}

        with pytest.raises(InvalidEventError):
            await handlers.handle(_event(FEEDBACK_SUBMITTED, data))

    async def test_a_contributor_that_is_not_an_hmac_is_refused(self) -> None:
        """A core bug must not put a phone number into this schema (INV-2)."""
        handlers, _, _ = _rig()
        phone = base64.b64encode(b"09120000000").decode()

        with pytest.raises(InvalidEventError) as exc:
            await handlers.handle(
                _event(FEEDBACK_SUBMITTED, {**self._vote(1).data, "contributorHmac": phone})
            )

        assert "0912" not in str(exc.value)


class TestAccuracyOfAnswers:
    """Each vote on an answer of the cascade also says whether that answer was right (018 R8)."""

    async def _outcomes(self, *events: CloudEvent) -> list[tuple[str, bool]]:
        handlers, _, _ = _rig()
        log = handlers._call_log = InMemoryCallLogStore()
        for event in events:
            await handlers.handle(event)
        assert all(row.logged_at.minute == row.logged_at.second == 0 for row in log.rows)
        return [(row.level, row.confirmed) for row in log.rows if isinstance(row, FeedbackEntry)]

    def _vote(self, n: int = 1, **changes: Any) -> CloudEvent:
        vote = TestFeedback()._vote(n)
        return _event(FEEDBACK_SUBMITTED, {**vote.data, **changes}, event_id=vote.id)

    async def test_a_change_corrects_it_and_the_same_category_confirms_it(self) -> None:
        assert await self._outcomes(
            self._vote(1, fromLevel="llm", fromCategoryId="food.restaurant"),
            self._vote(2, fromLevel="retrieval", fromCategoryId="food.cafe"),
        ) == [("llm", False), ("retrieval", True)]

    @pytest.mark.parametrize("level", ["cache", "dictionary", "retrieval", "llm"])
    async def test_every_level_that_answers_counts(self, level: str) -> None:
        assert await self._outcomes(self._vote(fromLevel=level)) == [(level, False)]

    @pytest.mark.parametrize(
        "changes",
        [
            {"fromLevel": "user_rule"},
            {"fromLevel": "deterministic"},
            {"fromLevel": "manual"},
            {"fromLevel": "none"},
            {"fromLevel": ""},
            {"fromLevel": "کافه نادری"},
            {"fromCategoryId": ""},
        ],
    )
    async def test_what_the_cascade_did_not_answer_does_not(self, changes: dict[str, Any]) -> None:
        assert await self._outcomes(self._vote(**changes)) == []

    async def test_a_vote_that_was_refused_does_not(self) -> None:
        erased = _event(USER_DELETED, {"contributorHmac": _who(1)}, "d1")
        masked = self._vote(2, merchantText="کافه 6037 9912 3456 7893")

        assert await self._outcomes(erased, self._vote(1), masked) == []

    async def test_a_repeated_event_counts_once(self) -> None:
        assert len(await self._outcomes(self._vote(1), self._vote(1))) == 1

    async def test_without_a_log_the_vote_still_counts(self) -> None:
        handlers, components, _ = _rig()

        await handlers.handle(self._vote(1))

        assert components.aggregator._store.tally(merchant_key(CAFE)) == {"food.cafe": 1}


class TestUserDeleted:
    async def test_erases_the_votes_of_that_user_only(self) -> None:
        handlers, components, _ = _rig()
        for n in (1, 2):
            await handlers.handle(TestFeedback()._vote(n))
        store = components.aggregator._store
        assert store.tally(merchant_key(CAFE)) == {"food.cafe": 2}

        # The JSON of core's usecase/account/delete.go.
        await handlers.handle(_event(USER_DELETED, {"contributorHmac": _who(1)}, "d1"))

        assert store.tally(merchant_key(CAFE)) == {"food.cafe": 1}

    async def test_without_a_contributor_is_invalid(self) -> None:
        handlers, _, _ = _rig()

        with pytest.raises(InvalidEventError):
            await handlers.handle(_event(USER_DELETED, {}))


async def test_unknown_type_is_invalid() -> None:
    handlers, _, _ = _rig()

    with pytest.raises(InvalidEventError):
        await handlers.handle(_event("something.else", {}))


class TestIdempotency:
    async def test_a_repeated_event_does_nothing(self) -> None:
        handlers, _, _ = _rig()
        event = _event(CLASSIFY_JOB_REQUESTED, {"jobId": "j", "items": []})

        assert await handlers.handle(event)
        assert not await handlers.handle(event)

        assert isinstance(handlers.outbox, InMemoryOutbox)
        assert len(handlers.outbox.pending) == 1

    async def test_an_event_that_failed_is_not_marked(self) -> None:
        handlers, _, _ = _rig()
        broken = _event(CLASSIFY_JOB_REQUESTED, {"items": []})
        with pytest.raises(InvalidEventError):
            await handlers.handle(broken)

        fixed = _event(CLASSIFY_JOB_REQUESTED, {"jobId": "j", "items": []})

        assert await handlers.handle(fixed)

    async def test_retention_purge(self) -> None:
        handlers, _, _ = _rig()
        await handlers.handle(_event(CLASSIFY_JOB_REQUESTED, {"jobId": "j", "items": []}))

        purged = handlers.purge_expired(datetime.now(UTC) + timedelta(days=31))

        assert purged["processed_events"] == 1

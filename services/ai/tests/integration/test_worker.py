"""End to end through a real RabbitMQ and Postgres, with the messages core sends."""

import asyncio
import base64
import contextlib
import hashlib
import json
import os
import uuid
from collections.abc import AsyncIterator, Callable
from contextlib import asynccontextmanager
from typing import Any

import aio_pika
import pytest
from aio_pika.abc import AbstractChannel, AbstractQueue
from pydantic import SecretStr

from smartfinance_ai.config import Settings
from smartfinance_ai.llm import LlmGateway, ScriptedProvider, TokenBudget
from smartfinance_ai.normalization import merchant_key
from smartfinance_ai.storage import Database, Storage
from smartfinance_ai.workers import consumer as consumer_module
from smartfinance_ai.workers.app import build_handlers, build_proposer
from smartfinance_ai.workers.consumer import (
    ATTEMPT_HEADER,
    CONSUMED,
    PRODUCED,
    RETRY_DELAYS,
    run_consumer,
)
from smartfinance_ai.workers.events import CONTENT_TYPE, EXCHANGE, CloudEvent, uuid7
from tests.induction.store_contract import CLUSTER, skeleton
from tests.retrieval.fakes import TrigramEmbedder

pytestmark = pytest.mark.integration

RABBITMQ_URL = os.environ.get("SF_AI_TEST_RABBITMQ_URL", "")
TRACE_ID = "0af7651916cd43dd8448eb211c80319c"
KEY = merchant_key("کافه نادری")


@pytest.fixture
async def channel() -> AsyncIterator[AbstractChannel]:
    """Core's side of the broker, with none of this worker's queues left over."""
    if not RABBITMQ_URL:
        pytest.skip("SF_AI_TEST_RABBITMQ_URL not set")
    connection = await aio_pika.connect(RABBITMQ_URL)
    async with connection:
        opened = await connection.channel(publisher_confirms=True, on_return_raises=True)
        delays = [*(delay for delay, _ in RETRY_DELAYS), "fast"]
        for queue in (*CONSUMED, *PRODUCED):
            for name in (queue.name, queue.dead_letter, *(queue.retry(d) for d in delays)):
                await opened.queue_delete(name)
        yield opened


def _event(event_type: str, data: dict[str, Any], event_id: str | None = None) -> CloudEvent:
    return CloudEvent(
        event_id or str(uuid7()),
        "smartfinance/core",
        event_type,
        data,
        traceparent=f"00-{TRACE_ID}-b7ad6b7169203331-01",
    )


def _job(job_id: str, *texts: str) -> CloudEvent:
    items = [
        {
            "itemId": f"k{n}",
            "merchantText": text,
            "direction": "DIRECTION_DEBIT",
            "amountBucket": 6,
            "transactionType": "TRANSACTION_TYPE_PURCHASE",
        }
        for n, text in enumerate(texts)
    ]
    data = {"jobId": job_id, "items": items, "taxonomyVersion": 1, "allowLlm": False}
    return _event("classify.job.requested", data)


def _hmac(n: int) -> str:
    return base64.b64encode(hashlib.sha256(str(n).encode()).digest()).decode()


def _vote(n: int) -> CloudEvent:
    data = {
        "contributorHmac": _hmac(n),
        "merchantKey": "kafe naderi",
        "merchantText": "کافه نادری",
        "fromCategoryId": "",
        "toCategoryId": "food.cafe",
        "fromLevel": "",
        "modelRef": "",
        "taxonomyVersion": 1,
    }
    return _event("feedback.submitted", data)


async def _eventually[T](probe: Callable[[], T], timeout_s: float = 15.0) -> T:
    """The first truthy answer."""
    async with asyncio.timeout(timeout_s):
        while not (answer := await asyncio.to_thread(probe)):
            await asyncio.sleep(0.05)
        return answer


class Rig:
    """The real worker, next to what core would see of it."""

    def __init__(self, channel: AbstractChannel, dsn: str) -> None:
        settings = Settings(_env_file=None, postgres_dsn=SecretStr(dsn))
        gateway = LlmGateway([ScriptedProvider([])], TokenBudget(10_000_000), backoff_s=0)
        self.handlers, self.components = build_handlers(settings, gateway, TrigramEmbedder(dim=384))
        assert self.components.storage is not None
        self.storage: Storage = self.components.storage
        self.channel = channel
        self.stop = asyncio.Event()

    @asynccontextmanager
    async def running(self) -> AsyncIterator[None]:
        worker = asyncio.create_task(run_consumer(RABBITMQ_URL, self.handlers, self.stop))
        try:
            await self._consuming(worker)
            yield
        finally:
            self.stop.set()
            async with asyncio.timeout(30):
                await worker
            self.storage.close()

    async def _consuming(self, worker: asyncio.Task[None]) -> None:
        async with asyncio.timeout(15):
            for queue in CONSUMED:
                while not await self._has_consumer(queue.name):
                    if worker.done():
                        await worker
                    await asyncio.sleep(0.05)

    async def _has_consumer(self, name: str) -> bool:
        # A passive declare of a missing queue closes the channel, so it gets its own.
        with contextlib.suppress(aio_pika.exceptions.ChannelNotFoundEntity):
            probe = await aio_pika.connect(RABBITMQ_URL)
            async with probe:
                queue = await (await probe.channel()).declare_queue(name, passive=True)
                return bool(queue.declaration_result.consumer_count)
        return False

    async def publish(self, event: CloudEvent) -> None:
        await self.publish_raw(event.to_json(), event.type)

    async def publish_raw(self, body: bytes, routing_key: str) -> None:
        exchange = await self.channel.get_exchange(EXCHANGE)
        await exchange.publish(aio_pika.Message(body, content_type=CONTENT_TYPE), routing_key)

    async def next_from(self, name: str, timeout_s: float = 15.0) -> tuple[bytes, dict[str, Any]]:
        queue = await self.channel.get_queue(name)
        async with asyncio.timeout(timeout_s):
            while (message := await queue.get(fail=False)) is None:
                await asyncio.sleep(0.05)
        await message.ack()
        return message.body, dict(message.headers or {})

    async def result(self, name: str = "core.classify.results") -> dict[str, Any]:
        body, _ = await self.next_from(name)
        return dict(json.loads(body))

    async def is_empty(self, name: str) -> bool:
        queue: AbstractQueue = await self.channel.get_queue(name)
        return await queue.get(fail=False) is None


@pytest.fixture
async def rig(channel: AbstractChannel, database: Database, postgres_dsn: str) -> Rig:
    return Rig(channel, postgres_dsn)


async def test_backfill_job_round_trip(rig: Rig) -> None:
    async with rig.running():
        await rig.publish(_job("job-1", "اسنپ"))

        output = await rig.result()

    assert output["type"] == "classify.job.completed"
    assert output["data"]["jobId"] == "job-1"
    (prediction,) = output["data"]["predictions"]
    assert prediction["itemId"] == "k0"
    assert prediction["categoryId"] == "transport.ride_hailing"
    assert prediction["level"] == "LEVEL_DICTIONARY"
    assert output["traceparent"].split("-")[1] == TRACE_ID


async def test_duplicate_delivery_is_processed_once(rig: Rig) -> None:
    async with rig.running():
        event = _job("job-2")

        await rig.publish(event)
        await rig.publish(event)
        await rig.result()
        await rig.publish(event)
        await rig.publish(_job("job-3"))

        assert (await rig.result())["data"]["jobId"] == "job-3"
        assert await rig.is_empty("core.classify.results")


async def test_feedback_promotes_durably_and_announces(rig: Rig) -> None:
    async with rig.running():
        for n in range(5):
            await rig.publish(_vote(n))

        output = await rig.result("core.dictionary.updated")
        entry = rig.storage.dictionary.entry(KEY)

    assert entry is not None
    assert output["data"] == {"dictionaryVersion": entry.version}


async def test_a_proposal_reaches_the_queue_of_core(rig: Rig) -> None:
    rig.storage.skeletons.submit([skeleton(n) for n in range(3)])
    answer = {"is_transaction": True, "type": "other", "direction": "debit"}
    llm = ScriptedProvider([answer], model_id="model-x")
    rig.components.gateway.reroute([llm], max_retries=0, prices={})
    proposer = build_proposer(rig.components, rig.handlers.outbox)

    async with rig.running():
        assert await proposer.run_once() == 1
        output = await rig.result("core.template.proposed")

    assert output["type"] == "template.proposed"
    # What core refuses to do without (usecase/admin/proposals.go).
    assert uuid.UUID(output["id"]).version == uuid.UUID(output["data"]["proposalId"]).version == 7
    assert output["data"]["clusterId"] == CLUSTER
    assert output["data"]["bankId"] == "bank-mellat"
    assert "(?P<amount>" in output["data"]["proposedPattern"]
    assert output["data"]["proposedYaml"]
    assert output["data"]["provenance"]["modelId"] == "model-x"


async def test_votes_of_a_deleted_user_are_gone_within_a_minute(rig: Rig) -> None:
    """017 SC-002, with the event as core's outbox relay publishes it."""
    async with rig.running():
        for n in (1, 2):
            await rig.publish(_vote(n))
        await _eventually(lambda: rig.storage.learning.tally(KEY) == {"food.cafe": 2})
        deleted = _event("user.deleted", {"contributorHmac": _hmac(1)})

        await rig.publish(deleted)
        await _eventually(lambda: rig.storage.learning.tally(KEY) == {"food.cafe": 1}, 60)
        await rig.publish(deleted)
        await rig.publish(_job("after"))
        await rig.result()

        assert rig.storage.learning.tally(KEY) == {"food.cafe": 1}
        assert await rig.is_empty("ai.user_deleted.dlq")


async def test_invalid_event_goes_straight_to_the_dead_letter_queue(rig: Rig) -> None:
    async with rig.running():
        await rig.publish_raw(b"garbage", "feedback.submitted")

        body, headers = await rig.next_from("ai.feedback.dlq")

    assert body == b"garbage"
    assert headers[ATTEMPT_HEADER] == 0


async def test_transient_failure_goes_through_retry_queues_and_recovers(
    rig: Rig, monkeypatch: pytest.MonkeyPatch
) -> None:
    monkeypatch.setattr(consumer_module, "RETRY_DELAYS", (("fast", 200),) * 3)
    calls = 0
    real = rig.handlers.handle

    async def flaky(event: CloudEvent) -> bool:
        nonlocal calls
        calls += 1
        if calls <= 2:
            raise ConnectionError("database restarting")
        return await real(event)

    monkeypatch.setattr(rig.handlers, "handle", flaky)
    async with rig.running():
        await rig.publish(_job("job-4"))

        assert (await rig.result())["data"]["jobId"] == "job-4"
    assert calls == 3


async def test_exhausted_retries_land_in_the_dead_letter_queue(
    rig: Rig, monkeypatch: pytest.MonkeyPatch
) -> None:
    monkeypatch.setattr(consumer_module, "RETRY_DELAYS", (("fast", 50),) * 3)

    async def always_fails(_: CloudEvent) -> bool:
        raise ConnectionError("still down")

    monkeypatch.setattr(rig.handlers, "handle", always_fails)
    async with rig.running():
        await rig.publish(_job("job-5"))

        body, headers = await rig.next_from("ai.classify.jobs.dlq")

    assert json.loads(body)["data"]["jobId"] == "job-5"
    assert headers[ATTEMPT_HEADER] == 5


async def test_stopping_finishes_the_job_and_publishes_its_result(
    rig: Rig, monkeypatch: pytest.MonkeyPatch
) -> None:
    started, release = asyncio.Event(), asyncio.Event()
    real = rig.handlers.handle

    async def slow(event: CloudEvent) -> bool:
        started.set()
        await release.wait()
        return await real(event)

    monkeypatch.setattr(rig.handlers, "handle", slow)
    async with rig.running():
        await rig.publish(_job("job-6"))
        async with asyncio.timeout(15):
            await started.wait()
        rig.stop.set()
        await asyncio.sleep(0.2)
        release.set()

    assert (await rig.result())["data"]["jobId"] == "job-6"
    assert await rig.is_empty("ai.classify.jobs"), "acknowledged, not left for a redelivery"


async def test_the_former_queue_is_removed_and_its_dead_letters_are_kept(
    rig: Rig, channel: AbstractChannel
) -> None:
    for name in ("ai.worker", "ai.worker.retry.10s", "ai.worker.dlq"):
        await channel.declare_queue(name, durable=True)

    async with rig.running():
        pass

    probe = await aio_pika.connect(RABBITMQ_URL)
    async with probe:
        kept = await (await probe.channel()).declare_queue("ai.worker.dlq", passive=True)
        await kept.delete()
        for name in ("ai.worker", "ai.worker.retry.10s"):
            with pytest.raises(aio_pika.exceptions.ChannelNotFoundEntity):
                await (await probe.channel()).declare_queue(name, passive=True)

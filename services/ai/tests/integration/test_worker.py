"""End to end through a real RabbitMQ and Postgres, as core would use them."""

import asyncio
import hashlib
import json
import os
import uuid
from collections.abc import AsyncIterator
from typing import Any

import aio_pika
import pytest
from aio_pika.abc import AbstractChannel, AbstractQueue
from pydantic import SecretStr

from smartfinance_ai.config import Settings
from smartfinance_ai.llm import LlmGateway, ScriptedProvider, TokenBudget
from smartfinance_ai.normalization import merchant_key
from smartfinance_ai.storage import Database
from smartfinance_ai.workers import consumer as consumer_module
from smartfinance_ai.workers.app import build_handlers
from smartfinance_ai.workers.consumer import (
    ATTEMPTS_HEADER,
    DEAD_LETTER_QUEUE,
    EXCHANGE,
    QUEUE,
    RETRY_TIERS,
    Consumer,
    declare_topology,
)
from smartfinance_ai.workers.events import CONTENT_TYPE, CloudEvent
from tests.retrieval.fakes import TrigramEmbedder

pytestmark = pytest.mark.integration

RABBITMQ_URL = os.environ.get("SF_AI_TEST_RABBITMQ_URL", "")
TRACE_ID = "0af7651916cd43dd8448eb211c80319c"


class FakeE5(TrigramEmbedder):
    def __init__(self) -> None:
        super().__init__(dim=384)


@pytest.fixture
async def channel() -> AsyncIterator[AbstractChannel]:
    if not RABBITMQ_URL:
        pytest.skip("SF_AI_TEST_RABBITMQ_URL not set")
    connection = await aio_pika.connect_robust(RABBITMQ_URL)
    async with connection:
        admin = await connection.channel()
        for name in (QUEUE, DEAD_LETTER_QUEUE, *(tier for tier, _ in RETRY_TIERS)):
            await admin.queue_delete(name)
        yield await connection.channel(publisher_confirms=True)


async def _publish(channel: AbstractChannel, event: CloudEvent) -> None:
    exchange = await channel.get_exchange(EXCHANGE)
    await exchange.publish(
        aio_pika.Message(event.to_json(), content_type=CONTENT_TYPE), routing_key=event.type
    )


async def _next_message(queue: AbstractQueue, timeout: float = 15.0) -> dict[str, Any]:
    deadline = asyncio.get_running_loop().time() + timeout
    while asyncio.get_running_loop().time() < deadline:
        message = await queue.get(fail=False)
        if message is not None:
            await message.ack()
            body = json.loads(message.body)
            body["_headers"] = dict(message.headers or {})
            return dict(body)
        await asyncio.sleep(0.05)
    raise AssertionError(f"nothing arrived on {queue.name}")


class Rig:
    def __init__(self, channel: AbstractChannel, dsn: str, *outcomes: dict[str, Any]) -> None:
        settings = Settings(_env_file=None, postgres_dsn=SecretStr(dsn))
        gateway = LlmGateway([ScriptedProvider(outcomes)], TokenBudget(10_000_000), backoff_s=0)
        self.handlers, self.components = build_handlers(settings, gateway, FakeE5())
        self.channel = channel

    async def start(self) -> AbstractQueue:
        topology = await declare_topology(self.channel)
        self.observer = await self.channel.declare_queue(exclusive=True)
        await self.observer.bind(topology.exchange, "#")
        self.consumer = Consumer(self.handlers, self.channel, topology)
        await topology.queue.consume(self.consumer.on_message)
        return topology.queue

    def close(self) -> None:
        assert self.components.storage is not None
        self.components.storage.close()


async def _skip_inputs(queue: AbstractQueue, wanted: str) -> dict[str, Any]:
    """The observer sees everything on the exchange, inputs included."""
    for _ in range(50):
        body = await _next_message(queue)
        if body["type"] == wanted:
            return body
    raise AssertionError(f"no {wanted} event")


async def test_backfill_job_round_trip(
    channel: AbstractChannel, database: Database, postgres_dsn: str
) -> None:
    rig = Rig(channel, postgres_dsn)
    try:
        await rig.start()
        event = CloudEvent(
            str(uuid.uuid4()),
            "core",
            "classify.job.requested",
            {"job_id": "job-1", "items": [{"item_id": "1", "merchant_text": "اسنپ"}]},
            traceparent=f"00-{TRACE_ID}-b7ad6b7169203331-01",
        )

        await _publish(channel, event)
        output = await _skip_inputs(rig.observer, "classify.job.completed")

        assert output["data"]["job_id"] == "job-1"
        assert output["data"]["predictions"][0]["category_id"] == "transport.ride_hailing"
        assert output["traceparent"].split("-")[1] == TRACE_ID
    finally:
        rig.close()


async def test_duplicate_delivery_is_processed_once(
    channel: AbstractChannel, database: Database, postgres_dsn: str
) -> None:
    rig = Rig(channel, postgres_dsn)
    try:
        await rig.start()
        event = CloudEvent(
            str(uuid.uuid4()),
            "core",
            "classify.job.requested",
            {"job_id": "job-2", "items": []},
        )

        await _publish(channel, event)
        await _skip_inputs(rig.observer, "classify.job.completed")
        await _publish(channel, event)
        await asyncio.sleep(1.0)

        while (message := await rig.observer.get(fail=False)) is not None:
            await message.ack()
            assert json.loads(message.body)["type"] != "classify.job.completed"
    finally:
        rig.close()


async def test_feedback_promotes_durably_and_announces(
    channel: AbstractChannel, database: Database, postgres_dsn: str
) -> None:
    rig = Rig(channel, postgres_dsn)
    try:
        await rig.start()
        for n in range(5):
            await _publish(
                channel,
                CloudEvent(
                    str(uuid.uuid4()),
                    "core",
                    "feedback.submitted",
                    {
                        "merchant_text": "کافه نادری",
                        "to": "food.cafe",
                        "contributor_hmac": hashlib.sha256(str(n).encode()).hexdigest(),
                    },
                ),
            )

        output = await _skip_inputs(rig.observer, "dictionary.updated")

        assert rig.components.storage is not None
        entry = rig.components.storage.dictionary.entry(merchant_key("کافه نادری"))
        assert entry is not None
        assert output["data"]["version"] == entry.version
    finally:
        rig.close()


async def test_invalid_event_goes_straight_to_the_dead_letter_queue(
    channel: AbstractChannel, database: Database, postgres_dsn: str
) -> None:
    rig = Rig(channel, postgres_dsn)
    try:
        await rig.start()
        exchange = await channel.get_exchange(EXCHANGE)

        await exchange.publish(aio_pika.Message(b"garbage"), routing_key="feedback.submitted")

        dlq = await channel.declare_queue(DEAD_LETTER_QUEUE, durable=True)
        message = await dlq.get(timeout=10, fail=False)
        for _ in range(100):
            if message is not None:
                break
            await asyncio.sleep(0.1)
            message = await dlq.get(fail=False)
        assert message is not None
        await message.ack()
        assert message.body == b"garbage"
    finally:
        rig.close()


async def test_transient_failure_goes_through_retry_queues_and_recovers(
    channel: AbstractChannel,
    database: Database,
    postgres_dsn: str,
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    monkeypatch.setattr(consumer_module, "RETRY_TIERS", ((f"{QUEUE}.retry.fast", 200),) * 3)
    rig = Rig(channel, postgres_dsn)
    calls = {"n": 0}
    real = rig.handlers.outputs_of

    async def flaky(event: CloudEvent) -> list[CloudEvent]:
        calls["n"] += 1
        if calls["n"] <= 2:
            raise ConnectionError("database restarting")
        return await real(event)

    monkeypatch.setattr(rig.handlers, "outputs_of", flaky)
    try:
        await channel.queue_delete(f"{QUEUE}.retry.fast")
        await rig.start()
        event = CloudEvent(
            str(uuid.uuid4()),
            "core",
            "classify.job.requested",
            {"job_id": "job-3", "items": []},
        )

        await _publish(channel, event)
        output = await _skip_inputs(rig.observer, "classify.job.completed")

        assert output["data"]["job_id"] == "job-3"
        assert calls["n"] == 3
    finally:
        await channel.queue_delete(f"{QUEUE}.retry.fast")
        rig.close()


async def test_exhausted_retries_land_in_the_dead_letter_queue(
    channel: AbstractChannel,
    database: Database,
    postgres_dsn: str,
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    monkeypatch.setattr(consumer_module, "RETRY_TIERS", ((f"{QUEUE}.retry.fast", 50),) * 3)
    rig = Rig(channel, postgres_dsn)

    async def always_fails(_: CloudEvent) -> list[CloudEvent]:
        raise ConnectionError("still down")

    monkeypatch.setattr(rig.handlers, "outputs_of", always_fails)
    try:
        await channel.queue_delete(f"{QUEUE}.retry.fast")
        await rig.start()

        await _publish(
            channel,
            CloudEvent(
                str(uuid.uuid4()), "core", "classify.job.requested", {"job_id": "x", "items": []}
            ),
        )

        dlq = await channel.declare_queue(DEAD_LETTER_QUEUE, durable=True)
        body = await _next_message(dlq)
        assert body["_headers"][ATTEMPTS_HEADER] == 5
    finally:
        await channel.queue_delete(f"{QUEUE}.retry.fast")
        rig.close()

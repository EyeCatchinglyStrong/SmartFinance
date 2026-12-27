"""Publishing what was committed: in order, never lost, never blocking on one bad event."""

import asyncio

import pytest

from smartfinance.events.v1 import events_pb2
from smartfinance_ai.workers.events import DICTIONARY_UPDATED, CloudEvent, new_event
from smartfinance_ai.workers.outbox_relay import (
    MAX_PUBLISH_ATTEMPTS,
    BrokerUnavailableError,
    InMemoryOutbox,
    OutboxRelay,
)


def _event(version: int) -> CloudEvent:
    return new_event(DICTIONARY_UPDATED, events_pb2.DictionaryUpdated(dictionary_version=version))


class _Broker:
    def __init__(self) -> None:
        self.received: list[int] = []
        self.down = False
        self.refuses: set[int] = set()
        self.attempts = 0

    async def publish(self, event: CloudEvent) -> None:
        self.attempts += 1
        if self.down:
            raise BrokerUnavailableError("connection lost")
        version = event.data["dictionaryVersion"]
        if version in self.refuses:
            raise RuntimeError("no queue is bound")
        self.received.append(version)


async def test_publishes_in_the_order_written_and_only_once() -> None:
    outbox, broker = InMemoryOutbox(), _Broker()
    outbox.add([_event(1), _event(2)])
    outbox.add([_event(3)])
    relay = OutboxRelay(outbox, broker.publish)

    assert await relay.relay_once() == 3
    assert await relay.relay_once() == 0

    assert broker.received == [1, 2, 3]


async def test_an_outage_keeps_events_and_costs_no_attempt() -> None:
    outbox, broker = InMemoryOutbox(), _Broker()
    outbox.add([_event(1), _event(2)])
    relay = OutboxRelay(outbox, broker.publish)
    broker.down = True

    for _ in range(MAX_PUBLISH_ATTEMPTS + 2):
        with pytest.raises(BrokerUnavailableError):
            await relay.relay_once()
    assert broker.attempts == MAX_PUBLISH_ATTEMPTS + 2, "stops at the first event, not all"
    broker.down = False
    await relay.relay_once()

    assert broker.received == [1, 2]


async def test_a_refused_event_does_not_hold_up_the_others_and_is_given_up_on() -> None:
    outbox, broker = InMemoryOutbox(), _Broker()
    outbox.add([_event(1), _event(2)])
    broker.refuses = {1}
    relay = OutboxRelay(outbox, broker.publish)

    for _ in range(MAX_PUBLISH_ATTEMPTS):
        await relay.relay_once()
    attempts = broker.attempts
    await relay.relay_once()

    assert broker.received == [2]
    assert broker.attempts == attempts, "not tried again after the last attempt"
    assert [e.data["dictionaryVersion"] for e in outbox.failed] == [1]


async def test_run_survives_an_outage_and_drains_on_stop() -> None:
    outbox, broker = InMemoryOutbox(), _Broker()
    relay = OutboxRelay(outbox, broker.publish, poll_s=0.01)
    stop = asyncio.Event()
    broker.down = True
    outbox.add([_event(1)])
    running = asyncio.create_task(relay.run(stop))
    while broker.attempts == 0:
        await asyncio.sleep(0.01)
    broker.down = False
    async with asyncio.timeout(5):
        while not broker.received:
            await asyncio.sleep(0.01)

    # Committed in the last moment before shutdown: still goes out.
    outbox.add([_event(2)])
    stop.set()
    async with asyncio.timeout(5):
        await running

    assert broker.received == [1, 2]


async def test_a_dead_broker_does_not_hold_up_shutdown() -> None:
    outbox, broker = InMemoryOutbox(), _Broker()
    outbox.add([_event(1)])
    broker.down = True
    stop = asyncio.Event()
    stop.set()

    async with asyncio.timeout(5):
        await OutboxRelay(outbox, broker.publish, poll_s=0.01, drain_s=0.1).run(stop)

    assert [e.data["dictionaryVersion"] for e in outbox.pending] == [1]

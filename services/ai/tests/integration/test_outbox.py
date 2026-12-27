"""One transaction per event, and the outbox table, on a real Postgres."""

import asyncio
import base64
import hashlib
import threading
from collections.abc import Callable, Iterator
from concurrent.futures import ThreadPoolExecutor
from datetime import UTC, datetime, timedelta
from typing import Any

import psycopg
import pytest
from pydantic import SecretStr

from smartfinance.events.v1 import events_pb2
from smartfinance_ai.config import Settings
from smartfinance_ai.normalization import merchant_key
from smartfinance_ai.storage import Database, PostgresOutbox, Storage
from smartfinance_ai.workers.app import build_handlers
from smartfinance_ai.workers.events import (
    CLASSIFY_JOB_REQUESTED,
    DICTIONARY_UPDATED,
    FEEDBACK_SUBMITTED,
    USER_DELETED,
    CloudEvent,
    new_event,
)
from smartfinance_ai.workers.handlers import Handlers
from smartfinance_ai.workers.outbox_relay import MAX_PUBLISH_ATTEMPTS, BrokerUnavailableError
from tests.retrieval.fakes import TrigramEmbedder

pytestmark = pytest.mark.integration

KEY = merchant_key("کافه نادری")


def _count(database: Database, table: str) -> int:
    with database.connection() as conn:
        row = conn.execute(f"SELECT count(*) FROM ai.{table}").fetchone()  # noqa: S608
    assert row is not None
    return int(row[0])


def _update(version: int, traceparent: str | None = None) -> CloudEvent:
    event = new_event(DICTIONARY_UPDATED, events_pb2.DictionaryUpdated(dictionary_version=version))
    return CloudEvent(event.id, event.source, event.type, event.data, event.time, traceparent)


def _then_fail(database: Database, work: Callable[[], None]) -> None:
    """The process dies after ``work`` and before the commit."""
    with database.transaction():
        work()
        raise ConnectionError


def _versions(events: list[CloudEvent]) -> list[int]:
    return [event.data["dictionaryVersion"] for event in events]


class TestTransaction:
    def test_all_stores_commit_together_or_not_at_all(self, storage: Storage) -> None:
        def work() -> None:
            storage.processed.mark("e1")
            storage.learning.record_vote(KEY, "a" * 64, "food.cafe", datetime.now(UTC))
            storage.outbox.add([_update(1)])

        with pytest.raises(ConnectionError):
            _then_fail(storage.database, work)
        tables = ("processed_events", "votes", "outbox_events")
        assert [_count(storage.database, t) for t in tables] == [0, 0, 0]

        with storage.database.transaction():
            work()
        assert [_count(storage.database, t) for t in tables] == [1, 1, 1]

    def test_nothing_is_visible_before_the_end(self, storage: Storage, postgres_dsn: str) -> None:
        with storage.database.transaction():
            storage.outbox.add([_update(1)])
            with psycopg.connect(postgres_dsn) as other:
                row = other.execute("SELECT count(*) FROM ai.outbox_events").fetchone()

        assert row == (0,)

    def test_a_handled_failure_inside_does_not_poison_the_rest(self, storage: Storage) -> None:
        with storage.database.transaction():
            storage.processed.mark("e1")
            with pytest.raises(psycopg.errors.UndefinedTable), storage.database.connection() as c:
                c.execute("SELECT * FROM ai.no_such_table")
            storage.outbox.add([_update(1)])

        assert _count(storage.database, "processed_events") == 1
        assert _count(storage.database, "outbox_events") == 1

    def test_after_commit_waits_for_the_commit(self, storage: Storage) -> None:
        seen: list[int] = []

        def look() -> None:
            seen.append(_count(storage.database, "outbox_events"))

        with storage.database.transaction():
            storage.outbox.add([_update(1)])
            storage.database.after_commit(look)
            assert seen == []
        assert seen == [1]

        with pytest.raises(ConnectionError):
            _then_fail(storage.database, lambda: storage.database.after_commit(look))
        assert seen == [1], "not after a rollback"


class TestOutbox:
    def test_publishes_what_was_stored_unchanged_and_in_order(self, storage: Storage) -> None:
        events = [_update(1, "00-0af7651916cd43dd8448eb211c80319c-b7ad6b7169203331-01"), _update(2)]
        storage.outbox.add(events)
        out: list[CloudEvent] = []

        assert storage.outbox.relay(out.append, 100) == 2
        assert storage.outbox.relay(out.append, 100) == 0

        assert [(e.id, e.type, dict(e.data), e.traceparent) for e in out] == [
            (e.id, e.type, dict(e.data), e.traceparent) for e in events
        ]
        assert [datetime.fromisoformat(e.time) for e in out] == [
            datetime.fromisoformat(e.time) for e in events
        ]

    def test_an_outage_keeps_the_rest_for_later(self, storage: Storage) -> None:
        storage.outbox.add([_update(1), _update(2), _update(3)])
        out: list[CloudEvent] = []

        def until_it_breaks(event: CloudEvent) -> None:
            if out:
                raise BrokerUnavailableError("gone")
            out.append(event)

        for _ in range(MAX_PUBLISH_ATTEMPTS + 1):
            with pytest.raises(BrokerUnavailableError):
                storage.outbox.relay(until_it_breaks, 100)
        storage.outbox.relay(out.append, 100)

        assert _versions(out) == [1, 2, 3]

    def test_a_refused_event_is_given_up_on_and_kept_for_a_person(self, storage: Storage) -> None:
        storage.outbox.add([_update(1), _update(2)])
        out: list[CloudEvent] = []

        def refuse_the_first(event: CloudEvent) -> None:
            if event.data["dictionaryVersion"] == 1:
                raise RuntimeError("no queue is bound")
            out.append(event)

        for _ in range(MAX_PUBLISH_ATTEMPTS + 1):
            storage.outbox.relay(refuse_the_first, 100)

        assert _versions(out) == [2]
        with storage.database.connection() as conn:
            row = conn.execute(
                "SELECT status, retry_count, last_error FROM ai.outbox_events "
                "WHERE status <> 'published'"
            ).fetchone()
        assert row == ("failed", MAX_PUBLISH_ATTEMPTS, "RuntimeError")

    def test_two_workers_never_publish_the_same_event(self, storage: Storage) -> None:
        storage.outbox.add([_update(n) for n in range(1, 21)])
        out: list[CloudEvent] = []
        both_hold_a_batch = threading.Barrier(2, timeout=10)

        def relay(outbox: PostgresOutbox) -> int:
            waited = False

            def publish(event: CloudEvent) -> None:
                nonlocal waited
                if not waited:
                    waited = True
                    both_hold_a_batch.wait()
                out.append(event)

            return outbox.relay(publish, 10)

        with ThreadPoolExecutor(2) as pool:
            assert list(pool.map(relay, [storage.outbox] * 2)) == [10, 10]

        assert sorted(_versions(out)) == list(range(1, 21))

    def test_only_published_events_are_purged(self, storage: Storage) -> None:
        storage.outbox.add([_update(1), _update(2)])
        storage.outbox.relay(lambda _: None, 1)

        assert storage.outbox.purge_published_before(datetime.now(UTC) - timedelta(days=7)) == 0
        assert storage.outbox.purge_published_before(datetime.now(UTC) + timedelta(days=1)) == 1

        assert _count(storage.database, "outbox_events") == 1


@pytest.fixture
def handlers(database: Database, postgres_dsn: str) -> Iterator[Handlers]:
    settings = Settings(_env_file=None, postgres_dsn=SecretStr(postgres_dsn))
    built, components = build_handlers(settings, embedder=TrigramEmbedder(dim=384))
    assert components.storage is not None
    yield built
    components.storage.close()


def _hmac(n: int) -> str:
    return base64.b64encode(hashlib.sha256(str(n).encode()).digest()).decode()


def _vote(n: int, event_id: str | None = None) -> CloudEvent:
    data = {"merchantText": "کافه نادری", "toCategoryId": "food.cafe", "contributorHmac": _hmac(n)}
    return CloudEvent(event_id or f"vote-{n}", "core", FEEDBACK_SUBMITTED, data)


class TestHandlers:
    async def test_result_and_mark_are_stored_together(
        self, handlers: Handlers, database: Database, monkeypatch: pytest.MonkeyPatch
    ) -> None:
        job = CloudEvent("job", "core", CLASSIFY_JOB_REQUESTED, {"jobId": "j", "items": []})

        def full_disk(_: Any) -> None:
            raise psycopg.errors.DiskFull("no space left")

        with monkeypatch.context() as patch:
            patch.setattr(handlers.outbox, "add", full_disk)
            with pytest.raises(psycopg.errors.DiskFull):
                await handlers.handle(job)
        assert _count(database, "processed_events") == 0, "a redelivery has to do it all"

        assert await handlers.handle(job)
        assert _count(database, "outbox_events") == 1

    def test_votes_at_the_same_moment_still_reach_the_threshold(
        self, handlers: Handlers, database: Database, storage: Storage
    ) -> None:
        def handle(n: int) -> bool:
            return asyncio.run(handlers.handle(_vote(n)))

        with ThreadPoolExecutor(5) as pool:
            assert list(pool.map(handle, range(5))) == [True] * 5

        assert storage.dictionary.entry(KEY) is not None
        assert _count(database, "outbox_events") == 1

    def test_the_same_event_on_two_workers_counts_once(
        self, handlers: Handlers, database: Database
    ) -> None:
        job = CloudEvent("job", "core", CLASSIFY_JOB_REQUESTED, {"jobId": "j", "items": []})

        with ThreadPoolExecutor(4) as pool:
            handled = list(pool.map(lambda _: asyncio.run(handlers.handle(job)), range(4)))

        assert sorted(handled) == [False, False, False, True]
        assert _count(database, "outbox_events") == 1

    async def test_deletion_erases_votes_and_later_ones_stay_out(
        self, handlers: Handlers, storage: Storage
    ) -> None:
        for n in (1, 2):
            await handlers.handle(_vote(n))
        deleted = CloudEvent("deleted", "core", USER_DELETED, {"contributorHmac": _hmac(1)})

        assert await handlers.handle(deleted)
        assert not await handlers.handle(deleted)
        # Was still waiting in ai.feedback, or in one of its retry queues.
        await handlers.handle(_vote(1, "late"))

        assert storage.learning.tally(KEY) == {"food.cafe": 1}

"""Admin decisions through ai-api, against ai-worker's state, on real Postgres."""

import asyncio
import hashlib
from collections.abc import AsyncIterator
from dataclasses import dataclass
from datetime import UTC, datetime, timedelta

import grpc
import pytest
from pydantic import SecretStr

from smartfinance.ai.v1 import knowledge_pb2, knowledge_pb2_grpc
from smartfinance_ai.config import Settings
from smartfinance_ai.knowledge.dictionary import EntrySource
from smartfinance_ai.learning import Feedback
from smartfinance_ai.normalization import merchant_key
from smartfinance_ai.pipeline import Direction, Item, Level
from smartfinance_ai.retrieval import IndexEntry
from smartfinance_ai.server.app import Components, build_components, build_server, follow_dictionary
from smartfinance_ai.storage import Database
from smartfinance_ai.workers.app import build_handlers
from tests.retrieval.fakes import TrigramEmbedder

pytestmark = pytest.mark.integration

MERCHANT = "کافه نادری"
KEY = merchant_key(MERCHANT)


class FakeE5(TrigramEmbedder):
    def __init__(self) -> None:
        super().__init__(dim=384)


def _who(n: int) -> str:
    return hashlib.sha256(str(n).encode()).hexdigest()


@dataclass
class Roles:
    api: Components
    worker: Components
    admin: "knowledge_pb2_grpc.KnowledgeAdminServiceAsyncStub"
    knowledge: "knowledge_pb2_grpc.KnowledgeServiceAsyncStub"

    def votes(self, count: int, category: str, start: int = 0, text: str = MERCHANT) -> None:
        for n in range(start, start + count):
            self.worker.aggregator.submit(Feedback(text, category, _who(n)))

    def indexed(self, key: str) -> list[IndexEntry]:
        assert self.api.retrieval is not None
        embedder = self.api.retrieval.embedder
        found = self.api.retrieval.index.search(embedder.embed([MERCHANT]), 50)[0]
        return [n.entry for n in found if n.entry.merchant_key == key]


@pytest.fixture
async def roles(database: Database, postgres_dsn: str) -> AsyncIterator[Roles]:
    settings = Settings(_env_file=None, postgres_dsn=SecretStr(postgres_dsn))
    _, worker = build_handlers(settings, embedder=FakeE5())
    api = build_components(settings, embedder=FakeE5())
    server, _ = build_server(api)
    port = server.add_insecure_port("127.0.0.1:0")
    await server.start()
    async with grpc.aio.insecure_channel(f"127.0.0.1:{port}") as channel:
        yield Roles(
            api,
            worker,
            knowledge_pb2_grpc.KnowledgeAdminServiceStub(channel),
            knowledge_pb2_grpc.KnowledgeServiceStub(channel),
        )
    await server.stop(None)
    for components in (api, worker):
        assert components.storage is not None
        components.storage.close()


async def _follow_once(components: Components) -> None:
    assert components.storage is not None
    follower = asyncio.create_task(
        follow_dictionary(components.storage, components.dictionary, 0.01)
    )
    await asyncio.sleep(0.2)
    follower.cancel()


async def test_revert_through_the_api_reaches_devices_the_worker_and_the_index(
    roles: Roles,
) -> None:
    roles.votes(5, "food.cafe")
    await _follow_once(roles.api)
    assert roles.api.dictionary.lookup(KEY) == "food.cafe"
    assert roles.indexed(KEY)

    response = await roles.admin.RevertPromotion(
        knowledge_pb2.RevertPromotionRequest(merchant_key=KEY)
    )

    assert (response.reverted, response.category_id) == (True, "")
    assert roles.api.dictionary.lookup(KEY) is None  # at once in the process that decided
    assert roles.worker.dictionary.lookup(KEY) == "food.cafe"  # not yet in the other one
    await _follow_once(roles.worker)
    assert roles.worker.dictionary.lookup(KEY) is None
    assert roles.indexed(KEY) == []

    delta = await roles.knowledge.GetDictionaryDelta(
        knowledge_pb2.GetDictionaryDeltaRequest(since_version=response.dictionary_version - 1)
    )
    assert [(e.merchant_key, e.deleted) for e in delta.entries] == [(KEY, True)]

    (prediction,) = await roles.worker.cascade.classify([Item("1", MERCHANT, Direction.DEBIT)])
    assert prediction.level is not Level.DICTIONARY

    again = await roles.admin.RevertPromotion(
        knowledge_pb2.RevertPromotionRequest(merchant_key=KEY)
    )
    assert not again.reverted


async def test_resolve_through_the_api_is_durable_and_outranks_later_votes(
    roles: Roles, postgres_dsn: str
) -> None:
    roles.votes(3, "food.cafe")
    roles.votes(3, "food.restaurant", start=3)

    (conflict,) = (await roles.admin.ListConflicts(knowledge_pb2.ListConflictsRequest())).conflicts
    assert conflict.merchant_key == KEY
    assert sorted((v.category_id, v.votes) for v in conflict.votes) == [
        ("food.cafe", 3),
        ("food.restaurant", 3),
    ]

    response = await roles.admin.ResolveConflict(
        knowledge_pb2.ResolveConflictRequest(merchant_key=KEY, category_id="food.groceries")
    )

    assert response.resolved
    storage = roles.api.storage
    assert storage is not None
    entry = storage.dictionary.entry(KEY)
    assert entry is not None
    assert (entry.category_id, entry.source) == ("food.groceries", EntrySource.CURATED)
    assert entry.version == response.dictionary_version
    assert storage.learning.tally(KEY) == {}
    record = storage.learning.last_promotion(KEY)
    assert record is not None
    assert record.reason == "resolved"

    await _follow_once(roles.worker)
    assert roles.worker.dictionary.lookup(KEY) == "food.groceries"

    roles.votes(5, "food.cafe", start=100)
    await _follow_once(roles.api)
    assert roles.api.dictionary.lookup(KEY) == "food.groceries"
    listed = await roles.admin.ListConflicts(knowledge_pb2.ListConflictsRequest())
    assert [c.current_category_id for c in listed.conflicts] == ["food.groceries"]


async def test_queue_hides_a_merchant_after_erasure_and_purge_removes_it(roles: Roles) -> None:
    roles.votes(3, "food.cafe")
    roles.votes(3, "food.restaurant", start=3)
    for n in range(2):
        roles.worker.aggregator.forget_contributor(_who(n))

    listed = await roles.admin.ListConflicts(knowledge_pb2.ListConflictsRequest())

    assert list(listed.conflicts) == []
    storage = roles.api.storage
    assert storage is not None
    assert len(storage.learning.open_conflicts()) == 1

    roles.worker.aggregator.purge_before(datetime.now(UTC) - timedelta(days=180))

    assert storage.learning.open_conflicts() == []


async def test_decision_on_a_seed_merchant_survives_an_index_rebuild(
    roles: Roles, postgres_dsn: str
) -> None:
    snapp = merchant_key("اسنپ")
    for n in range(5):
        roles.worker.aggregator.submit(Feedback("اسنپ", "food.cafe", _who(n)))
    await roles.admin.ResolveConflict(
        knowledge_pb2.ResolveConflictRequest(merchant_key=snapp, category_id="food.cafe")
    )

    settings = Settings(_env_file=None, postgres_dsn=SecretStr(postgres_dsn))
    restarted = build_components(settings, embedder=FakeE5())

    assert restarted.retrieval is not None
    embedder = restarted.retrieval.embedder
    (neighbours,) = restarted.retrieval.index.search(embedder.embed(["اسنپ"]), 3)
    assert [n.entry.category_id for n in neighbours if n.entry.merchant_key == snapp] == [
        "food.cafe"
    ]
    assert restarted.storage is not None
    restarted.storage.close()

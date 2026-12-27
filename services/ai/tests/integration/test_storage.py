import hashlib
import uuid
from concurrent.futures import ThreadPoolExecutor
from datetime import UTC, datetime, timedelta

import pytest
from pydantic import SecretStr

from smartfinance_ai.config import Settings
from smartfinance_ai.induction import TemplateInducer
from smartfinance_ai.knowledge import load_taxonomy
from smartfinance_ai.knowledge.dictionary import EntrySource, MerchantDictionary
from smartfinance_ai.learning import Feedback, FeedbackAggregator, Outcome
from smartfinance_ai.learning.indexer import RetrievalIndexer
from smartfinance_ai.llm import LlmGateway, ScriptedProvider, TokenBudget
from smartfinance_ai.normalization import merchant_key
from smartfinance_ai.pipeline import Candidate, Direction, Item, Level
from smartfinance_ai.pipeline.types import Alternative
from smartfinance_ai.retrieval import IndexEntry, InMemoryVectorIndex, Vectors, build_entries
from smartfinance_ai.server.app import build_components
from smartfinance_ai.storage import (
    Database,
    PgVectorIndex,
    RedisPredictionCache,
    Storage,
    drop_all,
    migrate,
)
from tests.retrieval.fakes import TrigramEmbedder

pytestmark = pytest.mark.integration

TAXONOMY = load_taxonomy(1)
KEY = merchant_key("کافه نادری")


def _who(n: int) -> str:
    return hashlib.sha256(str(n).encode()).hexdigest()


class FakeE5(TrigramEmbedder):
    """Same dimension as the schema's vector column."""

    def __init__(self) -> None:
        super().__init__(dim=384)


class TestMigrations:
    def test_are_applied_once(self, database: Database) -> None:
        assert migrate(database) == []

    def test_concurrent_startups_do_not_collide(self, database: Database) -> None:
        with database.connection() as conn:
            conn.execute("DROP SCHEMA ai CASCADE")

        with ThreadPoolExecutor(4) as pool:
            applied = list(pool.map(lambda _: migrate(database), range(4)))

        assert sorted(len(a) for a in applied)[:-1] == [0, 0, 0]

    def test_down_all_and_up_again_keeps_the_grants_of_the_bootstrap(
        self, database: Database
    ) -> None:
        role = f"sf_ai_app_{uuid.uuid4().hex[:8]}"
        with database.connection() as conn:
            conn.execute(f'CREATE ROLE "{role}"')
            conn.execute(
                "ALTER DEFAULT PRIVILEGES IN SCHEMA ai "
                f'GRANT SELECT, INSERT, UPDATE, DELETE ON TABLES TO "{role}"'
            )
        try:
            dropped = drop_all(database)
            assert {"votes", "outbox_events", "dictionary_version"} <= set(dropped)
            assert drop_all(database) == []

            assert "0004_outbox_events.sql" in migrate(database)

            with database.connection() as conn:
                row = conn.execute(
                    "SELECT has_table_privilege(%s, 'ai.outbox_events', 'INSERT')", (role,)
                ).fetchone()
            assert row == (True,)
        finally:
            with database.connection() as conn:
                conn.execute(f'DROP OWNED BY "{role}"')
                conn.execute(f'DROP ROLE "{role}"')


class TestDictionary:
    def test_seed_is_loaded_once_and_replicates(self, storage: Storage) -> None:
        written = storage.dictionary.seed()

        assert written > 0
        assert storage.dictionary.seed() == 0
        replica = MerchantDictionary(TAXONOMY)
        replica.apply(storage.dictionary.changes_since(0))
        assert replica.lookup(merchant_key("اسنپ")) == "transport.ride_hailing"
        assert replica.version == storage.dictionary.version

    def test_versions_tombstones_and_replica_deltas(self, storage: Storage) -> None:
        dictionary = storage.dictionary
        first = dictionary.upsert(KEY, "food.cafe", EntrySource.PROMOTED)
        assert first is not None
        assert first.source is EntrySource.PROMOTED
        assert dictionary.upsert(KEY, "food.cafe") is None

        replica = MerchantDictionary(TAXONOMY)
        replica.apply(dictionary.changes_since(0))
        position = replica.version

        removed = dictionary.remove(KEY)
        assert removed is not None
        assert removed.deleted
        assert removed.version > first.version
        assert dictionary.entry(KEY) is None
        assert dictionary.remove(KEY) is None

        replica.apply(dictionary.changes_since(position))
        assert replica.lookup(KEY) is None
        # A device behind the removal hears about it from the replica.
        assert replica.delta(position).entries[-1].deleted

    def test_concurrent_writers_produce_gapless_visibility(self, storage: Storage) -> None:
        keys = [merchant_key(f"مغازه {chr(0x0627 + i)}") for i in range(20)]

        with ThreadPoolExecutor(8) as pool:
            entries = list(pool.map(lambda k: storage.dictionary.upsert(k, "food.cafe"), keys))

        versions = sorted(e.version for e in entries if e is not None)
        assert len(set(versions)) == len(keys)
        assert storage.dictionary.version == versions[-1]


class TestLearning:
    def test_promotion_flow_on_postgres(self, storage: Storage) -> None:
        aggregator = FeedbackAggregator(storage.learning, storage.dictionary)

        results = [
            aggregator.submit(Feedback("کافه نادری", "food.cafe", _who(n))) for n in range(5)
        ]

        assert results[-1].outcome is Outcome.PROMOTED
        assert storage.dictionary.entry(KEY) is not None
        record = storage.learning.last_promotion(KEY)
        assert record is not None
        assert (record.previous_category, record.new_category) == (None, "food.cafe")

        assert aggregator.revert(KEY) is not None
        assert storage.dictionary.entry(KEY) is None
        assert storage.learning.tally(KEY) == {}

    def test_conflict_queue_and_erasure(self, storage: Storage) -> None:
        aggregator = FeedbackAggregator(storage.learning, storage.dictionary)
        for n in range(3):
            aggregator.submit(Feedback("کافه نادری", "food.cafe", _who(n)))
        for n in range(3, 6):
            aggregator.submit(Feedback("کافه نادری", "food.restaurant", _who(n)))

        conflict = storage.learning.open_conflicts()[0]
        assert conflict.merchant_key == KEY
        assert conflict.tally == {"food.cafe": 3, "food.restaurant": 3}

        assert aggregator.forget_contributor(_who(0)) == 1
        assert storage.learning.tally(KEY) == {"food.cafe": 2, "food.restaurant": 3}

        storage.learning.resolve_conflict(KEY)
        assert storage.learning.open_conflicts() == []

    def test_purge(self, storage: Storage) -> None:
        now = datetime(2026, 11, 4, tzinfo=UTC)
        storage.learning.record_vote(KEY, _who(1), "food.cafe", now - timedelta(days=200))
        storage.learning.record_vote(KEY, _who(2), "food.cafe", now)

        assert storage.learning.purge_votes_before(now - timedelta(days=180)) == 1


class TestSkeletons:
    async def test_induction_attempts_survive_on_postgres(self, storage: Storage) -> None:
        provider = ScriptedProvider(
            [{"is_transaction": True, "transaction_type": "purchase", "direction": "debit"}]
        )
        inducer = TemplateInducer(
            storage.skeletons,
            LlmGateway([provider], TokenBudget(10_000_000), backoff_s=0),
            min_cluster=2,
        )

        assert await inducer.on_sample("BMI", "برداشت <AMOUNT> ریال", 1) is None
        proposal = await inducer.on_sample("BMI", "برداشت <AMOUNT> ریال", 1)

        assert proposal is not None
        assert await inducer.on_sample("BMI", "برداشت <AMOUNT> ریال", 1) is None
        assert len(provider.requests) == 1


class TestVectorIndex:
    def _entries(self) -> tuple[list[IndexEntry], Vectors]:
        entries = build_entries(
            [
                ("اسنپ", "transport.ride_hailing"),
                ("کافه لمیز", "food.cafe"),
                ("داروخانه", "health.pharmacy"),
            ]
        )
        return entries, FakeE5().embed([e.text for e in entries])

    def test_agrees_with_the_exact_index(self, database: Database) -> None:
        entries, vectors = self._entries()
        exact = InMemoryVectorIndex(384)
        exact.upsert(entries, vectors)
        index = PgVectorIndex(database, "m1", 384)
        index.upsert(entries, vectors)

        query = FakeE5().embed(["کافه لمیز تهران"])
        ((top, *_),) = index.search(query, 2)
        ((exact_top, *_),) = exact.search(query, 2)

        assert top.entry == exact_top.entry
        assert top.similarity == pytest.approx(exact_top.similarity, abs=1e-4)

    def test_upsert_remove_and_model_change(self, database: Database) -> None:
        entries, vectors = self._entries()
        index = PgVectorIndex(database, "m1", 384)

        index.upsert(entries, vectors)
        index.upsert(entries, vectors)
        assert len(index) == 3

        index.remove([entries[0].merchant_key])
        assert len(index) == 2

        assert PgVectorIndex(database, "m2", 384).drop_other_models() == 2
        assert len(index) == 0

    def test_promotion_reaches_the_index(self, storage: Storage) -> None:
        embedder = FakeE5()
        index = PgVectorIndex(storage.database, embedder.model_id, 384)
        aggregator = FeedbackAggregator(
            storage.learning, storage.dictionary, listeners=[RetrievalIndexer(embedder, index)]
        )

        for n in range(5):
            aggregator.submit(Feedback("کافه نادری", "food.cafe", _who(n)))

        ((top,),) = index.search(embedder.embed(["کافه نادری"]), 1)
        assert top.entry.category_id == "food.cafe"
        assert top.similarity == pytest.approx(1.0, abs=1e-3)


class TestRedisCache:
    def test_round_trip_expiry_and_provenance(self, redis_url: str) -> None:
        cache = RedisPredictionCache(redis_url, ttl_s=60)
        candidate = Candidate(
            "food.cafe",
            0.91,
            Level.LLM,
            "model-x",
            "classify@1.1.0",
            (Alternative("food.restaurant", 0.3),),
            0.97,
        )

        cache.put_many({"k1": candidate})

        assert cache.get_many(["k1", "absent"]) == {"k1": candidate}

    def test_garbage_is_a_miss(self, redis_url: str) -> None:
        cache = RedisPredictionCache(redis_url, ttl_s=60)
        cache._client.set("sf:ai:prediction:bad", "not json")

        assert cache.get_many(["bad"]) == {}

    def test_unreachable_redis_is_a_miss_not_an_error(self) -> None:
        cache = RedisPredictionCache("redis://127.0.0.1:1", ttl_s=60, timeout_s=0.05)

        assert cache.get_many(["k"]) == {}
        cache.put_many({"k": Candidate("food.cafe", 0.9, Level.LLM)})


class TestComposition:
    async def test_service_runs_on_real_stores_and_shares_answers_across_replicas(
        self, database: Database, postgres_dsn: str, redis_url: str
    ) -> None:
        settings = Settings(
            _env_file=None, postgres_dsn=SecretStr(postgres_dsn), redis_url=SecretStr(redis_url)
        )
        answer = {"results": [{"ref": "0", "category_id": "food.cafe", "confidence": 1.0}]}
        first = build_components(
            settings,
            LlmGateway([ScriptedProvider([answer])], TokenBudget(10_000_000), backoff_s=0),
            FakeE5(),
        )
        second = build_components(
            settings,
            LlmGateway([ScriptedProvider([])], TokenBudget(10_000_000), backoff_s=0),
            FakeE5(),
        )
        assert first.storage is not None
        try:
            known = Item("1", "SNAPP", Direction.DEBIT)
            # Redis outlives a test run, so the merchant has to be new every time. Letters
            # only: a mostly-digit token is an identifier, which the merchant key drops.
            letters = "".join(chr(ord("a") + int(c, 16)) for c in uuid.uuid4().hex)
            unique = Item("2", f"zzz {letters} qqq", Direction.DEBIT)

            (dictionary_hit, llm_answer) = await first.cascade.classify([known, unique])
            (from_cache,) = await second.cascade.classify([unique])

            assert dictionary_hit.level is Level.DICTIONARY
            assert (llm_answer.level, llm_answer.category_id) == (Level.LLM, "food.cafe")
            assert (from_cache.level, from_cache.model_id) == (Level.CACHE, llm_answer.model_id)
        finally:
            first.storage.close()
            assert second.storage is not None
            second.storage.close()

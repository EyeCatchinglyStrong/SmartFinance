import hashlib
import uuid
from concurrent.futures import ThreadPoolExecutor
from datetime import UTC, datetime, timedelta

import psycopg
import pytest
from psycopg.conninfo import make_conninfo
from psycopg.pq import TransactionStatus
from pydantic import SecretStr

from smartfinance_ai.config import Settings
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
from smartfinance_ai.workers.app import build_handlers
from tests.induction.store_contract import skeleton
from tests.quality.usage_contract import one_of_each
from tests.retrieval.fakes import TrigramEmbedder

pytestmark = pytest.mark.integration

TAXONOMY = load_taxonomy(1)
KEY = merchant_key("کافه نادری")
NOW = datetime(2027, 1, 1, 12, tzinfo=UTC)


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


class TestConnections:
    """Requests wait for these, so the trips to the database count."""

    def test_reading_opens_no_transaction(self, database: Database) -> None:
        with database.read() as conn:
            conn.execute("SELECT 1")
            assert conn.info.transaction_status is TransactionStatus.IDLE

    def test_a_failed_write_leaves_nothing(self, database: Database) -> None:
        def write() -> None:
            with database.connection() as conn:
                conn.execute("CREATE TABLE ai.half_done (n int)")
                conn.execute("SELECT 1 / 0")

        with pytest.raises(psycopg.errors.DivisionByZero):
            write()

        with database.read() as conn:
            left = conn.execute("SELECT to_regclass('ai.half_done')").fetchone()
        assert left == (None,)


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

    def test_a_contributor_has_one_vote_per_merchant(self, storage: Storage) -> None:
        other = merchant_key("کافه لمیز")
        for key, who, category in (
            (KEY, 1, "food.cafe"),
            (KEY, 1, "food.restaurant"),
            (KEY, 2, "food.cafe"),
            (other, 1, "food.cafe"),
        ):
            storage.learning.record_vote(key, _who(who), category, NOW)

        with storage.database.connection() as conn:
            rows = conn.execute(
                "SELECT merchant_key, contributor, category_id FROM ai.votes"
            ).fetchall()
        assert sorted(rows) == sorted(
            [
                (KEY, _who(1), "food.restaurant"),
                (KEY, _who(2), "food.cafe"),
                (other, _who(1), "food.cafe"),
            ]
        )

    @pytest.mark.parametrize(
        "contributor",
        ["", "42", "09120000000", str(uuid.UUID(int=42)), _who(1)[:31], f"{_who(1)}!"],
    )
    def test_no_id_or_phone_number_is_kept_as_contributor(
        self, storage: Storage, contributor: str
    ) -> None:
        """The aggregator refuses them before, see its unit tests. This is the last line."""
        with pytest.raises(psycopg.errors.CheckViolation):
            storage.learning.record_vote(KEY, contributor, "food.cafe", NOW)


class TestRetention:
    def test_the_worker_deletes_what_is_older_than_the_policy_allows(
        self, storage: Storage, postgres_dsn: str
    ) -> None:
        """180 days for votes, 90 for skeletons, 30 for the logs (FR-041, architecture §9)."""

        def age(days: int, hours: int = 0) -> datetime:
            return NOW - timedelta(days=days, hours=hours)

        for hours in (0, 1):  # at the limit, and just past it
            storage.learning.record_vote(KEY, _who(hours), "food.cafe", age(180, hours))
            storage.skeletons.submit([skeleton(hours, at=age(90, hours))])
            storage.call_log.write(one_of_each(age(30, hours)))
        settings = Settings(_env_file=None, postgres_dsn=SecretStr(postgres_dsn))
        handlers, components = build_handlers(settings, embedder=FakeE5())

        purged = handlers.purge_expired(NOW)

        assert components.storage is not None
        components.storage.close()
        assert (purged["votes"], purged["skeletons"], purged["call_log"]) == (1, 1, 5)
        with storage.database.connection() as conn:
            oldest = conn.execute(
                """SELECT (SELECT min(voted_at) FROM ai.votes),
                          (SELECT min(created_at) FROM ai.template_skeletons),
                          (SELECT min(logged_at) FROM ai.classification_log)"""
            ).fetchone()
        assert oldest == (age(180), age(90), age(30))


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

    def test_a_search_uses_the_hnsw_index(self, database: Database, postgres_dsn: str) -> None:
        """An index that is missing, or made for another distance, would not be used."""
        entries, vectors = self._entries()
        PgVectorIndex(database, "m1", 384).upsert(entries, vectors)
        # Postgres reads three rows faster without any index, so it has to be told.
        no_scans = Database(make_conninfo(postgres_dsn, options="-c enable_seqscan=off"))
        no_scans.open()
        try:
            with no_scans.transaction(), no_scans.connection() as conn:
                queries = FakeE5().embed(["کافه لمیز", "اسنپ"])
                PgVectorIndex(no_scans, "m1", 384).search(queries, 2)
                used = conn.execute(
                    """SELECT am.amname, pg_stat_get_xact_numscans(i.oid)
                       FROM pg_class i JOIN pg_am am ON am.oid = i.relam
                       WHERE i.oid = 'ai.merchant_embeddings_hnsw'::regclass"""
                ).fetchone()
        finally:
            no_scans.close()

        assert used == ("hnsw", 2)

    def test_a_batch_finds_what_single_searches_find(self, database: Database) -> None:
        entries, vectors = self._entries()
        index = PgVectorIndex(database, "m1", 384)
        index.upsert(entries, vectors)
        queries = FakeE5().embed(["کافه لمیز تهران", "اسنپ", "کافه لمیز تهران", "بیمه"])

        batch = index.search(queries, 2)

        assert batch == [index.search(query[None, :], 2)[0] for query in queries]
        assert [len(found) for found in batch] == [2, 2, 2, 2]
        assert all(found[0].similarity >= found[1].similarity for found in batch)
        assert index.search(queries[:0], 2) == []

    def test_a_search_sees_what_its_own_transaction_wrote(self, database: Database) -> None:
        entries, vectors = self._entries()
        index = PgVectorIndex(database, "m1", 384)

        with database.transaction():
            index.upsert(entries, vectors)
            inside = index.search(vectors[:1], 1)

        assert inside[0][0].entry == entries[0]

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
            final=True,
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

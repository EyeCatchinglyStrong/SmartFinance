"""The call log on real Postgres, written the way both roles write it."""

import base64
from datetime import UTC, datetime, timedelta
from decimal import Decimal
from typing import Any

import grpc
import pytest
from pydantic import SecretStr

from smartfinance.ai.v1 import (
    admin_pb2,
    admin_pb2_grpc,
    classifier_pb2,
    classifier_pb2_grpc,
    types_pb2,
)
from smartfinance_ai.config import Settings
from smartfinance_ai.llm import LlmGateway, Price, ScriptedProvider, TokenBudget
from smartfinance_ai.pipeline import Direction, Item
from smartfinance_ai.pipeline.call_log import CallLogEntry, LabelCandidate
from smartfinance_ai.server.app import build_components, build_server
from smartfinance_ai.storage import Database, PostgresCallLog, migrate
from smartfinance_ai.workers.app import build_handlers
from smartfinance_ai.workers.events import FEEDBACK_SUBMITTED, CloudEvent
from tests.quality.usage_contract import UsageContract
from tests.retrieval.fakes import TrigramEmbedder

pytestmark = pytest.mark.integration

CARD = "6037 9912 3456 7893"
ONE_HOUR = timedelta(hours=1)


class FakeE5(TrigramEmbedder):
    def __init__(self) -> None:
        super().__init__(dim=384)


def _rows(database: Database, query: str = "SELECT * FROM ai.classification_log") -> list[Any]:
    with database.connection() as conn:
        return conn.execute(query).fetchall()


def _settings(dsn: str, **kw: Any) -> Settings:
    return Settings(_env_file=None, postgres_dsn=SecretStr(dsn), **kw)


@pytest.mark.parametrize(
    "table", ["classification_log", "classify_calls", "llm_calls", "feedback_outcomes"]
)
def test_migration_is_applied_and_the_table_has_no_identifying_column(
    database: Database, table: str
) -> None:
    assert migrate(database) == []

    columns = {
        column
        for name, column in _rows(
            database,
            "SELECT table_name, column_name FROM information_schema.columns "
            "WHERE table_schema = 'ai'",
        )
        if name == table
    }

    assert "logged_at" in columns
    assert not columns & {"id", "item_id", "request_id", "job_id", "trace_id", "contributor"}


class TestUsage(UsageContract):
    """What the quality dashboard reads back (quality/aggregates.py)."""

    @pytest.fixture
    def log(self, database: Database) -> PostgresCallLog:
        return PostgresCallLog(database)


async def test_the_dashboard_reads_what_both_roles_logged(
    database: Database, postgres_dsn: str
) -> None:
    """Requests and LLM calls of ai-api and the votes ai-worker took, over gRPC (018 T023)."""
    answer = {"results": [{"ref": "0", "category_id": "food.cafe", "confidence": 1.0}]}
    gateway = LlmGateway(
        [ScriptedProvider([answer], name="primary")],  # 100 tokens in, 10 out
        TokenBudget(1_000_000),
        prices={"primary": Price.from_usd(Decimal("1"), Decimal("2"))},
    )
    settings = _settings(postgres_dsn, quality_min_accuracy=0.9)
    worker, worker_components = build_handlers(settings, embedder=FakeE5())
    components = build_components(settings, gateway, FakeE5())
    assert components.call_log is not None
    server, _ = build_server(components)
    port = server.add_insecure_port("127.0.0.1:0")
    await server.start()

    async with grpc.aio.insecure_channel(f"127.0.0.1:{port}") as channel:
        classifier = classifier_pb2_grpc.ClassifierServiceStub(channel)
        for text in ("SNAPP", "فروشگاه ناشناس زرین"):
            item = classifier_pb2.ClassifyItem(item_id="1", merchant_text=text)
            await classifier.Classify(classifier_pb2.ClassifyRequest(items=[item]))
        for voter, category in enumerate(("food.cafe", "food.cafe", "food.restaurant")):
            vote = {
                "merchantText": "فروشگاه ناشناس زرین",
                "fromCategoryId": "food.cafe",
                "toCategoryId": category,
                "fromLevel": "llm",
                "contributorHmac": base64.b64encode(bytes([voter]) * 32).decode(),
            }
            event = CloudEvent(f"vote-{voter}", "core", FEEDBACK_SUBMITTED, vote)
            assert await worker.handle(event)
            assert not await worker.handle(event)  # delivered again, counted once
        components.call_log.flush()

        stats = await admin_pb2_grpc.QualityServiceStub(channel).GetQualityStats(
            admin_pb2.GetQualityStatsRequest(window=admin_pb2.QUALITY_WINDOW_24H)
        )
    await server.stop(None)

    assert stats.healthy
    assert stats.predictions_total == 2
    assert (stats.offline_resolved_bp, stats.llm_share_bp) == (5_000, 5_000)
    assert stats.calibrated_accuracy_bp == 6_667
    assert stats.llm_cost_usd_cents == 12
    assert stats.p95_latency_ms > 0
    for built in (components, worker_components):
        assert built.storage is not None
        built.storage.close()


async def test_grpc_call_is_logged_scrubbed(database: Database, postgres_dsn: str) -> None:
    components = build_components(_settings(postgres_dsn), embedder=FakeE5())
    assert components.call_log is not None
    server, _ = build_server(components)
    port = server.add_insecure_port("127.0.0.1:0")
    await server.start()
    async with grpc.aio.insecure_channel(f"127.0.0.1:{port}") as channel:
        await classifier_pb2_grpc.ClassifierServiceStub(channel).Classify(
            classifier_pb2.ClassifyRequest(
                items=[
                    classifier_pb2.ClassifyItem(item_id="leak", merchant_text=f"SNAPP {CARD}"),
                    classifier_pb2.ClassifyItem(
                        item_id="device-item-77",
                        merchant_text="SNAPP پایانه 45128899",
                        direction=types_pb2.DIRECTION_DEBIT,
                        amount_bucket=5,
                        bank_id="bank-melli",
                        transaction_type=types_pb2.TRANSACTION_TYPE_PURCHASE,
                    ),
                ],
                request_id="req-77",
            )
        )
    await server.stop(None)

    assert components.call_log.flush() == 2  # the item, and the request

    (row,) = _rows(
        database,
        "SELECT logged_at, merchant_key, direction, amount_bucket, bank_id, transaction_type, "
        "decision, level, category_id, confidence FROM ai.classification_log",
    )
    assert row[0] == row[0].replace(minute=0, second=0, microsecond=0)
    assert row[1:9] == (
        "snapp",
        "debit",
        5,
        "bank-melli",
        "purchase",
        "auto_accept",
        "dictionary",
        "transport.ride_hailing",
    )
    assert row[9] == pytest.approx(0.97)
    ((text,),) = _rows(database, "SELECT t::text FROM ai.classification_log t")
    for secret in ("3456", "7893", "45128899", "device-item-77", "req-77"):
        assert secret not in text
    assert components.storage is not None
    components.storage.close()


async def test_text_postgres_refuses_does_not_lose_the_batch(
    database: Database, postgres_dsn: str
) -> None:
    components = build_components(_settings(postgres_dsn), embedder=FakeE5())
    assert components.call_log is not None

    await components.cascade.classify(
        [
            Item("1", "SNAPP", Direction.DEBIT),
            Item("2", "کافه\x00\ud800لمیز", Direction.DEBIT, bank_id="a\x00b", amount_bucket=2**40),
        ]
    )

    assert components.call_log.flush() == 2
    assert len(_rows(database)) == 2
    assert components.storage is not None
    components.storage.close()


async def test_worker_purge_deletes_old_rows_only(database: Database, postgres_dsn: str) -> None:
    handlers, components = build_handlers(_settings(postgres_dsn), embedder=FakeE5())
    assert components.storage is not None
    now = datetime(2026, 11, 4, tzinfo=UTC)

    def entry(at: datetime) -> CallLogEntry:
        return CallLogEntry(
            at, "x", "x", "debit", None, "", "", "", "", "suggest", "llm", "", 0.5, "", ""
        )

    components.storage.call_log.write(
        [entry(now - timedelta(days=31)), entry(now - timedelta(days=30)), entry(now)]
    )

    purged = handlers.purge_expired(now)

    assert purged["call_log"] == 1
    assert len(_rows(database)) == 2
    components.storage.close()


async def test_turned_off_writes_nothing_but_old_rows_are_still_purged(
    database: Database, postgres_dsn: str
) -> None:
    settings = _settings(postgres_dsn, call_log_enabled=False)
    handlers, components = build_handlers(settings, embedder=FakeE5())
    assert components.storage is not None
    assert components.call_log is None
    now = datetime(2026, 11, 4, tzinfo=UTC)
    components.storage.call_log.write(
        [
            CallLogEntry(
                now - timedelta(days=60),
                "x",
                "x",
                "debit",
                None,
                "",
                "",
                "",
                "",
                "suggest",
                "llm",
                "",
                0.5,
                "",
                "",
            )
        ]
    )

    await components.cascade.classify([Item("1", "SNAPP", Direction.DEBIT)])
    purged = handlers.purge_expired(now)

    assert purged["call_log"] == 1
    assert _rows(database) == []
    components.storage.close()


class TestTally:
    """What `smartfinance-ai report` reads back (quality/report.py)."""

    NOW = datetime(2026, 11, 4, tzinfo=UTC)

    @staticmethod
    def _entry(at: datetime, level: str, decision: str, confidence: float) -> CallLogEntry:
        return CallLogEntry(
            at, "x", "x", "debit", None, "", "", "", "", decision, level, "", confidence, "", ""
        )

    def test_rows_are_grouped_by_level_and_decision(self, database: Database) -> None:
        log = PostgresCallLog(database)
        log.write(
            [
                self._entry(self.NOW, "llm", "auto_accept", 0.9),
                self._entry(self.NOW, "llm", "auto_accept", 0.95),
                self._entry(self.NOW, "llm", "suggest", 0.6),
                self._entry(self.NOW, "dictionary", "auto_accept", 0.97),
            ]
        )

        tallies = {(t.level, t.decision): t for t in log.tally(self.NOW, self.NOW + ONE_HOUR)}

        assert set(tallies) == {
            ("llm", "auto_accept"),
            ("llm", "suggest"),
            ("dictionary", "auto_accept"),
        }
        assert tallies[("llm", "auto_accept")].items == 2
        assert tallies[("llm", "auto_accept")].confidence_sum == pytest.approx(1.85)

    def test_only_the_window_is_counted(self, database: Database) -> None:
        log = PostgresCallLog(database)
        log.write(
            [
                self._entry(self.NOW - ONE_HOUR, "llm", "suggest", 0.6),
                self._entry(self.NOW, "llm", "suggest", 0.6),
                self._entry(self.NOW + ONE_HOUR, "llm", "suggest", 0.6),
            ]
        )

        (tally,) = log.tally(self.NOW, self.NOW + ONE_HOUR)

        assert tally.items == 1

    def test_an_empty_window_tallies_nothing(self, database: Database) -> None:
        assert PostgresCallLog(database).tally(self.NOW, self.NOW + ONE_HOUR) == []

    def test_summing_many_rows_keeps_the_precision_a_mean_needs(self, database: Database) -> None:
        """``confidence`` is float4; summed as float4 this loses whole units."""
        log = PostgresCallLog(database)
        log.write([self._entry(self.NOW, "llm", "auto_accept", 0.9) for _ in range(20_000)])

        (tally,) = log.tally(self.NOW, self.NOW + ONE_HOUR)

        assert tally.confidence_sum / tally.items == pytest.approx(0.9, abs=1e-6)


class TestLabelCandidates:
    """What `smartfinance-ai label-queue` reads back (quality/labeling.py).

    The reason rule lives twice, as SQL here and as Python in ``InMemoryCallLogStore``.
    These cases are the contract that keeps the two agreeing.
    """

    NOW = datetime(2026, 11, 4, tzinfo=UTC)

    @staticmethod
    def _entry(key: str, decision: str, level: str, confidence: float = 0.6) -> CallLogEntry:
        return CallLogEntry(
            TestLabelCandidates.NOW,
            key,
            key,
            "debit",
            None,
            "",
            "purchase",
            "",
            "",
            decision,
            level,
            "food.cafe",
            confidence,
            "",
            "",
        )

    def _found(
        self, database: Database, *entries: CallLogEntry, min_occurrences: int = 1, limit: int = 50
    ) -> list[LabelCandidate]:
        log = PostgresCallLog(database)
        log.write(list(entries))
        return log.label_candidates(
            self.NOW, self.NOW + ONE_HOUR, min_occurrences=min_occurrences, limit=limit
        )

    def test_merchants_answered_for_free_are_not_candidates(self, database: Database) -> None:
        found = self._found(
            database,
            self._entry("snapp", "auto_accept", "dictionary"),
            self._entry("digi", "auto_accept", "cache"),
        )

        assert found == []

    def test_one_row_per_merchant_key_counting_its_items(self, database: Database) -> None:
        (candidate,) = self._found(
            database,
            self._entry("snapp", "auto_accept", "llm", 0.9),
            self._entry("snapp", "auto_accept", "llm", 0.8),
        )

        assert (candidate.merchant_key, candidate.occurrences) == ("snapp", 2)
        assert candidate.reason == "llm"
        assert candidate.mean_confidence == pytest.approx(0.85)
        assert candidate.transaction_type == "purchase"

    def test_a_merchant_that_was_ever_uncategorized_stays_a_coverage_gap(
        self, database: Database
    ) -> None:
        (candidate,) = self._found(
            database,
            self._entry("snapp", "auto_accept", "llm"),
            self._entry("snapp", "auto_accept", "llm"),
            self._entry("snapp", "uncategorized", "none"),
        )

        assert candidate.reason == "uncategorized"

    def test_a_merchant_only_ever_suggested_is_the_lowest_reason(self, database: Database) -> None:
        (candidate,) = self._found(
            database,
            self._entry("snapp", "suggest", "retrieval"),
            self._entry("snapp", "suggest", "dictionary"),
        )

        assert candidate.reason == "suggest"

    def test_rare_merchants_can_be_held_back(self, database: Database) -> None:
        (candidate,) = self._found(
            database,
            self._entry("common", "suggest", "retrieval"),
            self._entry("common", "suggest", "retrieval"),
            self._entry("once", "suggest", "retrieval"),
            min_occurrences=2,
        )

        assert candidate.merchant_key == "common"

    def test_the_limit_keeps_the_most_frequent(self, database: Database) -> None:
        (candidate,) = self._found(
            database,
            self._entry("common", "suggest", "retrieval"),
            self._entry("common", "suggest", "retrieval"),
            self._entry("rare", "suggest", "retrieval"),
            limit=1,
        )

        assert candidate.merchant_key == "common"

    def test_only_the_window_is_read(self, database: Database) -> None:
        log = PostgresCallLog(database)
        later = CallLogEntry(
            self.NOW + ONE_HOUR,
            "later",
            "later",
            "debit",
            None,
            "",
            "purchase",
            "",
            "",
            "suggest",
            "retrieval",
            "food.cafe",
            0.6,
            "",
            "",
        )
        log.write([self._entry("snapp", "suggest", "retrieval"), later])

        found = log.label_candidates(self.NOW, self.NOW + ONE_HOUR, min_occurrences=1, limit=50)

        assert [c.merchant_key for c in found] == ["snapp"]

    def test_persian_merchant_text_survives_the_round_trip(self, database: Database) -> None:
        (candidate,) = self._found(database, self._entry("کافه لمیز", "uncategorized", "none"))

        assert candidate.merchant_text == "کافه لمیز"

    def test_an_empty_window_queues_nothing(self, database: Database) -> None:
        log = PostgresCallLog(database)

        assert (
            log.label_candidates(self.NOW, self.NOW + ONE_HOUR, min_occurrences=1, limit=50) == []
        )


async def test_shorter_retention_is_honoured(database: Database, postgres_dsn: str) -> None:
    settings = _settings(postgres_dsn, call_log_retention_days=7)
    handlers, components = build_handlers(settings, embedder=FakeE5())
    assert components.storage is not None
    now = datetime(2026, 11, 4, tzinfo=UTC)
    components.storage.call_log.write(
        [
            CallLogEntry(
                now - timedelta(days=8),
                "x",
                "x",
                "debit",
                None,
                "",
                "",
                "",
                "",
                "suggest",
                "llm",
                "",
                0.5,
                "",
                "",
            )
        ]
    )

    assert handlers.purge_expired(now)["call_log"] == 1
    components.storage.close()

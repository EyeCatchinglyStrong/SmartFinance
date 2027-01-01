import asyncio
import dataclasses
import logging
from collections.abc import Sequence
from datetime import UTC, datetime, timedelta

import pytest
from prometheus_client import REGISTRY

from smartfinance_ai.config import Settings
from smartfinance_ai.knowledge import load_taxonomy
from smartfinance_ai.llm import CompletionResult
from smartfinance_ai.pipeline import (
    Cascade,
    Channel,
    Direction,
    Item,
    Level,
    Thresholds,
    TransactionType,
)
from smartfinance_ai.pipeline.call_log import (
    CallLog,
    CallLogEntry,
    FeedbackEntry,
    InMemoryCallLogStore,
    LlmCallEntry,
    LogRow,
    RequestEntry,
    hour_of,
    run_call_log_flusher,
)
from smartfinance_ai.pipeline.types import Candidate, Prediction, PreparedItem
from smartfinance_ai.server.app import build_components
from smartfinance_ai.workers.app import build_handlers
from tests.retrieval.fakes import TrigramEmbedder

CARD = "6037 9912 3456 7893"


def _counted(outcome: str) -> float:
    labels = {"outcome": outcome}
    return REGISTRY.get_sample_value("classification_log_entries_total", labels) or 0.0


class Answering:
    level = Level.RETRIEVAL

    async def classify(self, items: Sequence[PreparedItem]) -> dict[str, Candidate]:
        return {
            i.item_id: Candidate("food.cafe", 0.95, Level.RETRIEVAL, "model-x", "prompt@1")
            for i in items
        }


def _cascade(log: CallLog | None) -> Cascade:
    return Cascade(
        [Answering()],
        load_taxonomy(1),
        Thresholds(0.9, 0.5),
        call_log=log,
    )


async def _logged(*items: Item) -> list[CallLogEntry]:
    store = InMemoryCallLogStore()
    log = CallLog(store)
    await _cascade(log).classify(items)
    log.flush()
    return store.entries


async def test_one_row_per_item_with_input_and_answer() -> None:
    (entry,) = await _logged(
        Item(
            "device-item-1",
            "کافه لمیز",
            Direction.DEBIT,
            amount_bucket=5,
            bank_id="bank-melli",
            transaction_type=TransactionType.PURCHASE,
            channel=Channel.SMS,
            locale="fa-IR",
        )
    )

    assert entry.merchant_text == "کافه لمیز"
    assert entry.merchant_key == "کافهلمیز"
    assert (entry.direction, entry.amount_bucket) == ("debit", 5)
    assert (entry.bank_id, entry.transaction_type, entry.channel, entry.locale) == (
        "bank-melli",
        "purchase",
        "sms",
        "fa-IR",
    )
    assert (entry.decision, entry.level, entry.category_id) == (
        "auto_accept",
        "retrieval",
        "food.cafe",
    )
    assert (entry.confidence, entry.model_id, entry.prompt_version) == (0.95, "model-x", "prompt@1")


async def test_no_field_can_link_rows_to_a_request_or_a_person() -> None:
    (entry,) = await _logged(Item("device-item-1", "کافه لمیز", Direction.DEBIT))

    names = {f.name for f in dataclasses.fields(CallLogEntry)}
    assert not {n for n in names if "id" in n.split("_")} - {"bank_id", "category_id", "model_id"}
    assert "device-item-1" not in str(entry)
    assert entry.logged_at == entry.logged_at.replace(minute=0, second=0, microsecond=0)


async def test_only_scrubbed_text_is_kept() -> None:
    (entry,) = await _logged(
        Item("1", "کافه 45128899", Direction.DEBIT, bank_id=CARD, locale=f"fa {CARD}")
    )

    assert "7893" not in str(entry)
    assert entry.merchant_text == "کافه <NUM>"
    assert entry.bank_id == "<CARD>"
    assert entry.locale == "fa <CARD>"


async def test_uncategorized_is_logged_too() -> None:
    log_store = InMemoryCallLogStore()
    log = CallLog(log_store)
    cascade = Cascade([], load_taxonomy(1), Thresholds(0.9, 0.5), call_log=log)

    await cascade.classify([Item("1", "نامعلوم", Direction.DEBIT)])
    log.flush()

    (entry,) = log_store.entries
    assert (entry.decision, entry.level, entry.category_id) == ("uncategorized", "none", "")


async def test_text_postgres_would_refuse_is_cleaned() -> None:
    (entry,) = await _logged(
        Item("1", "کافه\x00\ud800لمیز", Direction.DEBIT, bank_id="a\x00b", amount_bucket=2**40)
    )

    assert "\x00" not in entry.merchant_text + entry.merchant_key + entry.bank_id
    entry.merchant_text.encode("utf-8")
    entry.merchant_key.encode("utf-8")
    assert entry.amount_bucket is None


class TestRequestsAndLlmCalls:
    """What the quality dashboard needs besides the answers."""

    @pytest.mark.parametrize(("seconds", "ms"), [(0.0, 0), (0.0001, 1), (0.024, 24), (1.5, 1500)])
    def test_a_request_is_its_duration(self, seconds: float, ms: int) -> None:
        store = InMemoryCallLogStore()
        log = CallLog(store)
        before = hour_of(datetime.now(UTC))

        log.record_request(seconds)

        assert log.flush() == 1
        assert store.rows in (
            [RequestEntry(before, ms)],
            [RequestEntry(hour_of(datetime.now(UTC)), ms)],
        )

    def test_an_llm_call_is_its_tokens_and_cost(self) -> None:
        store = InMemoryCallLogStore()
        log = CallLog(store)
        answer = CompletionResult({"merchant": "کافه محرمانه"}, "primary", "model-x\x00", 900, 50)

        log.record_llm_call("voice_label", answer, 97_500)
        log.flush()

        (row,) = store.rows
        assert isinstance(row, LlmCallEntry)
        assert (row.purpose, row.model_id) == ("voice_label", "model-x")
        assert (row.input_tokens, row.output_tokens, row.cost_micro_cents) == (900, 50, 97_500)
        assert "محرمانه" not in str(row)

    @pytest.mark.parametrize("entry", [RequestEntry, LlmCallEntry, FeedbackEntry])
    def test_no_field_can_link_them_to_an_answer_or_a_person(self, entry: type[LogRow]) -> None:
        names = {f.name for f in dataclasses.fields(entry)}

        assert "logged_at" in names
        assert not {n for n in names if "id" in n.split("_")} - {"model_id"}

    def test_they_share_the_buffer(self) -> None:
        log = CallLog(InMemoryCallLogStore(), max_buffered=1)
        dropped = _counted("dropped")

        log.record_request(0.1)
        log.record_request(0.1)

        assert _counted("dropped") == dropped + 1
        assert log.flush() == 1


def test_the_hour_is_all_that_is_kept_of_a_time() -> None:
    assert hour_of(datetime(2027, 1, 1, 13, 59, 59, 999, tzinfo=UTC)) == datetime(
        2027, 1, 1, 13, tzinfo=UTC
    )


async def test_long_labels_are_cut() -> None:
    (entry,) = await _logged(Item("1", "x", Direction.DEBIT, bank_id="b" * 500, locale="l" * 500))

    assert len(entry.bank_id) == len(entry.locale) == 64


async def test_full_buffer_drops_and_counts() -> None:
    store = InMemoryCallLogStore()
    log = CallLog(store, max_buffered=2)
    dropped = _counted("dropped")

    await _cascade(log).classify([Item(str(n), "x", Direction.DEBIT) for n in range(3)])
    await _cascade(log).classify([Item("a", "x", Direction.DEBIT)])

    assert _counted("dropped") == dropped + 2
    assert log.flush() == 2
    assert log.flush() == 0


async def test_failed_write_drops_counts_and_does_not_quote_the_row(
    caplog: pytest.LogCaptureFixture,
) -> None:
    class Broken(InMemoryCallLogStore):
        def write(self, rows: Sequence[LogRow]) -> None:
            raise RuntimeError(f"bad row {rows[0]}")

    log = CallLog(Broken())
    dropped = _counted("dropped")

    (prediction,) = await _cascade(log).classify([Item("1", "کافه محرمانه", Direction.DEBIT)])
    with caplog.at_level(logging.ERROR):
        assert log.flush() == 0

    assert prediction.category_id == "food.cafe"
    assert _counted("dropped") == dropped + 1
    assert "call log write failed" in caplog.text
    assert "محرمانه" not in caplog.text
    assert log.flush() == 0  # not retried


async def test_bad_entry_never_fails_the_classification(
    monkeypatch: pytest.MonkeyPatch, caplog: pytest.LogCaptureFixture
) -> None:
    def explode(*_: object) -> CallLogEntry:
        raise ValueError("boom")

    monkeypatch.setattr("smartfinance_ai.pipeline.call_log._entry", explode)
    log = CallLog(InMemoryCallLogStore())
    dropped = _counted("dropped")

    (prediction,) = await _cascade(log).classify([Item("1", "x", Direction.DEBIT)])

    assert prediction.category_id == "food.cafe"
    assert _counted("dropped") == dropped + 1


def test_written_rows_are_counted() -> None:
    store = InMemoryCallLogStore()
    log = CallLog(store)
    log.record(
        [PreparedItem(Item("1", "x"), "x", "x")],  # type: ignore[arg-type]
        [Prediction("1", "x", "uncategorized", "none")],  # type: ignore[arg-type]
    )
    written = _counted("written")

    assert log.flush() == 1

    assert _counted("written") == written + 1


async def test_flusher_writes_in_the_background() -> None:
    store = InMemoryCallLogStore()
    log = CallLog(store)
    flusher = asyncio.create_task(run_call_log_flusher(log, 0.01))
    try:
        await _cascade(log).classify([Item("1", "x", Direction.DEBIT)])
        async with asyncio.timeout(5):
            while not store.entries:
                await asyncio.sleep(0.01)
    finally:
        flusher.cancel()


def test_no_postgres_means_no_call_log() -> None:
    components = build_components(Settings(_env_file=None, retrieval_enabled=False))

    assert components.call_log is None


class TestPurge:
    NOW = datetime(2026, 11, 4, tzinfo=UTC)

    @staticmethod
    def _entry(at: datetime) -> CallLogEntry:
        return CallLogEntry(
            at, "x", "x", "debit", None, "", "", "", "", "suggest", "llm", "", 0.5, "", ""
        )

    def test_old_rows_go_and_recent_rows_stay(self) -> None:
        handlers, _ = build_handlers(
            Settings(_env_file=None, retrieval_enabled=False), embedder=TrigramEmbedder()
        )
        store = InMemoryCallLogStore()
        handlers._call_log = store
        store.write(
            [
                self._entry(self.NOW - timedelta(days=31)),
                self._entry(self.NOW - timedelta(days=30)),
                self._entry(self.NOW - timedelta(days=1)),
            ]
        )

        purged = handlers.purge_expired(self.NOW)

        assert purged["call_log"] == 1
        assert len(store.entries) == 2

    def test_nothing_reported_without_a_store(self) -> None:
        handlers, _ = build_handlers(
            Settings(_env_file=None, retrieval_enabled=False), embedder=TrigramEmbedder()
        )

        assert "call_log" not in handlers.purge_expired(self.NOW)

import json
from datetime import UTC, datetime, timedelta
from pathlib import Path

import pytest

from smartfinance_ai.evals.dataset import DatasetError, load_dataset
from smartfinance_ai.knowledge import load_taxonomy
from smartfinance_ai.pipeline.call_log import (
    CallLogEntry,
    InMemoryCallLogStore,
    LabelCandidate,
    needs_label,
)
from smartfinance_ai.quality import build_queue, labeled_keys, rank, write_queue

SINCE = datetime(2026, 11, 1, tzinfo=UTC)
UNTIL = datetime(2026, 11, 8, tzinfo=UTC)


def _candidate(key: str, reason: str, occurrences: int) -> LabelCandidate:
    return LabelCandidate(
        merchant_key=key,
        merchant_text=key,
        occurrences=occurrences,
        reason=reason,
        direction="debit",
        transaction_type="purchase",
        category_id="food.cafe",
        mean_confidence=0.6,
    )


class TestNeedsLabel:
    def test_an_item_the_cascade_could_not_answer_is_a_coverage_gap(self) -> None:
        assert needs_label("uncategorized", "none") == "uncategorized"

    def test_an_llm_answer_costs_tokens_every_time(self) -> None:
        assert needs_label("auto_accept", "llm") == "llm"

    def test_a_suggestion_makes_the_user_confirm_it(self) -> None:
        assert needs_label("suggest", "retrieval") == "suggest"

    def test_a_free_auto_accept_is_already_known(self) -> None:
        assert needs_label("auto_accept", "dictionary") is None
        assert needs_label("auto_accept", "cache") is None

    def test_an_uncategorized_item_outranks_the_level_it_came_from(self) -> None:
        assert needs_label("uncategorized", "llm") == "uncategorized"


class TestRank:
    def test_coverage_gaps_come_before_merchants_that_merely_cost_tokens(self) -> None:
        ranked = rank(
            [
                _candidate("cheap", "suggest", 9000),
                _candidate("costly", "llm", 50),
                _candidate("unknown", "uncategorized", 3),
            ]
        )

        assert [c.merchant_key for c in ranked] == ["unknown", "costly", "cheap"]

    def test_within_one_reason_the_most_frequent_comes_first(self) -> None:
        ranked = rank(
            [
                _candidate("rare", "llm", 2),
                _candidate("common", "llm", 900),
                _candidate("middling", "llm", 40),
            ]
        )

        assert [c.merchant_key for c in ranked] == ["common", "middling", "rare"]


class TestBuildQueue:
    def test_every_row_carries_its_reason_and_what_it_would_fix(self) -> None:
        (row,) = build_queue([_candidate("snapp", "llm", 42)])

        assert row["merchant_text"] == "snapp"
        assert row["tags"] == ["from-log", "llm"]
        assert row["occurrences"] == 42
        assert row["cascade_said"] == "food.cafe"

    def test_the_label_is_left_empty_for_a_human(self) -> None:
        (row,) = build_queue([_candidate("snapp", "llm", 42)])

        assert row["expected"] == ""

    def test_ids_are_unique_and_follow_the_ranking(self) -> None:
        rows = build_queue(
            [_candidate("b", "llm", 1), _candidate("a", "uncategorized", 1)],
        )

        assert [row["id"] for row in rows] == ["log0001", "log0002"]
        assert [row["merchant_text"] for row in rows] == ["a", "b"]

    def test_merchants_already_labeled_are_not_queued_again(self) -> None:
        rows = build_queue(
            [_candidate("snapp", "llm", 9), _candidate("digikala", "llm", 8)],
            exclude={"snapp"},
        )

        assert [row["merchant_text"] for row in rows] == ["digikala"]

    def test_nothing_to_label_is_an_empty_queue_not_an_error(self) -> None:
        assert build_queue([]) == []


class TestWriteQueue:
    def test_the_file_is_json_lines_that_keeps_persian_readable(self, tmp_path: Path) -> None:
        out = tmp_path / "queue.jsonl"

        write_queue(out, build_queue([_candidate("کافه لمیز", "uncategorized", 4)]))

        (line,) = out.read_text(encoding="utf-8").splitlines()
        assert "کافه لمیز" in line  # not \u-escaped, so a labeller can read it
        assert json.loads(line)["merchant_text"] == "کافه لمیز"

    def test_an_empty_queue_writes_an_empty_file(self, tmp_path: Path) -> None:
        out = tmp_path / "queue.jsonl"

        write_queue(out, [])

        assert out.read_text() == ""

    def test_the_eval_loader_refuses_the_queue_until_it_is_labeled(self, tmp_path: Path) -> None:
        """A half-labeled worklist must not quietly become an eval dataset."""
        out = tmp_path / "queue.jsonl"
        write_queue(out, build_queue([_candidate("snapp", "llm", 9)]))

        with pytest.raises(DatasetError, match="unknown label"):
            load_dataset(out, load_taxonomy(1))

    def test_a_labeled_queue_loads_as_a_dataset(self, tmp_path: Path) -> None:
        out = tmp_path / "queue.jsonl"
        rows = build_queue([_candidate("snapp", "llm", 9)])
        rows[0]["expected"] = "transport.ride_hailing"
        write_queue(out, rows)

        (case,) = load_dataset(out, load_taxonomy(1))

        assert case.expected == "transport.ride_hailing"
        assert case.item.merchant_text == "snapp"
        assert case.tags == ("from-log", "llm")


class TestLabeledKeys:
    def test_merchants_are_matched_by_key_not_by_spelling(self, tmp_path: Path) -> None:
        """The dictionary keys on the merchant key, so a variant is already covered."""
        path = tmp_path / "golden.jsonl"
        path.write_text(json.dumps({"merchant_text": "کافه لمیز"}) + "\n", encoding="utf-8")

        keys = labeled_keys([path])

        assert keys == {"کافهلمیز"}

    def test_several_datasets_are_pooled(self, tmp_path: Path) -> None:
        first, second = tmp_path / "a.jsonl", tmp_path / "b.jsonl"
        first.write_text(json.dumps({"merchant_text": "snapp"}) + "\n", encoding="utf-8")
        second.write_text(json.dumps({"merchant_text": "digikala"}) + "\n", encoding="utf-8")

        assert labeled_keys([first, second]) == {"snapp", "digikala"}

    def test_blank_lines_and_unlabeled_rows_are_tolerated(self, tmp_path: Path) -> None:
        path = tmp_path / "queue.jsonl"
        path.write_text(
            json.dumps({"merchant_text": "snapp", "expected": ""}) + "\n\n", encoding="utf-8"
        )

        assert labeled_keys([path]) == {"snapp"}

    def test_the_shipped_golden_set_is_read_as_keys(self) -> None:
        keys = labeled_keys([Path("evals/datasets/golden_v1.jsonl")])

        assert "snapp" in keys


class TestLabelCandidates:
    """The grouping the queue is built from, as the in-memory store does it."""

    @staticmethod
    def _store(*rows: tuple[str, str, str]) -> InMemoryCallLogStore:
        store = InMemoryCallLogStore()
        store.write(
            [
                CallLogEntry(
                    SINCE,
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
                    0.6,
                    "",
                    "",
                )
                for key, decision, level in rows
            ]
        )
        return store

    def _candidates(
        self, store: InMemoryCallLogStore, *, min_occurrences: int = 1, limit: int = 100
    ) -> list[LabelCandidate]:
        return store.label_candidates(SINCE, UNTIL, min_occurrences=min_occurrences, limit=limit)

    def test_merchants_the_dictionary_answers_for_free_are_not_candidates(self) -> None:
        store = self._store(("snapp", "auto_accept", "dictionary"), ("x", "auto_accept", "cache"))

        assert self._candidates(store) == []

    def test_one_row_per_merchant_key_counting_its_items(self) -> None:
        store = self._store(
            ("snapp", "auto_accept", "llm"),
            ("snapp", "auto_accept", "llm"),
            ("snapp", "auto_accept", "llm"),
        )

        (candidate,) = self._candidates(store)

        assert (candidate.merchant_key, candidate.occurrences) == ("snapp", 3)
        assert candidate.reason == "llm"

    def test_a_merchant_that_was_ever_uncategorized_stays_a_coverage_gap(self) -> None:
        """Even once the LLM started guessing it, the gap is the thing worth fixing."""
        store = self._store(
            ("snapp", "auto_accept", "llm"),
            ("snapp", "auto_accept", "llm"),
            ("snapp", "uncategorized", "none"),
        )

        (candidate,) = self._candidates(store)

        assert candidate.reason == "uncategorized"

    def test_rare_merchants_can_be_held_back(self) -> None:
        store = self._store(
            ("common", "suggest", "retrieval"),
            ("common", "suggest", "retrieval"),
            ("once", "suggest", "retrieval"),
        )

        (candidate,) = self._candidates(store, min_occurrences=2)

        assert candidate.merchant_key == "common"

    def test_the_limit_keeps_the_most_frequent(self) -> None:
        store = self._store(
            ("common", "suggest", "retrieval"),
            ("common", "suggest", "retrieval"),
            ("rare", "suggest", "retrieval"),
        )

        (candidate,) = self._candidates(store, limit=1)

        assert candidate.merchant_key == "common"

    def test_only_the_window_is_read(self) -> None:
        store = self._store(("snapp", "suggest", "retrieval"))
        store.entries.append(
            CallLogEntry(
                UNTIL + timedelta(days=1),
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
        )

        (candidate,) = self._candidates(store)

        assert candidate.merchant_key == "snapp"

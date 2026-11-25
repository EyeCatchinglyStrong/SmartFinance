import json
from datetime import UTC, datetime, timedelta

import pytest

from smartfinance_ai.pipeline.call_log import CallLogEntry, InMemoryCallLogStore, Tally
from smartfinance_ai.quality import Targets, compute_operating_report

SINCE = datetime(2026, 11, 1, tzinfo=UTC)
UNTIL = datetime(2026, 11, 8, tzinfo=UTC)


def test_rates_are_shares_of_every_item_in_the_window() -> None:
    report = compute_operating_report(
        [
            Tally("dictionary", "auto_accept", 70, 70 * 0.97),
            Tally("llm", "auto_accept", 10, 10 * 0.92),
            Tally("retrieval", "suggest", 15, 15 * 0.60),
            Tally("none", "uncategorized", 5, 0.0),
        ],
        SINCE,
        UNTIL,
    )

    assert report.n == 100
    assert report.llm_share == pytest.approx(0.10)
    assert report.auto_rate == pytest.approx(0.80)
    assert report.suggest_rate == pytest.approx(0.15)
    assert report.uncategorized_rate == pytest.approx(0.05)


def test_levels_are_ranked_by_use_and_carry_mean_confidence() -> None:
    report = compute_operating_report(
        [
            Tally("llm", "auto_accept", 1, 0.9),
            Tally("dictionary", "auto_accept", 3, 3 * 0.97),
            Tally("dictionary", "suggest", 1, 0.6),
        ],
        SINCE,
        UNTIL,
    )

    dictionary, llm = report.by_level
    assert (dictionary.level, dictionary.items) == ("dictionary", 4)
    assert dictionary.share == pytest.approx(4 / 5)
    assert dictionary.mean_confidence == pytest.approx((3 * 0.97 + 0.6) / 4)
    assert (llm.level, llm.items) == ("llm", 1)


def test_uncategorized_items_stay_out_of_mean_confidence() -> None:
    """Their confidence belongs to a candidate that lost, so it is not an answer."""
    report = compute_operating_report(
        [
            Tally("retrieval", "suggest", 2, 2 * 0.70),
            Tally("retrieval", "uncategorized", 8, 8 * 0.10),
        ],
        SINCE,
        UNTIL,
    )

    (retrieval,) = report.by_level
    assert (retrieval.items, retrieval.shown) == (10, 2)
    assert retrieval.mean_confidence == pytest.approx(0.70)


def test_a_level_that_only_ever_lost_has_no_confidence_rather_than_zero() -> None:
    report = compute_operating_report([Tally("none", "uncategorized", 4, 0.0)], SINCE, UNTIL)

    (level,) = report.by_level
    assert (level.items, level.shown) == (4, 0)
    assert report.uncategorized_rate == 1.0
    assert "| none | 4 | 100.0% | - |" in report.to_markdown()
    assert report.to_dict()["by_level"][0]["mean_confidence"] is None


def test_an_empty_window_is_zero_items_not_a_division_by_zero() -> None:
    report = compute_operating_report([], SINCE, UNTIL)

    assert (report.n, report.llm_share, report.auto_rate) == (0, 0.0, 0.0)
    assert report.by_level == ()
    assert "no classification calls logged" in report.to_markdown()


def test_a_window_that_ends_before_it_starts_is_refused() -> None:
    with pytest.raises(ValueError, match="until must be after since"):
        compute_operating_report([], UNTIL, SINCE)


def test_json_output_holds_the_window_and_every_rate() -> None:
    report = compute_operating_report([Tally("llm", "suggest", 2, 1.2)], SINCE, UNTIL)

    payload = json.loads(json.dumps(report.to_dict()))

    assert payload["since"] == SINCE.isoformat()
    assert payload["until"] == UNTIL.isoformat()
    assert payload["llm_share"] == 1.0
    assert payload["by_level"] == [
        {"level": "llm", "items": 2, "share": 1.0, "shown": 2, "mean_confidence": 0.6}
    ]


def test_markdown_shows_the_rates_and_one_row_per_level() -> None:
    report = compute_operating_report(
        [Tally("dictionary", "auto_accept", 9, 9 * 0.97), Tally("llm", "suggest", 1, 0.6)],
        SINCE,
        UNTIL,
    )

    markdown = report.to_markdown()

    assert "| LLM share | 10.0% |" in markdown
    assert "| auto-accept rate | 90.0% |" in markdown
    assert "| dictionary | 9 | 90.0% | 0.970 |" in markdown


class TestTargets:
    REPORT = compute_operating_report(
        [Tally("llm", "auto_accept", 2, 1.8), Tally("none", "uncategorized", 8, 0.0)],
        SINCE,
        UNTIL,
    )

    def test_nothing_is_checked_by_default(self) -> None:
        assert Targets().failures(self.REPORT) == []

    def test_a_rate_above_its_target_is_named_with_both_numbers(self) -> None:
        (failure,) = Targets(max_llm_share=0.1).failures(self.REPORT)

        assert failure == "llm_share 0.200 vs target 0.100"

    def test_a_rate_at_its_target_passes(self) -> None:
        assert Targets(max_llm_share=0.2).failures(self.REPORT) == []

    def test_every_missed_target_is_reported_not_only_the_first(self) -> None:
        targets = Targets(max_llm_share=0.1, max_uncategorized_rate=0.5)

        assert len(targets.failures(self.REPORT)) == 2


class TestTally:
    """The grouping the report is computed from, as the in-memory store does it."""

    @staticmethod
    def _store(*at: datetime) -> InMemoryCallLogStore:
        store = InMemoryCallLogStore()
        store.write(
            [
                CallLogEntry(
                    moment,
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
                    0.6,
                    "",
                    "",
                )
                for moment in at
            ]
        )
        return store

    def test_rows_are_grouped_by_level_and_decision(self) -> None:
        store = self._store(SINCE, SINCE + timedelta(hours=1))

        (tally,) = store.tally(SINCE, UNTIL)

        assert (tally.level, tally.decision, tally.items) == ("llm", "suggest", 2)
        assert tally.confidence_sum == pytest.approx(1.2)

    def test_the_window_includes_since_and_excludes_until(self) -> None:
        store = self._store(SINCE - timedelta(hours=1), SINCE, UNTIL)

        (tally,) = store.tally(SINCE, UNTIL)

        assert tally.items == 1

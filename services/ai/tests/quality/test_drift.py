import json
import math
from datetime import UTC, datetime, timedelta

import pytest

from smartfinance_ai.pipeline.call_log import Tally
from smartfinance_ai.quality import (
    DriftLimits,
    OperatingReport,
    compute_drift,
    compute_operating_report,
    population_stability_index,
    windows,
)
from smartfinance_ai.quality.drift import PSI_MAJOR, PSI_MODERATE

UNTIL = datetime(2026, 11, 8, tzinfo=UTC)
SPLIT = UNTIL - timedelta(days=7)
START = SPLIT - timedelta(days=7)


def _report(*tallies: Tally, recent: bool = True) -> OperatingReport:
    since, until = (SPLIT, UNTIL) if recent else (START, SPLIT)
    return compute_operating_report(tallies, since, until)


def _mix(
    dictionary: int, llm: int, uncategorized: int = 0, *, recent: bool = True
) -> OperatingReport:
    """A window of the given level mix, every answer auto-accepted at 0.9."""
    tallies = [
        Tally("dictionary", "auto_accept", dictionary, dictionary * 0.9),
        Tally("llm", "auto_accept", llm, llm * 0.9),
    ]
    if uncategorized:
        tallies.append(Tally("none", "uncategorized", uncategorized, 0.0))
    return _report(*(t for t in tallies if t.items), recent=recent)


class TestPopulationStabilityIndex:
    def test_identical_distributions_do_not_move(self) -> None:
        mix = {"dictionary": 0.8, "llm": 0.2}

        assert population_stability_index(mix, mix) == 0.0

    def test_it_is_symmetric(self) -> None:
        a, b = {"dictionary": 0.8, "llm": 0.2}, {"dictionary": 0.6, "llm": 0.4}

        assert population_stability_index(a, b) == pytest.approx(population_stability_index(b, a))

    def test_a_bigger_move_scores_higher(self) -> None:
        base = {"dictionary": 0.9, "llm": 0.1}
        small = population_stability_index(base, {"dictionary": 0.85, "llm": 0.15})
        large = population_stability_index(base, {"dictionary": 0.4, "llm": 0.6})

        assert small < large
        assert small < PSI_MODERATE < PSI_MAJOR < large

    def test_a_level_that_disappears_scores_high_but_finite(self) -> None:
        """An absent share is floored, so the logarithm stays finite (llm down, say)."""
        psi = population_stability_index({"dictionary": 0.5, "llm": 0.5}, {"dictionary": 1.0})

        assert math.isfinite(psi)
        assert psi > PSI_MAJOR

    def test_a_level_that_appears_is_drift_too(self) -> None:
        psi = population_stability_index({"dictionary": 1.0}, {"dictionary": 0.5, "llm": 0.5})

        assert psi > PSI_MAJOR


class TestComputeDrift:
    def test_an_unchanged_service_reports_no_shift(self) -> None:
        drift = compute_drift(_mix(900, 100, recent=False), _mix(900, 100))

        assert drift.comparable
        assert drift.level_mix_psi == pytest.approx(0.0)
        assert all(s.delta == pytest.approx(0.0) for s in drift.rates)

    def test_work_moving_to_the_llm_shows_in_the_mix_and_the_rate(self) -> None:
        drift = compute_drift(_mix(950, 50, recent=False), _mix(700, 300))

        assert drift.level_mix_psi > PSI_MODERATE
        llm = next(s for s in drift.rates if s.name == "llm_share")
        assert llm.baseline == pytest.approx(0.05)
        assert llm.recent == pytest.approx(0.30)
        assert llm.delta == pytest.approx(0.25)

    def test_items_falling_out_of_the_cascade_show_as_uncategorized(self) -> None:
        drift = compute_drift(_mix(1000, 0, recent=False), _mix(600, 0, 400))

        shifts = {s.name: s for s in drift.rates}
        assert shifts["uncategorized_rate"].delta == pytest.approx(0.4)
        assert shifts["auto_rate"].delta == pytest.approx(-0.4)

    def test_a_level_answering_with_less_conviction_is_reported_per_level(self) -> None:
        baseline = _report(Tally("llm", "auto_accept", 600, 600 * 0.95), recent=False)
        recent = _report(Tally("llm", "auto_accept", 600, 600 * 0.80))

        (shift,) = compute_drift(baseline, recent).confidence

        assert shift.name == "llm"
        assert shift.delta == pytest.approx(-0.15)

    def test_a_level_present_in_only_one_window_has_no_confidence_to_compare(self) -> None:
        baseline = _report(Tally("dictionary", "auto_accept", 600, 600 * 0.97), recent=False)
        recent = _report(
            Tally("dictionary", "auto_accept", 600, 600 * 0.97),
            Tally("llm", "auto_accept", 600, 600 * 0.9),
        )

        levels = {s.name for s in compute_drift(baseline, recent).confidence}

        assert levels == {"dictionary"}

    def test_a_level_with_nothing_shown_is_not_a_confidence_of_zero(self) -> None:
        baseline = _report(Tally("none", "uncategorized", 600, 0.0), recent=False)
        recent = _report(Tally("none", "uncategorized", 600, 0.0))

        assert compute_drift(baseline, recent).confidence == ()

    def test_too_few_items_is_not_comparable(self) -> None:
        drift = compute_drift(_mix(90, 10, recent=False), _mix(70, 30), min_items=500)

        assert not drift.comparable
        assert "too few items" in drift.to_markdown()

    def test_a_thin_window_on_either_side_is_enough_to_stop_the_comparison(self) -> None:
        assert not compute_drift(_mix(900, 100, recent=False), _mix(7, 3)).comparable
        assert not compute_drift(_mix(7, 3, recent=False), _mix(900, 100)).comparable

    def test_the_psi_is_still_computed_so_a_thin_window_can_be_inspected(self) -> None:
        drift = compute_drift(_mix(90, 10, recent=False), _mix(40, 60))

        assert not drift.comparable
        assert drift.level_mix_psi > PSI_MODERATE


class TestDriftLimits:
    DRIFT = compute_drift(_mix(950, 50, recent=False), _mix(600, 300, 100))

    def test_nothing_is_checked_by_default(self) -> None:
        assert DriftLimits().failures(self.DRIFT) == []

    def test_a_mix_that_moved_too_far_is_named(self) -> None:
        (failure,) = DriftLimits(max_psi=0.1).failures(self.DRIFT)

        assert failure.startswith("level_mix_psi")
        assert "vs limit 0.100" in failure

    def test_a_rising_llm_share_is_caught(self) -> None:
        (failure,) = DriftLimits(max_llm_share_increase=0.1).failures(self.DRIFT)

        assert failure == "llm_share increase 0.250 vs limit 0.100"

    def test_a_falling_rate_is_never_a_failure(self) -> None:
        improved = compute_drift(_mix(600, 300, 100, recent=False), _mix(950, 50))

        limits = DriftLimits(max_llm_share_increase=0.0, max_uncategorized_increase=0.0)

        assert limits.failures(improved) == []

    def test_windows_that_cannot_be_compared_fail_nothing(self) -> None:
        thin = compute_drift(_mix(9, 1, recent=False), _mix(4, 6))
        limits = DriftLimits(max_psi=0.0, max_llm_share_increase=0.0)

        assert limits.failures(thin) == []


class TestWindows:
    def test_the_baseline_sits_immediately_before_the_recent_window(self) -> None:
        start, split = windows(UNTIL, days=7, baseline_days=7)

        assert (split, start) == (UNTIL - timedelta(days=7), UNTIL - timedelta(days=14))

    def test_the_windows_can_be_different_lengths(self) -> None:
        start, split = windows(UNTIL, days=1, baseline_days=28)

        assert (UNTIL - split).days == 1
        assert (split - start).days == 28

    def test_the_windows_do_not_overlap_and_leave_no_gap(self) -> None:
        start, split = windows(UNTIL, days=3, baseline_days=11)

        assert start < split < UNTIL
        assert (split - start) + (UNTIL - split) == UNTIL - start


def test_json_output_holds_both_windows_and_every_shift() -> None:
    drift = compute_drift(_mix(950, 50, recent=False), _mix(700, 300))

    payload = json.loads(json.dumps(drift.to_dict()))

    assert payload["comparable"] is True
    assert payload["baseline"]["since"] == START.isoformat()
    assert payload["recent"]["until"] == UNTIL.isoformat()
    assert {s["name"] for s in payload["rates"]} == {
        "llm_share",
        "auto_rate",
        "suggest_rate",
        "uncategorized_rate",
    }
    assert payload["level_mix_psi"] > 0


def test_markdown_names_the_verdict_and_shows_signed_changes() -> None:
    drift = compute_drift(_mix(950, 50, recent=False), _mix(600, 400))

    markdown = drift.to_markdown()

    assert "major shift" in markdown
    assert "| llm_share | 5.0% | 40.0% | +35.0% |" in markdown


def test_a_stable_service_says_so() -> None:
    assert "stable" in compute_drift(_mix(900, 100, recent=False), _mix(895, 105)).to_markdown()

"""The numbers of the quality dashboard (018 T023, research R8)."""

from datetime import UTC, datetime, timedelta

import pytest
from hypothesis import given
from hypothesis import strategies as st

from smartfinance_ai.pipeline import Level
from smartfinance_ai.pipeline.call_log import Tally, Usage
from smartfinance_ai.quality import (
    Bucket,
    QualityStats,
    Targets,
    compute_operating_report,
    compute_quality_stats,
    shares_bp,
)

SINCE = datetime(2027, 1, 1, tzinfo=UTC)
NOTHING = Usage((0, 0, 0), 0, 0, 0, 0)


def _stats(*tallies: Tally, usage: Usage = NOTHING, targets: Targets | None = None) -> QualityStats:
    report = compute_operating_report(tallies, SINCE, SINCE + timedelta(days=1))
    return compute_quality_stats(report, usage, targets or Targets())


class TestShares:
    def test_they_add_up_although_none_is_round(self) -> None:
        assert shares_bp([1, 1, 1]) == [3334, 3333, 3333]
        assert shares_bp([2, 1, 0]) == [6667, 3333, 0]

    def test_nothing_has_no_shares(self) -> None:
        assert shares_bp([0, 0]) == [0, 0]

    @given(st.lists(st.integers(0, 10**9), min_size=1, max_size=8).filter(any))
    def test_they_are_exact_to_a_basis_point(self, counts: list[int]) -> None:
        shares = shares_bp(counts)

        assert sum(shares) == 10_000
        for count, share in zip(counts, shares, strict=True):
            assert abs(share - 10_000 * count / sum(counts)) < 1
            assert share == 0 if count == 0 else share >= 0


def test_levels_cover_every_prediction() -> None:
    stats = _stats(
        Tally("dictionary", "auto_accept", 50, 48.5),
        Tally("cache", "auto_accept", 20, 19.0),
        Tally("retrieval", "suggest", 14, 9.0),
        Tally("llm", "auto_accept", 9, 8.5),
        Tally("llm", "suggest", 1, 0.6),
        Tally("none", "uncategorized", 6, 0.0),
    )

    assert stats.predictions == 100
    assert stats.levels_bp == {
        Level.CACHE: 2_000,
        Level.DICTIONARY: 5_000,
        Level.RETRIEVAL: 1_400,
        Level.LLM: 1_000,
        Level.NONE: 600,
    }
    # What no level answered was not resolved offline either.
    assert stats.offline_bp == 8_400


def test_buckets_come_as_the_dashboard_shows_them() -> None:
    stats = _stats(usage=Usage((10, 22, 68), 0, 0, 0, 0))

    assert stats.buckets == (
        Bucket(9_500, 10_000, 6_800),
        Bucket(8_000, 9_500, 2_200),
        Bucket(0, 8_000, 1_000),
    )


@pytest.mark.parametrize(
    ("micro_cents", "cents"),
    [(0, 0), (499_999, 0), (500_000, 1), (141_600_000, 142), (2**53 * 10**6 + 1, 2**53)],
)
def test_cost_is_whole_cents(micro_cents: int, cents: int) -> None:
    assert _stats(usage=Usage((0, 0, 0), 0, micro_cents, 0, 0)).llm_cost_cents == cents


class TestAccuracy:
    """Confirmed without a change, among the answers somebody judged."""

    def _judged(
        self, confirmed: int, corrected: int, targets: Targets | None = None
    ) -> QualityStats:
        usage = Usage((0, 0, 0), 0, 0, confirmed, corrected)
        return _stats(Tally("llm", "suggest", 1_000, 700), usage=usage, targets=targets)

    def test_it_is_the_share_users_confirmed(self) -> None:
        assert self._judged(942, 58).accuracy_bp == 9_420
        assert self._judged(2, 1).accuracy_bp == 6_667
        assert self._judged(5, 0).accuracy_bp == 10_000

    def test_corrections_alone_do_not_measure_it(self) -> None:
        """An app that only sends corrections would look like one that is always wrong."""
        stats = self._judged(0, 500, Targets(min_accuracy=0.9))

        assert stats.accuracy_bp == 0
        assert stats.failing == ()

    def test_below_the_target_the_service_is_not_healthy(self) -> None:
        targets = Targets(min_accuracy=0.9)

        assert self._judged(90, 10, targets).failing == ()
        assert self._judged(89, 11, targets).failing == ("accuracy 0.890 vs target 0.900",)

    def test_a_few_judgements_fail_no_gate(self) -> None:
        targets = Targets(min_accuracy=0.9)

        assert self._judged(1, 1, targets).failing == ()
        assert self._judged(15, 15, targets).failing != ()


def test_the_limits_of_the_report_count_as_well() -> None:
    tallies = (
        Tally("llm", "auto_accept", 20, 18.0),
        Tally("dictionary", "auto_accept", 70, 67.9),
        Tally("none", "uncategorized", 10, 0.0),
    )

    assert _stats(*tallies).failing == ()
    strict = Targets(max_llm_share=0.10, max_uncategorized_rate=0.05)
    assert _stats(*tallies, targets=strict).failing == (
        "llm_share 0.200 vs target 0.100",
        "uncategorized_rate 0.100 vs target 0.050",
    )


def test_a_quiet_day_is_a_healthy_one() -> None:
    stats = _stats(targets=Targets(0.1, 0.1, 0.9))

    assert stats.predictions == 0
    assert set(stats.levels_bp.values()) == {0}
    assert [bucket.share_bp for bucket in stats.buckets] == [0, 0, 0]
    assert stats.failing == ()

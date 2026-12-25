from datetime import UTC, datetime, timedelta

from smartfinance_ai.voice.matcher import (
    MIN_TOLERANCE_MINOR,
    is_ambiguous,
    match,
    rank,
    replaces_user_label,
    tolerance_for,
)
from smartfinance_ai.voice.types import Candidate, Direction, LabelSource

NOW = datetime(2026, 12, 8, 12, 0, tzinfo=UTC)
SPOKEN = 1_200_000  # "۱۲۰": 120 thousand Toman


def row(
    row_id: str,
    amount_minor: int,
    *,
    days_ago: float = 3,
    label: LabelSource = LabelSource.NONE,
    merchant: str = "",
    direction: Direction = Direction.DEBIT,
) -> Candidate:
    return Candidate(
        row_id=row_id,
        amount_minor=amount_minor,
        occurred_at=NOW - timedelta(days=days_ago),
        merchant_display=merchant,
        label_source=label,
        direction=direction,
    )


class TestTolerance:
    def test_is_a_tenth_of_what_was_said(self) -> None:
        assert tolerance_for(1_200_000) == 120_000

    def test_never_falls_below_the_floor(self) -> None:
        assert tolerance_for(100) == MIN_TOLERANCE_MINOR


class TestWorkedExample:
    """«۱۲۰ اسنپ»: the unlabelled 123,500 row wins over an اسنپ row the user labelled."""

    def test_an_unlabelled_row_beats_a_closer_one_the_user_labelled(self) -> None:
        unlabelled = row("new", 1_235_000)
        user_labelled = row("old", 1_150_000, label=LabelSource.USER, merchant="اسنپ")

        best = match([user_labelled, unlabelled], amount_minor=SPOKEN, now=NOW)

        assert [c.row_id for c in best] == ["new", "old"]

    def test_a_user_label_is_flagged_not_hidden(self) -> None:
        assert replaces_user_label(row("old", 1_150_000, label=LabelSource.USER))
        assert not replaces_user_label(row("new", 1_235_000))


class TestEligibility:
    def test_an_amount_outside_the_tolerance_is_dropped(self) -> None:
        assert match([row("far", 1_320_001)], amount_minor=SPOKEN, now=NOW) == []

    def test_the_edge_of_the_tolerance_is_in(self) -> None:
        assert len(match([row("edge", 1_320_000)], amount_minor=SPOKEN, now=NOW)) == 1

    def test_money_coming_in_is_not_a_purchase(self) -> None:
        credit = row("in", 1_235_000, direction=Direction.CREDIT)

        assert match([credit], amount_minor=SPOKEN, now=NOW) == []

    def test_older_than_the_window_is_dropped(self) -> None:
        assert match([row("stale", 1_235_000, days_ago=120)], amount_minor=SPOKEN, now=NOW) == []

    def test_a_day_word_narrows_the_window(self) -> None:
        yesterday = row("y", 1_235_000, days_ago=1)
        last_month = row("m", 1_235_000, days_ago=30)

        found = match(
            [yesterday, last_month],
            amount_minor=SPOKEN,
            now=NOW,
            days_back_from=1,
            days_back_to=1,
        )

        assert [c.row_id for c in found] == ["y"]


class TestRanking:
    def test_closer_amount_wins_inside_one_label_state(self) -> None:
        found = rank([row("far", 1_300_000), row("near", 1_210_000)], SPOKEN)

        assert [c.row_id for c in found] == ["near", "far"]

    def test_the_more_recent_row_wins_at_the_same_distance(self) -> None:
        found = rank([row("old", 1_210_000, days_ago=9), row("new", 1_210_000, days_ago=1)], SPOKEN)

        assert [c.row_id for c in found] == ["new", "old"]

    def test_ranking_does_not_reorder_the_caller_list(self) -> None:
        rows = [row("a", 1_300_000), row("b", 1_210_000)]

        rank(rows, SPOKEN)

        assert [c.row_id for c in rows] == ["a", "b"]


class TestAmbiguity:
    def test_two_equally_close_rows_in_the_same_state_are_a_tie(self) -> None:
        found = match([row("a", 1_190_000), row("b", 1_210_000)], amount_minor=SPOKEN, now=NOW)

        assert is_ambiguous(found, SPOKEN)

    def test_a_clear_winner_is_not_a_tie(self) -> None:
        found = match([row("a", 1_200_000), row("b", 1_300_000)], amount_minor=SPOKEN, now=NOW)

        assert not is_ambiguous(found, SPOKEN)

    def test_rows_in_different_label_states_are_never_a_tie(self) -> None:
        found = match(
            [row("a", 1_200_000), row("b", 1_200_000, label=LabelSource.USER)],
            amount_minor=SPOKEN,
            now=NOW,
        )

        assert not is_ambiguous(found, SPOKEN)

    def test_one_candidate_is_never_a_tie(self) -> None:
        assert not is_ambiguous(match([row("a", 1_200_000)], amount_minor=SPOKEN, now=NOW), SPOKEN)

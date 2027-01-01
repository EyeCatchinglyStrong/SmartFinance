"""The helper that the linear-time tests rely on has to notice quadratic code."""

import re

from tests.timing import growth


def test_linear_work_grows_with_its_input() -> None:
    assert 2 < growth(lambda text: [ch.isdigit() for ch in text], "1", size=50_000) < 8


def test_quadratic_work_is_noticed() -> None:
    # For every start, the search runs to the end of the text before it gives up.
    assert growth(re.compile("a+b").search, "a", size=3_000) > 8

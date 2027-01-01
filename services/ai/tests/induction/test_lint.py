"""The pattern syntax that core's validator and the device's engine both accept (018 T020)."""

import re

import pytest
from hypothesis import given
from hypothesis import strategies as st

from smartfinance_ai.induction.lint import PatternRejectedError, lint_pattern


@pytest.mark.parametrize(
    "pattern",
    [
        r"(?P<dir>برداشت)\s+از\s+(?P<amount>[0-9,]+)\s*(?:ریال|ريال)",
        r"(?P<amount>[0-9,٬]+)(?:\s*(?:ریال|ريال)|)\s+مانده",
        r"\*+[0-9]*(?P<card_last>[0-9]{4})\s+(?P<merchant>[^\n]+?)\s*:\s*x",
        r"[\s*.\-\]]*[0-9]{1,64}",
        r"\(\?a\)\{2\}\[\]\.\+",
    ],
)
def test_what_both_engines_run(pattern: str) -> None:
    lint_pattern(pattern)


@pytest.mark.parametrize(
    "pattern",
    [
        # RE2 has none of these.
        r"(?P<x>a)\1",
        r"(?P<x>a)(?P=x)",
        r"a(?=b)",
        r"a(?!b)",
        r"(?<=a)b",
        r"(?>a+)b",
        r"a++b",
        r"(?P<x>a)?(?(x)b|c)",
        # Core's validator refuses these.
        r"(?<x>a)",
        r"(?i)a",
        r"(?m)^a$",
        r"\bکارت\b",
        r"a{2,}",
        r"a{65}",
        r"a{1,100}",
        r"(?:a+)+",
        # And the engine on the device these.
        r"(?:\s*ریال)?",
        r"(?:ab){3}",
        r"a\)+",
        r"(?P<Amount>a)",
        r"a{b",
        # Nothing here needs them, and the engines do not agree on all of them.
        r"a.b",
        r"^a",
        r"a$",
        r"\d+",
        r"\w",
        r"\-",
        # Not a pattern at all.
        r"(?:a",
        r"a)",
        r"[a",
        r"*a",
        "a\\",
        r"(?P<x>a)(?P<x>b)",
        "a" * 2001,
        "(?:" * 500 + "a" + ")" * 500,
    ],
)
def test_what_one_of_them_refuses(pattern: str) -> None:
    with pytest.raises(PatternRejectedError):
        lint_pattern(pattern)


def test_the_error_does_not_quote_the_pattern() -> None:
    with pytest.raises(PatternRejectedError) as caught:
        lint_pattern(r"کافه لمیز(?=x)")

    assert "لمیز" not in str(caught.value)


@given(st.text(alphabet=r"ab()*+?|{}[]\,1^$.:sP<>-n", max_size=30))
def test_whatever_passes_compiles(pattern: str) -> None:
    try:
        lint_pattern(pattern)
    except PatternRejectedError:
        return
    re.compile(pattern)

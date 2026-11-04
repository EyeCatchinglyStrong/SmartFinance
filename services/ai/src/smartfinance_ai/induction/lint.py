"""Restricts generated patterns to the subset that RE2 and Dart both run safely.

Templates execute on users' phones, and their patterns come from an LLM reading text
users received, so a pattern is untrusted input. ReDoS needs backtracking, and
backtracking needs constructs this lint rejects: backreferences, lookaround, and
variable quantifiers inside a repeating group (§8.3, §9.4). An optional group is not
a repeat: ``(?:foo\\s+)?`` runs at most once, so it stays allowed.

The check walks the parsed pattern rather than matching its text, so spelling a
construct differently does not get past it. Lint runs *before* the pattern is ever
executed here too; this process is exposed to the same pathological patterns.
"""

import re
import re._constants as sre_constants  # type: ignore[import-not-found]
import re._parser as sre_parser  # type: ignore[import-not-found]
from typing import Any

MAX_PATTERN_LENGTH = 2000

_REPEATS = {sre_constants.MAX_REPEAT, sre_constants.MIN_REPEAT}
_FORBIDDEN = {
    sre_constants.ASSERT: "lookaround",
    sre_constants.ASSERT_NOT: "lookaround",
    sre_constants.GROUPREF: "backreference",
    sre_constants.GROUPREF_EXISTS: "conditional group",
    sre_constants.ATOMIC_GROUP: "atomic group",
    sre_constants.POSSESSIVE_REPEAT: "possessive quantifier",
}


class PatternRejectedError(ValueError):
    """The pattern is unsafe or invalid. The message is safe to log."""


def lint_pattern(pattern: str) -> None:
    if len(pattern) > MAX_PATTERN_LENGTH:
        raise PatternRejectedError(f"pattern longer than {MAX_PATTERN_LENGTH} characters")
    try:
        parsed = sre_parser.parse(pattern)
    except re.error as exc:
        raise PatternRejectedError(f"does not compile: {exc.msg}") from exc
    _walk(parsed, inside_repeat=False)


def _walk(subpattern: Any, *, inside_repeat: bool) -> None:
    for op, value in subpattern:
        if op in _FORBIDDEN:
            raise PatternRejectedError(f"contains a {_FORBIDDEN[op]}")
        if op in _REPEATS:
            low, high, body = value
            if inside_repeat and high != low:
                raise PatternRejectedError("contains a nested quantifier")
            _walk(body, inside_repeat=inside_repeat or high > 1)
        elif op is sre_constants.SUBPATTERN:
            _walk(value[3], inside_repeat=inside_repeat)
        elif op is sre_constants.BRANCH:
            for branch in value[1]:
                _walk(branch, inside_repeat=inside_repeat)

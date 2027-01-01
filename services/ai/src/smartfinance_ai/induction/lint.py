"""The pattern syntax a template may use (research R2).

A template is matched on phones by a backtracking engine, and by RE2 in core before it is
published. This lists what both read the same way, and refuses everything else: literal text,
character classes, groups, alternatives, and quantifiers on a single character. The device
takes no quantifier on a group, and without one no quantifier can be nested in another, which
is what catastrophic backtracking is made of.
"""

import re

MAX_PATTERN_LENGTH = 2000
MAX_REPEAT = 64
_MAX_DEPTH = 3

_PIECE = re.compile(
    r"(?:\\[sn\\^$.|?*+(\[\]{}]"  # every escape but «\)», which the device wants alone
    r"|\[\^?(?:\\[sn\\\[\]^-]|[^\\\[\]])+\]"
    r"|[^\\^$.|?*+()\[\]{}])"
    r"(?:[*+?]\??|\{(?:\d+,)?(?P<most>\d+)\}\??)?"
    r"|(?P<open>\(\?(?:P<[a-z_][a-z0-9_]*>|:))"
    r"|(?P<close>\))"
    r"|\\\)|\|"
)


class PatternRejectedError(ValueError):
    """The pattern is unsafe or invalid. The message is safe to log."""


def lint_pattern(pattern: str) -> None:
    if len(pattern) > MAX_PATTERN_LENGTH:
        raise PatternRejectedError(f"longer than {MAX_PATTERN_LENGTH} characters")
    place = depth = 0
    while place < len(pattern):
        piece = _PIECE.match(pattern, place)
        if piece is None:
            raise PatternRejectedError(f"syntax not allowed at character {place + 1}")
        if piece["most"] and int(piece["most"]) > MAX_REPEAT:
            raise PatternRejectedError(f"a repetition of more than {MAX_REPEAT}")
        depth += bool(piece["open"]) - bool(piece["close"])
        if not 0 <= depth <= _MAX_DEPTH:
            raise PatternRejectedError(f"a group too many at character {place + 1}")
        place = piece.end()
    if depth:
        raise PatternRejectedError("a group is not closed")
    try:
        re.compile(pattern)
    except re.error as exc:
        raise PatternRejectedError(f"does not compile: {type(exc).__name__}") from None

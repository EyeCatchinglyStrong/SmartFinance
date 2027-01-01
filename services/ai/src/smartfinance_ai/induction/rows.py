"""The messages of one format side by side (018 T020, research R7).

All messages of a cluster have the same parts in the same order. That makes a table with a row
for each message and a column for each part, and a column shows what a pattern can say there.
"""

import re
from collections import defaultdict
from collections.abc import Iterable, Sequence
from itertools import pairwise
from typing import NamedTuple

from smartfinance_ai.induction.cluster import SIGN, Member, Part, parts, words
from smartfinance_ai.induction.placeholders import (
    ACCOUNT,
    AMOUNT,
    BALANCE,
    CARD,
    FEE,
    NUM,
    TIME,
)
from smartfinance_ai.normalization import normalize_text

MONEY = frozenset({AMOUNT, BALANCE, FEE})
RIAL = "ریال"
TOMAN = "تومان"

_COMMAS = frozenset(",٬،")
_MASKS = frozenset("*xX#•")
_PLACEHOLDER = re.compile(r"<[A-Z]+>")
_SPACES = re.compile(r"\s+")


class Cell(NamedTuple):
    """One part of one message."""

    key: str
    text: str
    written: str  # a number the way the message had it: «<NUM>,<NUM>»
    before: str  # what stands in front of it, with one space for any whitespace
    unit: str  # the unit behind a number, or behind the sign of one
    scale: int  # how many rials one of it is. 0 when no engine can read the number


class Row(NamedTuple):
    cells: tuple[Cell, ...]
    device: str

    @property
    def kind(self) -> tuple[tuple[str, int], ...]:
        """Rows of one kind can share a pattern."""
        return tuple((cell.key, cell.scale) for cell in self.cells)


def rows_of(members: Iterable[Member]) -> list[Row]:
    return [Row(_cells(member.text), member.contributor) for member in members]


def agreeing(rows: Iterable[Row]) -> list[Row]:
    """The rows of the kind that most devices sent, without the odd ones: at most one device
    in ten, for writing something the way hardly anybody else does."""
    kinds: defaultdict[tuple[tuple[str, int], ...], list[Row]] = defaultdict(list)
    for row in rows:
        kinds[row.kind].append(row)
    found = max(kinds.values(), key=lambda of_kind: len(devices(of_kind)), default=[])

    everyone = devices(found)
    odd: set[str] = set()
    for column in zip(*(row.cells for row in found), strict=True):
        senders: defaultdict[Cell, set[str]] = defaultdict(set)
        for cell, row in zip(column, found, strict=True):
            senders[cell].add(row.device)
        rare = {device for some in senders.values() if few(some, everyone) for device in some}
        if few(odd | rare, everyone):  # otherwise it is a merchant, or a word with many forms
            odd |= rare
    return [row for row in found if row.device not in odd]


def devices(rows: Iterable[Row]) -> set[str]:
    return {row.device for row in rows}


def few(some: set[str], of: set[str]) -> bool:
    return len(some) * 10 <= len(of)


def marks_in(written: str) -> set[str]:
    """What separates or hides the digits of a number."""
    return set(_PLACEHOLDER.sub("", written))


def placeholders_in(written: str) -> list[str]:
    return _PLACEHOLDER.findall(written)


def _cells(text: str) -> tuple[Cell, ...]:
    found = parts(text)
    gaps = [_SPACES.sub(" ", part.before) for part in found]
    units = [""] * len(found)
    for place, part in enumerate(found[:-1]):
        number = found[place - 1] if part.key == SIGN and place else part
        if number.key in MONEY:
            units[place], gaps[place + 1] = _split_unit(gaps[place + 1])
    in_toman = any(TOMAN in normalize_text(piece) for piece in (*gaps, *units))

    cells = []
    for place, part in enumerate(found[:-1]):
        unit = units[place] or (units[place + 1] if found[place + 1].key == SIGN else "")
        if part.key in MONEY and not unit and part.written.endswith(AMOUNT):
            # The device takes a unit away with the digits it touches. Should this guess be
            # wrong, the pattern matches nothing, and does not read ten times as much.
            unit = units[place] = TOMAN if in_toman else RIAL
        scale = _scale(part, unit, in_toman=in_toman)
        if part.key in MONEY and ("+" in gaps[place] + gaps[place + 1] or _goes_on(found, place)):
            scale = 0  # «+ 5,000»: a pattern that passes over the sign mixes up in and out
        cells.append(Cell(part.key, part.text, part.written, gaps[place], units[place], scale))
    return tuple(cells)


def _goes_on(found: Sequence[Part], place: int) -> bool:
    """Is this a piece of a longer number? One is «1 250 000»: nobody writes commas as well, and
    the device takes the unit for the end of a number. The other is «12:45,000», where it took
    the start for a time."""
    pieces = found[max(place - 1, 0) : place + 2]
    return any(
        (
            one.written == NUM
            and "*" not in one.before  # the last digits of a card
            and other.written in {NUM, AMOUNT}
            and not other.before.strip()
        )
        or (one.key == TIME and other.before in _COMMAS)
        for one, other in pairwise(pieces)
    )


def _scale(part: Part, unit: str, *, in_toman: bool) -> int:
    marks = marks_in(part.written)
    if part.key in MONEY:
        # A number without a unit, in a message that speaks of toman, can be either.
        if marks - _COMMAS or (in_toman and not unit):
            return 0
        return 10 if normalize_text(unit) == TOMAN else 1
    # «100-200-1234567-1»: nobody knows which digits of an account come last.
    return 0 if part.key in {CARD, ACCOUNT, NUM} and marks - _MASKS else 1


def _split_unit(gap: str) -> tuple[str, str]:
    """The unit with the space in front of it, and what follows. Empty if there is none."""
    first = next(words(gap), None)
    if first is None or first[0].strip():
        return "", gap
    before, word, _ = first
    while not normalize_text(word[-1]):  # an invisible mark at the end stays in the gap
        word = word[:-1]
    end = len(before) + len(word)
    return gap[:end], gap[end:]

"""Pieces of a pattern, each from what a column of messages has in one place.

Only syntax that ``lint`` allows. A group gets no quantifier, so «sometimes» is written as an
alternative with nothing in it.
"""

import re
from collections.abc import Iterable, Sequence

from smartfinance_ai.induction.placeholders import AMOUNT, DATE, TIME
from smartfinance_ai.induction.rows import (
    MONEY,
    RIAL,
    TOMAN,
    Cell,
    marks_in,
    placeholders_in,
)
from smartfinance_ai.normalization import normalize_text

ANY_SPACE, SPACE = r"\s*", r"\s+"

_SPELLINGS = {RIAL: {"ریال", "ريال"}, TOMAN: {TOMAN}}
_SPACES = re.compile(r"\s+")
_UNIT = re.compile(r"(ر[یي]ال|تومان|IRR)")


class MixedEvidenceError(ValueError):
    """The messages differ where no pattern can allow for it. Safe to log."""


def group(name: str, body: str) -> str:
    if name:
        return f"(?P<{name}>{body})"
    return f"(?:{body})" if "|" in body else body


def either(forms: Iterable[str]) -> str:
    return "|".join(sorted({re.sub(r"[\\^$.|?*+()\[\]{}]", r"\\\g<0>", form) for form in forms}))


def phrase(texts: Iterable[Sequence[tuple[str, str, str]]], name: str = "") -> list[str]:
    """The same words in every message, whatever stands between them."""
    tokens: list[str] = []
    for column in zip(*texts, strict=True):
        if tokens:
            tokens += gap(before for before, _, _ in column)
        tokens.append(group(name, either(word for _, word, _ in column)))
    return tokens


def gap(befores: Iterable[str]) -> list[str]:
    """What stands between two parts."""
    split = {tuple(_UNIT.split(_SPACES.sub(" ", before))) for before in befores}
    if len({len(pieces) for pieces in split}) > 1:
        raise MixedEvidenceError("a unit that is not always there")
    tokens: list[str] = []
    for place, forms in enumerate(zip(*split, strict=True)):
        tokens += [group("", either(forms))] if place % 2 else _marks(set(forms))
    return tokens


def _marks(forms: set[str]) -> list[str]:
    """Exactly what all messages have, or else any of it."""
    seen = {ch for form in forms for ch in form} - {" "}
    if not seen:
        return [ANY_SPACE if "" in forms else SPACE]
    if len(forms) == 1:
        runs = re.findall(r" |\*+|[^ *]", forms.pop())
        return [SPACE if run == " " else r"\*+" if run[0] == "*" else either([run]) for run in runs]
    listed = "".join(f"\\{ch}" if ch in "\\[]^-" else ch for ch in sorted(seen))
    return [rf"[\s{listed}]" + ("*" if "" in forms else "+")]


def digits(cells: Sequence[Cell], more: str = "") -> str:
    """The digits of a number and whatever separates them."""
    # The device writes one placeholder for some numbers and leaves the separators out.
    hidden = {AMOUNT: {","}, DATE: {"/"}, TIME: {":"}}
    found = [
        marks_in(cell.written).union(*(hidden.get(p, ()) for p in placeholders_in(cell.written)))
        for cell in cells
    ]
    marks = set(more).union(*found, {","} if cells[0].key in MONEY else ())
    listed = "".join(sorted(marks - {"-"})) + ("-" if "-" in marks else "")
    if cells[0].key not in MONEY and all(found):
        # A date has to look like one: «رستوران شماره 24 1405/09/16».
        return f"[0-9]+[{listed}][0-9{listed}]+"
    return f"[0-9{listed}]+"


def unit(cells: Iterable[Cell]) -> list[str]:
    written = {cell.unit.strip() for cell in cells}
    if written == {""}:
        return []
    spelled = {form for one in written for form in _SPELLINGS.get(normalize_text(one), {one})}
    body = group("", either(spelled - {""}))
    return [rf"(?:\s*{body}|)"] if "" in written else [ANY_SPACE, body]


def join(tokens: Iterable[str]) -> str:
    """One pattern, without two quantifiers that fight for the same whitespace."""
    joined: list[str] = []
    for token in tokens:
        if token in {ANY_SPACE, SPACE}:
            if not joined:
                continue
            if joined[-1] in {ANY_SPACE, SPACE}:
                joined[-1] = SPACE if SPACE in {token, joined[-1]} else ANY_SPACE
                continue
        joined.append(token)
    return "".join(joined)

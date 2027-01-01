"""A parser template, read off the messages of one format (018 T020, research R7).

The pattern is put together part by part: wording stays as it is, a number becomes the group it
stands for, and text that differs becomes free text. The LLM only says what no structure can
(``Reading``). One that had to write the regex misspelled Persian words it only had to copy.

Words that fewer than k devices sent get into no pattern and no example.
"""

import re
from collections.abc import Callable, Mapping, Sequence
from dataclasses import dataclass
from enum import StrEnum
from itertools import pairwise, takewhile
from typing import Any, NamedTuple

from smartfinance_ai.induction import tokens
from smartfinance_ai.induction.cluster import COLON, LINE, SIGN, words
from smartfinance_ai.induction.lint import lint_pattern
from smartfinance_ai.induction.placeholders import (
    ACCOUNT,
    AMOUNT,
    BALANCE,
    CARD,
    DATE,
    IBAN,
    NUM,
    PHONE,
    TEXT,
    TIME,
)
from smartfinance_ai.induction.rows import (
    MONEY,
    Cell,
    Row,
    agreeing,
    devices,
    few,
    marks_in,
)
from smartfinance_ai.induction.wording import (
    ACCOUNT_LABELS,
    CARD_LABELS,
    CONNECTORS,
    DIRECTIONS,
    MERCHANT_LABELS,
    MONEY_IN,
    MONEY_OUT,
    REFERENCE_LABELS,
    RETURNED,
    VALUE_LABELS,
    WORDING,
)

MAX_HELD_OUT = 20
MAX_FREE_TEXTS = 3  # each one multiplies what a phone does with a message that does not match

# What a message can be, and which way the money went then.
TYPES: Mapping[str, str] = {
    "purchase": "debit",
    "transfer_out": "debit",
    "transfer_in": "credit",
    "atm": "debit",
    "fee": "debit",
    "salary": "credit",
    "refund": "credit",
    "other": "",
}

_NUMBERS = MONEY | {CARD, ACCOUNT, IBAN, PHONE, DATE, TIME, NUM}
_LOOSE = _NUMBERS | {SIGN, COLON, LINE}  # nothing that a pattern could begin with
# In front of a name without being part of it: «فروشگاه بهار», «از طرف مریم».
_LEADS = CONNECTORS | MERCHANT_LABELS | {"فروشگاه", "طرف", "نام", "بنام"}
_FREE = r"[^\n]+?"

# Invented values for examples. All different, so that a group with the wrong one is noticed.
_AMOUNTS = ("1,250,000", "480,000", "36,700,000")
_BALANCES = ("18,400,000", "7,920,000", "152,600,000")
_LAST4 = ("1234", "5678", "9012")
_SIGNS = ("-", "+", "-")
_TEXTS = {
    "merchant": ("کافه نمونه", "سوپرمارکت نمونه", "داروخانه نمونه"),
    "counterparty": ("آرش رحیمی", "سارا محمدی", "امید"),
    "": ("متن نمونه", "شرح نمونه", "نمونه"),
}


class NoTemplateError(ValueError):
    """These messages give no template. The message says why and is safe to log."""


class Meaning(StrEnum):
    """What stands in a place that the structure does not explain."""

    WORDING = "wording"
    MERCHANT = "merchant"
    PERSON = "person"
    ACCOUNT = "account"
    OTHER = "other"


@dataclass(frozen=True, slots=True)
class Reading:
    """What the LLM has to say about a format."""

    type: str  # one of TYPES
    direction: str  # debit, credit, or anything else when the messages do not tell
    meanings: Mapping[int, Meaning]  # by place, see ``open_places``


class Example(NamedTuple):
    message: str
    values: Mapping[str, int | str]  # by field


class _Piece(NamedTuple):
    """One place of the pattern, and what an invented message has there."""

    tokens: Sequence[str]
    example: Callable[[Cell, int], tuple[str, str]]  # the text, and what a group gets of it


def open_places(rows: Sequence[Row]) -> list[int]:
    """Where only the LLM can say what stands there: texts, and numbers without a label."""
    found = agreeing(rows)
    if not found or _first(AMOUNT, found[0]) is None:
        raise NoTemplateError("no amount that an engine can read")
    keys = [cell.key for cell in found[0].cells]
    return [
        place
        for place, key in enumerate(keys)
        if key == TEXT or (key == NUM and _label(keys, place) not in VALUE_LABELS)
    ]


def build(rows: Sequence[Row], reading: Reading, k: int) -> "Template":
    found = agreeing(rows)
    if not found or len(devices(found)) < k:
        raise NoTemplateError("too few devices")
    messages = {row.cells: row for row in found}  # many devices get the same ones
    try:
        template = Template(list(messages.values()), reading)
    except tokens.MixedEvidenceError as exc:
        raise NoTemplateError(str(exc)) from None
    lint_pattern(template.pattern)
    unread = {cells for cells, row in messages.items() if not template.reads(row)}
    if not few(devices(row for row in found if row.cells in unread), devices(found)):
        raise NoTemplateError("it does not read its own messages")
    return template


def confidence(rows: Sequence[Row], reading: Reading, k: int) -> float:
    """How likely the template reads what the next device sends.

    Measured instead of asked for: each device is left out once and has to be read by what the
    others give. With few devices this stays careful (rule of succession): 4/5 for all of 3.
    """
    found = agreeing(rows)
    held_out = sorted(devices(rows))[:MAX_HELD_OUT]
    read = 0
    for device in held_out:
        try:
            template = build([row for row in found if row.device != device], reading, k - 1)
        except NoTemplateError:
            continue
        read += all(template.reads(row) for row in rows if row.device == device)
    return (read + 1) / (len(held_out) + 2)


class Template:
    """Made by ``build``, from rows that agree."""

    def __init__(self, rows: Sequence[Row], reading: Reading) -> None:
        self._reading = reading
        self._keys = [cell.key for cell in rows[0].cells]
        self._columns = list(zip(*(row.cells for row in rows), strict=True))
        self._place = self._assign(rows[0])
        self._field = {place: field for field, place in self._place.items()}
        self._free = [
            place
            for place, key in enumerate(self._keys)
            if key == TEXT and (place in self._field or not self._is_wording(place))
        ]
        # Marks that only some messages have around a name belong to it: «شهر کتاب (ونک)».
        self._around = {
            place: (_common_start(self._befores(place)), _common_end(self._befores(place + 1)))
            for place in self._free
        }
        self._rows = [self._trimmed(row) for row in rows]
        self._columns = list(zip(*(row.cells for row in self._rows), strict=True))
        self._span = self._cut()
        self._pieces = [self._piece(place) for place in range(len(self._keys))]
        self.pattern = self._join()
        self._compiled = re.compile(self.pattern, re.ASCII)  # RE2 knows only ASCII spaces

    def read(self, message: str) -> dict[str, int | str] | None:
        """What the engines get out of a message, or nothing if the pattern does not match.
        They turn every digit into ASCII first."""
        match = self._compiled.search(message)
        if match is None:
            return None
        values: dict[str, int | str] = {}
        for name, field in self.fields.items():
            value = match[field["group"]]
            for step in field.get("normalize", ()):
                value = _NORMALIZERS[step](value)
            if "map" in field:
                value = field["map"][value]
            if name not in {"amount", "balance"}:
                values[name] = value
            elif value.isdecimal():
                values[name] = int(value)
            else:
                return None
        return values

    def reads(self, row: Row) -> bool:
        """Does the pattern get the right values out of such a message?"""
        if [cell.key for cell in row.cells] != self._keys:
            return False
        example = self._example(self._trimmed(row), 0)
        return self.read(example.message) == example.values

    def examples(self, count: int, *, whole: bool = True) -> list[Example]:
        """Messages with invented values, written in as many ways as the real ones. Without
        ``whole`` they end where the pattern ends."""
        ways: dict[str, Row] = {}
        for row in self._rows:
            if self.reads(row):
                ways.setdefault(self._example(row, 0, whole=whole).message, row)
        shown = list(ways.values())[:count]
        return [self._example(shown[n % len(shown)], n, whole=whole) for n in range(count)]

    @property
    def type(self) -> str:
        direction = self._spoken_direction()
        if self._keys[self._place["direction"]] == SIGN and not direction:
            return "from_direction"
        expected = TYPES.get(self._reading.type, "")
        fits = expected == (direction or self._reading.direction)
        return self._reading.type if fits else "other"

    @property
    def fields(self) -> dict[str, dict[str, Any]]:
        described: dict[str, dict[str, Any]] = {}
        for field, place in self._place.items():
            described[field] = {"group": _group_name(field)}
            match field:
                case "amount" | "balance":
                    toman = self._columns[place][0].scale == 10
                    steps = ["strip_separators", *(["toman_to_rial"] if toman else [])]
                    described[field]["normalize"] = steps
                case "direction":
                    described[field]["map"] = self._directions(place)
                case "merchant" | "counterparty":
                    described[field]["normalize"] = ["trim"]
        return described

    # ------------------------------------------------------------------ places

    def _assign(self, row: Row) -> dict[str, int]:
        """Which place each field is read from."""
        cards = [_first(CARD, row), _first(ACCOUNT, row), *self._meant(NUM, Meaning.ACCOUNT)]
        found: dict[str, Sequence[int | None]] = {
            "amount": [_first(AMOUNT, row)],
            "direction": [self._direction_place()],
            "last4": [place for place in cards if place is not None],
            "merchant": self._meant(TEXT, Meaning.MERCHANT),
            "counterparty": self._meant(TEXT, Meaning.PERSON),
            "balance": [_first(BALANCE, row)],
            "reference": [
                place
                for place, key in enumerate(self._keys)
                if key == NUM and _label(self._keys, place) in REFERENCE_LABELS
            ],
        }
        return {
            field: places[0] for field, places in found.items() if places and places[0] is not None
        }

    def _meant(self, key: str, meaning: Meaning) -> list[int]:
        """Places the LLM gave this meaning. Of two names, the one that never changes comes
        last: «ویپاد خرید … در اسنپ فود» begins with the name of the bank."""
        meant = [
            place
            for place, found in enumerate(self._keys)
            if found == key
            and self._reading.meanings.get(place) == meaning
            and self._columns[place][0].scale
            and (key != TEXT or not self._is_wording(place) or self._is_introduced(place))
        ]
        return sorted(meant, key=self._is_wording)

    def _is_wording(self, place: int) -> bool:
        """Did every message have the same words there, and none of them masked?"""
        said = {tuple(plain for _, _, plain in words(cell.text)) for cell in self._columns[place]}
        return len(said) == 1 and all(said.pop())

    def _is_introduced(self, place: int) -> bool:
        """Does something say that a name comes here: «خرید از …»? The call centre of a bank
        under each of its messages is no merchant, whatever the LLM takes it for."""
        first = next(words(self._columns[place][0].text))[2]
        return first in _LEADS or _label(self._keys, place) in _LEADS | DIRECTIONS

    def _direction_place(self) -> int:
        amount = self._keys.index(AMOUNT)
        # The sign of a number touches it.
        if amount and self._keys[amount - 1] == SIGN and not any(self._befores(amount)):
            return amount - 1
        if SIGN in self._keys[amount + 1 : amount + 2] and not any(self._befores(amount + 1)):
            return amount + 1
        # Money booked the wrong way is worse than no template, so nothing may contradict.
        spoken, told = self._spoken_direction(), self._reading.direction
        meant = "" if spoken else TYPES.get(self._reading.type, "")
        if told not in {"debit", "credit"}:
            told = meant = ""
        if len({spoken, told, meant} - {""}) != 1:
            raise NoTemplateError("no clear direction")
        for vocabulary in (MONEY_OUT | MONEY_IN, DIRECTIONS, WORDING):
            for place, key in enumerate(self._keys):
                if key in vocabulary:
                    return place
        raise NoTemplateError("no wording to read a direction from")

    def _spoken_direction(self) -> str:
        """What the wording says, if all of it says the same."""
        said = {
            {"از": "debit", "به": "credit"}[key]
            for place, key in enumerate(self._keys)
            if key in {"از", "به"} and self._is_users_own(place + 1)
        }
        if RETURNED not in self._keys:
            said |= {"debit" for key in self._keys if key in MONEY_OUT}
            said |= {"credit" for key in self._keys if key in MONEY_IN}
        return said.pop() if len(said) == 1 else ""

    def _is_users_own(self, place: int) -> bool:
        """«حساب شما», «کارت ****1234 شما»"""
        keys = [*self._keys, "", ""]
        owner = place + 1 + (keys[place + 1] in {CARD, ACCOUNT, NUM})
        return (
            keys[place] in CARD_LABELS | ACCOUNT_LABELS
            and keys[owner] == TEXT
            and {next(words(cell.text))[2] for cell in self._columns[owner]} == {"شما"}
        )

    def _directions(self, place: int) -> dict[str, str]:
        forms = sorted({cell.text for cell in self._columns[place]})
        if self._keys[place] == SIGN:
            signs = dict.fromkeys(["+", "-", *forms])
            return {sign: "credit" if sign == "+" else "debit" for sign in signs}
        return dict.fromkeys(forms, self._spoken_direction() or self._reading.direction)

    # ------------------------------------------------------------------ pattern

    def _befores(self, place: int) -> list[str]:
        return [cell.before for cell in self._columns[place]] if place < len(self._keys) else [""]

    def _trimmed(self, row: Row) -> Row:
        """The row with nothing around its free texts but what all messages have there."""
        cells = list(row.cells)
        for place, (start, end) in self._around.items():
            if cells[place].before.startswith(start):
                cells[place] = cells[place]._replace(before=start)
            if place + 1 < len(cells) and cells[place + 1].before.endswith(end):
                cells[place + 1] = cells[place + 1]._replace(before=end)
        return Row(tuple(cells), row.device)

    def _cut(self) -> range:
        """From the first place that says something to the last one that is read."""
        wording = (
            p for p, key in enumerate(self._keys) if key not in _LOOSE and p not in self._free
        )
        first = min(*self._field, *wording)
        last = max(self._field)
        # Free text runs to the end of its line, unless something in the pattern stops it.
        if first in self._free and first and self._keys[first - 1] != LINE:
            first -= 1
        if last in self._free and last + 1 < len(self._keys) and self._keys[last + 1] != LINE:
            last += 1
        if sum(first <= place <= last for place in self._free) > MAX_FREE_TEXTS:
            raise NoTemplateError("too much free text")
        return range(first, last + 1)

    def _join(self) -> str:
        found: list[str] = []
        for place in self._span:
            if place > self._span.start:
                gap = tokens.gap(self._befores(place))
                # Around a colon and a line break, space means nothing.
                if {COLON, LINE} & set(self._keys[place - 1 : place + 1]) and gap == [tokens.SPACE]:
                    gap = [tokens.ANY_SPACE]
                found += gap
            found += self._pieces[place].tokens
        if found[-1].endswith(f"{_FREE})"):  # nothing behind it: the rest of the line
            found[-1] = found[-1].replace(_FREE, _FREE.removesuffix("?"))
        return tokens.join(found)

    def _piece(self, place: int) -> _Piece:
        key, column = self._keys[place], self._columns[place]
        name = _group_name(self._field.get(place, ""))
        if key == LINE:
            return _Piece([tokens.SPACE], _as_written)
        if key == COLON:
            return _Piece([tokens.ANY_SPACE, ":", tokens.ANY_SPACE], _as_written)
        if key == SIGN:
            signs = "+−-" if any(cell.text == "−" for cell in column) else "+-"
            # «برداشت: 5,000-» is never an example with a plus.
            example = _as_written if self._spoken_direction() or not name else _sign_example
            return _Piece([tokens.group(name, f"[{signs}]"), *tokens.unit(column)], example)
        if place in self._free:
            return _free_text(column, self._field.get(place, ""))
        if key in MONEY:
            # At the start nothing holds it: «1.250.000» must not be read from the last zeros.
            digits = tokens.digits(column, "./" if place == self._span.start else "")
            return _Piece([tokens.group(name, digits), *tokens.unit(column)], _money_example)
        if name == "card_last":
            hidden = "[0-9" + "".join(sorted(set().union(*(marks_in(c.written) for c in column))))
            return _Piece([f"{hidden}]*", tokens.group(name, "[0-9]{4}")], _last4_example)
        if key in _NUMBERS:
            digits = ("IR" if key == IBAN else "") + tokens.digits(column)
            return _Piece([tokens.group(name, digits)], _number_example)
        return _Piece(tokens.phrase([[*words(cell.text)] for cell in column], name), _as_written)

    # ------------------------------------------------------------------ examples

    def _example(self, row: Row, n: int, *, whole: bool = True) -> Example:
        message = ""
        values: dict[str, int | str] = {}
        for place, cell in enumerate(row.cells):
            if not whole and place not in self._span:
                continue
            text, caught = self._pieces[place].example(cell, n)
            message += (cell.before if message else "") + text + cell.unit
            field = self._field.get(place)
            if field == "direction":
                values[field] = self._directions(place).get(caught, "")
            elif field in {"amount", "balance"}:
                values[field] = int("".join(filter(str.isdigit, caught))) * cell.scale
            elif field:
                values[field] = caught
        # RE2 takes only the ASCII spaces for spaces. The banks write others, too.
        return Example(re.sub(r"[^\S\n]+", " ", message), values)


_NORMALIZERS: Mapping[str, Callable[[str], str]] = {
    "strip_separators": lambda value: re.sub(r"[,٬،\s]", "", value),
    "toman_to_rial": lambda value: f"{value}0" if value else value,
    "trim": str.strip,
}


def _group_name(field: str) -> str:
    return {"direction": "dir", "last4": "card_last"}.get(field, field)  # as in the catalog


def _first(key: str, row: Row) -> int | None:
    """The first number of a kind. Never a later one: when that one can be read and the first
    cannot, it is something else."""
    places = (place for place, cell in enumerate(row.cells) if cell.key == key)
    first = next(places, None)
    return first if first is not None and row.cells[first].scale else None


def _label(keys: Sequence[str], place: int) -> str:
    """The word in front of a place, and of the colon that may be there."""
    before = [key for key in keys[max(place - 2, 0) : place] if key != COLON]
    return before[-1] if before else ""


def _common_start(texts: Sequence[str]) -> str:
    same = takewhile(lambda column: len(set(column)) == 1, zip(*texts, strict=False))
    return "".join(column[0] for column in same)


def _common_end(texts: Sequence[str]) -> str:
    return _common_start([text[::-1] for text in texts])[::-1]


def _free_text(column: Sequence[Cell], field: str) -> _Piece:
    """Text that differs, between words of the bank: «از طرف … انجام شد»."""
    said = [list(words(cell.text)) for cell in column]
    lead, trail = _frame(said)
    start = _common_start([text[lead][0] for text in said])
    end = _common_end([text[-trail][0] for text in said])
    found = [tokens.group(_group_name(field), _FREE)]
    if lead:
        found = [*tokens.phrase(text[:lead] for text in said), *tokens.gap([start]), *found]
    if trail:
        found += [*tokens.gap([end]), *tokens.phrase(text[-trail:] for text in said)]

    def example(cell: Cell, n: int) -> tuple[str, str]:
        own = list(words(cell.text))
        if len(own) <= lead + trail:
            return cell.text, ""
        message = invented = _TEXTS[field][n]
        if lead:
            message = "".join(before + word for before, word, _ in own[:lead]) + start + invented
        if trail:
            first, *others = own[-trail:]
            message += end + first[1] + "".join(before + word for before, word, _ in others)
        return message, invented

    return _Piece(found, example)


def _frame(said: Sequence[Sequence[tuple[str, str, str]]]) -> tuple[int, int]:
    """How many words at the start and at the end of a free text are the bank's own. One word
    is always left for the name."""
    # Each word with what stands between it and the name.
    front = [[(after[0], one[2]) for one, after in pairwise(text)] for text in said]
    if len({tuple(plain for _, _, plain in text) for text in said}) == 1:
        # Nothing differs, so nothing but a label tells the name from the rest.
        return len(list(takewhile(lambda word: word[1] in _LEADS, front[0]))), 0
    back = [[(one[0], one[2]) for one in text[:0:-1]] for text in said]
    lead = _shared_words(front, _LEADS)
    return lead, min(_shared_words(back, WORDING), min(map(len, said)) - lead - 1)


def _shared_words(edges: Sequence[Sequence[tuple[str, str]]], labels: frozenset[str]) -> int:
    """Up to the last label, or the last mark like the dash in «همراه بانک - کافه لمیز». Names
    may begin alike, too: «کافه لمیز», «کافه نادری». But hardly with two words."""
    shared = marked = 0
    for column in zip(*edges, strict=False):  # as far as the shortest goes
        plain = {plain for _, plain in column}
        if len(plain) > 1 or plain == {""}:
            break
        shared += 1
        if plain <= labels or all(" " in gap and gap.strip() for gap, _ in column):
            marked = shared
    return shared if shared - marked > 1 else marked


# ---------------------------------------------------------------------- invented values


def _as_written(cell: Cell, _: int) -> tuple[str, str]:
    return cell.text, cell.text


def _sign_example(_: Cell, n: int) -> tuple[str, str]:
    return _SIGNS[n], _SIGNS[n]


def _money_example(cell: Cell, n: int) -> tuple[str, str]:
    commas = marks_in(cell.written) or ({","} if cell.written == AMOUNT else {""})
    amounts = _BALANCES if cell.key == BALANCE else _AMOUNTS
    amount = amounts[n].replace(",", min(commas))
    return amount, amount


def _last4_example(cell: Cell, n: int) -> tuple[str, str]:
    number, _ = _number_example(cell, n)
    return number, number[-4:]


def _number_example(cell: Cell, n: int) -> tuple[str, str]:
    """Digits in the form the message had. Accounts get a different length each time, since the
    device does not tell how long they are."""
    known = {
        CARD: "0" * 12 + _LAST4[n],
        IBAN: "IR" + "0" * 20 + _LAST4[n],
        PHONE: "0" * 11,
        DATE: "1405/10/11",
        TIME: "10:15",
    }
    left = cell.written.count(NUM)

    def invented(placeholder: re.Match[str]) -> str:
        nonlocal left
        if placeholder.group() in known:
            return known[placeholder.group()]
        left -= 1
        if cell.key in {DATE, TIME}:
            return "10"
        return "100" if left else "0" * (5 * n) + _LAST4[n]

    number = re.sub(r"<[A-Z]+>", invented, cell.written)
    return number, number

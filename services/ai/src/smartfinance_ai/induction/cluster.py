"""Which skeletons are one message format (018 T019, research R7).

Two messages of one format differ in the merchant, in how many digits the amount has, in which
account it was, and in whether the device could tell a date from a number. ``shape_key`` is what
is left without all that: the bank's wording, the meaning of each value, and the line breaks.

What the key leaves out can still be private, because the gate knows common names and not all
of them. ``representative`` shows a word only when k devices sent it in the same place.
"""

import hashlib
import re
from collections import defaultdict
from collections.abc import Iterable, Iterator, Mapping, Sequence
from dataclasses import dataclass, replace
from itertools import groupby, pairwise
from operator import itemgetter
from typing import NamedTuple

from smartfinance_ai.induction.placeholders import (
    ACCOUNT,
    AMOUNT,
    BALANCE,
    CARD,
    DATE,
    FEE,
    MERCHANT,
    NAME,
    NUM,
    TEXT,
    TIME,
)
from smartfinance_ai.induction.wording import (
    ACCOUNT_LABELS,
    AMOUNT_LABELS,
    BALANCE_LABELS,
    CARD_LABELS,
    CONNECTORS,
    DIRECTIONS,
    FEE_LABELS,
    MERCHANT_LABELS,
    NEVER_IN_A_NAME,
    UNITS,
    VALUE_LABELS,
    WORDING,
)
from smartfinance_ai.normalization import normalize_text

SIGN = "<SIGN>"
LINE = "|"
COLON = ":"
END = ""  # carries what follows the last part, and is in no key

# Numbers in groups, until the label in front of them says what they are.
_DOTTED = "<DOTTED>"  # three groups with dots: a date, or an account
_GROUPED = "<GROUPED>"

# The device masks every run of digits by itself, so a formatted number arrives in pieces.
_UNIT = r"(?:ر[یي]ال|تومان|IRR)"
_NUMBER = re.compile(
    rf"(?P<amount>(?:<NUM>[.,٬،/']){{0,5}}(?:<AMOUNT>|<NUM>(?=\s*{_UNIT}))"
    r"|(?:<NUM>[,٬،])+<NUM>)"
    r"|(?P<date><NUM>(?:/<NUM>){1,2}|<NUM>(?=-(?:<TIME>|<NUM>:<NUM>)))"  # also «0915-10:27»
    # Not «****1234:9,000», where a colon stands between an account and its balance.
    rf"|(?P<time>(?<!\*)<NUM>(?::<NUM>){{1,2}}(?![,٬،]<|\s*{_UNIT}))"
    r"|(?P<card><NUM>[*xX#•]{2,}<NUM>)"
    r"|(?P<dotted><NUM>\.<NUM>\.<NUM>(?![.-]<NUM>(?!:)))"
    r"|(?P<grouped><NUM>(?:[.-]<NUM>(?!:))+)"
    r"|<[A-Z]+>"
)
_NUMBERS = {
    "amount": AMOUNT,
    "date": DATE,
    "time": TIME,
    "card": CARD,
    "dotted": _DOTTED,
    "grouped": _GROUPED,
}

# The phone looks for times without minding what touches them: in «1234:56,000» it finds «34:56».
_TORN = re.compile(r"<NUM><TIME>(?:<NUM>|(<AMOUNT>))?|<TIME>(?:<NUM>|(<AMOUNT>))")

# Marks and invisible characters stay with the letter they follow.
_MARKS = (
    r"\u0610-\u061a\u0640\u064b-\u065f\u0670\u06d6-\u06ed"
    r"\u00ad\u200b\u200d-\u200f\u202a-\u202e\u2060-\u2069\ufeff"
)
_TOKEN = re.compile(
    rf"(?P<value><[A-Z]+>)"
    rf"|(?P<word>[^\W_][^\W_{_MARKS}]*+(?:[{_MARKS}]++[^\W_{_MARKS}]*+)*+)"
    rf"|(?P<space>\s++)"
    rf"|(?P<colon>:)"
    # A sign touches the number on one side and nothing on the other.
    rf"|(?P<sign>(?<![^\s:])[+\-−](?=<(?:AMOUNT|NUM|BALANCE)>)"
    rf"|(?:(?<=<AMOUNT>)|(?<=<NUM>)|(?<=<BALANCE>))[+\-−](?={_UNIT}|[^<\w]|\Z))"
    rf"|(?P<other>.)",
    re.DOTALL,
)
_SEPARATOR = re.compile(r"[،,؛;|]|\s[-–—]\s")
_LINE_BREAK = re.compile(r"[\r\n\v\f\x85\u2028\u2029]")
_SPACES = re.compile(r"\s+")
_BRACKETS = {"(": ")", "[": "]", "{": "}", "«": "»", "<": ">"}


@dataclass(frozen=True, slots=True)
class Part:
    """One piece of a message. ``before`` is what the key ignores: spaces, commas, the unit.
    ``written`` is a value the way it came: «<NUM>/<NUM>» where ``text`` says <DATE>."""

    key: str
    text: str
    before: str = ""
    written: str = ""


class Member(NamedTuple):
    """One skeleton of a cluster. ``text`` has passed the gate."""

    text: str
    contributor: str


class Sample(NamedTuple):
    text: str
    device_count: int


def shape_key(text: str) -> str:
    """Equal for two messages of one format."""
    return " ".join(part.key for part in parts(text) if part.key)


def cluster_id(bank_id: str, key: str) -> str:
    return hashlib.sha256(f"{bank_id}\n{key}".encode()).hexdigest()[:32]


def parts(text: str) -> list[Part]:
    """The message in pieces. Joined again, ``before`` and ``text`` give the message back."""
    found = _tokens(text)
    labels = _labels(found)
    is_text = _is_text(found, labels)
    for place, label in labels.items():
        if not is_text[place]:
            meaning = _meaning(found[place].key, label, signed=_signed(found, place))
            found[place] = replace(found[place], key=meaning, text=meaning)
    return _join_text(found, is_text)


def representative(
    members: Iterable[Member], k: int, limit: int, *, names: Mapping[int, str] | None = None
) -> list[Sample]:
    """The cluster as it may be shown: most common first, other people's words hidden. A place
    in ``names`` is shown as «[name: what is there]»."""
    layouts = [(parts(member.text), member.contributor) for member in members]
    senders: defaultdict[tuple[int, str], set[str]] = defaultdict(set)
    for layout, contributor in layouts:
        for place, part in enumerate(layout):
            if part.key == TEXT:
                for _, _, plain in words(part.text):
                    if plain:
                        senders[place, plain].add(contributor)
    common = {seen for seen, contributors in senders.items() if len(contributors) >= k}

    devices: defaultdict[str, set[str]] = defaultdict(set)
    for layout, contributor in layouts:
        shown = closing = ""
        for place, part in enumerate(layout):
            text = _hide(part.text, place, common) if part.key == TEXT else part.text
            named = f"[{names[place]}: {text}]" if names and place in names else text
            shown += _SPACES.sub(" ", part.before).removeprefix(closing) + named
            closing = _left_open(part.text) if text.endswith(TEXT) else ""
        devices[shown.strip()].add(contributor)
    samples = [Sample(shown, len(contributors)) for shown, contributors in devices.items()]
    return sorted(samples, key=lambda s: (-s.device_count, s.text))[:limit]


def _tokens(text: str) -> list[Part]:
    """Values, words, colons, signs, and line breaks. The key of a word is its plain form."""
    numbers: list[str] = []

    def fold(number: re.Match[str]) -> str:
        numbers.append(number.group())
        return _NUMBERS[number.lastgroup] if number.lastgroup else number.group()

    text = _TORN.sub(lambda torn: f"<NUM>:{torn[1] or torn[2] or NUM}", text.strip())
    text = _NUMBER.sub(fold, text)
    values = iter(numbers)
    found: list[Part] = []
    before = ""
    for token in _TOKEN.finditer(text):
        written = token.group()
        key = value = ""
        match token.lastgroup:
            case "value":
                key, value = written, next(values)
            case "word":
                key = normalize_text(written)
            case "colon":
                key = COLON
            case "sign":
                key = SIGN
            case "space" if _LINE_BREAK.search(written) and (not found or found[-1].key != LINE):
                key, written = LINE, "\n"
        if not key or key in UNITS:
            before += written
        else:
            found.append(Part(key, written, before, value))
            before = ""
    found.append(Part(END, "", before))
    return found


def _labels(found: Sequence[Part]) -> dict[int, list[str]]:
    """For each number, the wording in front of it: on its line, and after the last value."""
    labels: dict[int, list[str]] = {}
    label: list[str] = []
    for place, part in enumerate(found):
        if part.key in {AMOUNT, NUM, _GROUPED, _DOTTED}:
            labels[place] = label
            label = []
        elif part.key in WORDING:
            label.append(part.key)
        elif (part.key.startswith("<") and part.key != SIGN) or _starts_over(found, place):
            label = []

    _share(labels, found)
    return labels


def _share(labels: dict[int, list[str]], found: Sequence[Part]) -> None:
    """«مانده حساب 1234567: 9,000 ریال» is one label for two numbers. Taken for the balance, the
    number of the account would be a fortune."""
    for place, following in pairwise([*labels, len(found) - 1]):
        label = [word for word in labels[place] if word not in CONNECTORS]
        account = [word for word in label[-1:] if word in CARD_LABELS | ACCOUNT_LABELS]
        is_masked = "*" in found[place].before
        if found[place].key == AMOUNT:
            continue
        if is_masked:
            labels[place] = account
        if BALANCE_LABELS.isdisjoint(label):
            continue

        goes_on = {*labels.get(following, [END])} <= AMOUNT_LABELS | CONNECTORS and not any(
            _starts_over(found, between) or _SEPARATOR.search(found[between].before)
            for between in range(place + 1, following + 1)
        )
        is_account = is_masked or bool(account)
        if goes_on and (
            found[following - 1].key == COLON or (is_account and found[following].key == AMOUNT)
        ):
            labels[place], labels[following] = account, label
        elif goes_on and account and not is_masked:
            labels[place] = []  # the account or the balance, nobody knows


def _starts_over(found: Sequence[Part], place: int) -> bool:
    """A new line, unless it is the one between a label and its value."""
    return found[place].key == LINE and place > 0 and found[place - 1].key != COLON


def _signed(found: Sequence[Part], place: int) -> bool:
    """Has this number a sign? The one in «رستوران 24 -5,000» is not its own."""
    part, after = found[place], found[place + 1]
    in_front = place > 0 and found[place - 1].key == SIGN and not part.before
    return in_front or (after.key == SIGN and not after.before)


def _meaning(value: str, label: Sequence[str], *, signed: bool) -> str:
    if not BALANCE_LABELS.isdisjoint(label):
        return BALANCE
    if not FEE_LABELS.isdisjoint(label):
        return FEE
    if value == AMOUNT:
        return AMOUNT
    for word in reversed(label):
        if word in CARD_LABELS:
            return CARD
        if word in ACCOUNT_LABELS:
            return ACCOUNT
        if word in AMOUNT_LABELS or (word in DIRECTIONS and value == NUM):
            return AMOUNT
    if value == _DOTTED:
        return DATE
    return AMOUNT if signed and value == NUM else NUM


def _is_text(found: Sequence[Part], labels: Mapping[int, Sequence[str]]) -> list[bool]:
    """Which parts somebody may have written: a name, a merchant, a note."""
    text = [_is_word(part) and part.key not in WORDING for part in found]

    # Behind «پذیرنده» comes a name, whatever words it is made of: «مرکز خرید …».
    naming = False
    for place, part in enumerate(found):
        if part.key == COLON:
            naming = place > 0 and found[place - 1].key in MERCHANT_LABELS
        elif part.key in VALUE_LABELS or not (_is_word(part) or part.key == NUM):
            naming = False
        elif naming and _is_word(part):
            naming = text[place] = not _states(part, found[place + 1])
        elif part.key in MERCHANT_LABELS:
            naming = True

    for place in range(len(found) - 2, -1, -1):
        if found[place].key in CONNECTORS and text[place + 1]:
            text[place] = True
    # «رستوران شماره 24», but not the number in «حساب کوتاه مدت 24».
    unlabelled = {
        place
        for place, label in labels.items()
        if found[place].key == NUM and VALUE_LABELS.isdisjoint(label) and not _signed(found, place)
    }
    for place in range(1, len(found)):
        leads_to_one = found[place].key in CONNECTORS and place + 1 in unlabelled
        if text[place - 1] and (place in unlabelled or leads_to_one):
            text[place] = True
    return text


def _states(part: Part, following: Part) -> bool:
    """Does a new statement begin here: «پذیرنده: دیجی کالا برداشت مبلغ …»?"""
    return part.key in DIRECTIONS and bool(
        part.key in NEVER_IN_A_NAME
        or following.key in {AMOUNT} | AMOUNT_LABELS
        or _SEPARATOR.search(part.before)
    )


def _is_word(part: Part) -> bool:
    return part.key in {NAME, MERCHANT, TEXT} or part.key[:1].isalnum()


def _join_text(found: Sequence[Part], text: Sequence[bool]) -> list[Part]:
    joined: list[Part] = []
    for is_text, run in groupby(zip(found, text, strict=True), key=itemgetter(1)):
        pieces = [part for part, _ in run]
        if is_text:
            first, *others = pieces
            whole = first.text + "".join(part.before + part.text for part in others)
            pieces = [Part(TEXT, whole, first.before)]
        joined += pieces
    return joined


def words(text: str) -> Iterator[tuple[str, str, str]]:
    """What stands before each word of a text, the word, and its plain form, which is empty
    for a placeholder."""
    end = 0
    for token in _TOKEN.finditer(text):
        if token.lastgroup in {"word", "value"}:
            plain = normalize_text(token.group()) if token.lastgroup == "word" else ""
            yield text[end : token.start()], token.group(), plain
            end = token.end()


def _left_open(text: str) -> str:
    """What closes the brackets that a text opens: «)» for «شهر کتاب (ونک»."""
    closing = ""
    for mark in text:
        closing = _BRACKETS[mark] + closing if mark in _BRACKETS else closing.removeprefix(mark)
    return closing


def _hide(text: str, place: int, common: set[tuple[int, str]]) -> str:
    """``text`` with one placeholder for each run of words that few devices sent."""
    shown = ""
    hidden = False
    for before, word, plain in words(text):
        gap = _SPACES.sub(" ", before)
        if (place, plain) in common:
            # A bracket that closes here was opened by what is hidden.
            shown += (" " if hidden and " " in gap else gap) + word
            hidden = False
        elif not hidden:
            shown += gap + TEXT
            hidden = True
    return shown

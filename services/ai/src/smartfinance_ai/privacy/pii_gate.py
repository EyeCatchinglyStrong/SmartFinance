"""The second PII gate: a text that still holds personal data goes no further (INV-2).

The device scrubs before it sends, and core-api scrubs again. A hit here means both missed
something, so the gate repairs nothing (007 FR-030). It blocks the text, counts it, and names
the kind. A quiet repair would hide a broken scrubber, and what one pattern repaired another
may have missed.

A second wall that is a copy of the first stops nothing new, so this one reads numbers harder
than the scrubbers do. Digits of any script, digits with anything but letters between them, and
digits held apart by characters nobody can see are one number here.

What passes matters as much, because a blocked transaction gets no category and a blocked query
no answer. Amounts, dates, and numbers of up to nine digits (a terminal, a branch, the end of a
card number) identify nobody, and the scrubbers leave them in. ``redact`` takes the longer ones
out afterwards, since no model has a use for them.

A name has no shape to recognize it by. Blocked are words that stand where the scrubbers always
mask («به نام …»), and known given names after words that may introduce a person or not
(«انتقال به …»). A name without either is the device's job: only the device knows whose it is.
"""

import logging
import re
import unicodedata
from collections.abc import Collection, Iterator
from enum import StrEnum

from smartfinance_ai.normalization import normalize_text
from smartfinance_ai.observability.metrics import PII_GATE_HITS
from smartfinance_ai.privacy.given_names import GIVEN_NAMES
from smartfinance_ai.privacy.pii import EMAIL, PiiKind, luhn_valid

logger = logging.getLogger(__name__)

CARD_DIGITS = 16
# No terminal, branch, or bare amount in the labelled data is this long; bank accounts,
# national ids, and phone numbers are.
MIN_LONG_NUMBER = 10
# With a word like "account" in front, fewer digits say as much.
MIN_LABELLED_NUMBER = 6


class Stage(StrEnum):
    """What the text was about to be used for. A label of ``pii_gate_hits_total``."""

    CLASSIFY = "classify"
    FEEDBACK = "feedback"
    SEARCH = "search"
    HELP = "help"
    VOICE = "voice"
    SKELETON = "skeleton"


class PersonalDataError(ValueError):
    """The gate blocked the text. Carries the kinds it found and never the text."""

    def __init__(self, kinds: tuple[PiiKind, ...]) -> None:
        super().__init__("the text holds personal data: " + ", ".join(kinds))
        self.kinds = kinds


def passes(text: str, stage: Stage) -> bool:
    """Whether ``text`` may be used. A hit is counted, and logged without the text."""
    return not blocked(findings(text), stage)


def blocked(kinds: Collection[str], stage: Stage) -> bool:
    """Whether a gate found anything. Counts and logs the kinds if it did."""
    for kind in kinds:
        PII_GATE_HITS.labels(stage, kind).inc()
    if kinds:
        logger.warning(
            "pii gate blocked a text",
            extra={"stage": str(stage), "pii_kinds": [str(kind) for kind in kinds]},
        )
    return bool(kinds)


def require(text: str, stage: Stage) -> None:
    """Raise ``PersonalDataError`` unless ``text`` passes."""
    if not passes(text, stage):
        raise PersonalDataError(findings(text))


def findings(text: str) -> tuple[PiiKind, ...]:
    """The kinds of personal data in ``text``, sorted. Empty when it may pass."""
    plain = _plain(text)
    kinds = set(_numbers(plain))
    if EMAIL.search(plain):
        kinds.add(PiiKind.EMAIL)
    if _holds_a_name(normalize_text(text)):
        kinds.add(PiiKind.PERSON_NAME)
    return tuple(sorted(kinds))


# ------------------------------------------------------------------ numbers

_INVISIBLE = frozenset({"Cf", "Mn", "Me"})  # format characters and marks on another one


def _plain(text: str) -> str:
    """``text`` with ASCII digits and nothing invisible. For reading numbers only."""
    folded = unicodedata.normalize("NFKC", text)
    if folded.isascii():
        return folded
    return "".join(
        str(unicodedata.decimal(ch)) if ch.isdecimal() else ch
        for ch in folded
        if unicodedata.category(ch) not in _INVISIBLE
    )


# Between two digits of one number: anything that is not itself a letter or a digit.
_GAP = r"[\W_]*"
_IBAN = re.compile(rf"(?<![A-Za-z0-9])IR(?:{_GAP}\d){{24}}", re.IGNORECASE)
_NUMBER = re.compile(rf"\d(?:{_GAP}\d)*")

# A date does not continue a number, and is not continued by one, in its own separators:
# "1403-09-15" is a date and "6037-1403-09-15" is not.
_YEAR = r"(?:1[34]|19|20)?\d\d"
_MONTH = r"(?:1[0-2]|0?[1-9])"
_DAY = r"(?:3[01]|[12]\d|0?[1-9])"
_DATE_OR_TIME = re.compile(
    r"(?<!\d)(?<!\d[/.\-:])(?:"
    rf"{_YEAR}(?P<ymd>[/.\-]){_MONTH}(?P=ymd){_DAY}"
    rf"|{_DAY}(?P<dmy>[/.\-]){_MONTH}(?P=dmy){_YEAR}"
    r"|(?:2[0-3]|[01]?\d):[0-5]\d(?::[0-5]\d)?"
    r")(?![/.\-:]?\d)"
)

# Twelve digits at most, and no leading zero: a hundred billion Toman, or no phone number.
_PLAIN_AMOUNT = r"[1-9]\d{0,11}"
_GROUPED_AMOUNT = r"[1-9]\d{0,2}(?:[,،.]\d{3}){1,3}"
_AMOUNT = rf"(?:{_GROUPED_AMOUNT}|{_PLAIN_AMOUNT})"
_UNIT = (
    r"(?:هزار|میلیون|ملیون|میلیارد|ملیارد|تومان|تومن|ریال"
    r"|thousand|million|billion|tomans?|rials?|irr|irt)"
)
_MONEY = re.compile(
    rf"(?<!\d)(?:{_AMOUNT}\s*[-–—]\s*)?{_AMOUNT}(?!\d)\s*{_UNIT}"
    r"|(?<!\d)[1-9]\d{0,2}(?:[,،]\d{3}){1,3}(?![,،.]?\d)",
    re.IGNORECASE,
)

_MOBILE = re.compile(r"(?:0098|98|0)?9\d{9}")
_LANDLINE = re.compile(r"0[1-8]\d{9}")
# The scrubbers mask this shape as an account number.
_ACCOUNT = re.compile(r"(?<!\d)\d{2,4}[-.]\d{2,4}[-.]\d{4,10}(?!\d)")
_ACCOUNT_LABEL = re.compile(
    r"(?:حساب|سپرده(?:\s+کوتاه\s+مدت)?|ملی|\baccount|\bacct|\ba/c|\bnational\s+id)"
    r"[\W_]*(?:شماره|number|no)?[\W_]*$",
    re.IGNORECASE,
)
_LABEL_CHARS = 40  # how far in front of a number its label is looked for


def _numbers(plain: str) -> Iterator[PiiKind]:
    rest, ibans = _IBAN.subn(" x ", plain)
    if ibans:
        yield PiiKind.IBAN
    # A letter in the place of what may stay, so that its neighbours do not become one number.
    rest = _DATE_OR_TIME.sub(" x ", rest)
    rest = _MONEY.sub(_without_amount, rest)
    for match in _NUMBER.finditer(rest):
        kind = _kind_of_number(match)
        if kind is not None:
            yield kind


def _without_amount(match: re.Match[str]) -> str:
    """Take an amount out, unless its digits belong to a longer number or are a phone's."""
    before = match.string[max(0, match.start() - _LABEL_CHARS) : match.start()]
    continues = re.search(r"\d[\W_]*$", before) is not None
    digits = _digits(match.group())
    if continues or _MOBILE.fullmatch(digits) or _holds_a_card(digits):
        return match.group()
    return " x "


def _kind_of_number(match: re.Match[str]) -> PiiKind | None:
    written = match.group()
    digits = _digits(written)
    if len(digits) < MIN_LABELLED_NUMBER:
        return None
    if _holds_a_card(digits):
        return PiiKind.CARD_NUMBER
    if _MOBILE.fullmatch(digits) or _LANDLINE.fullmatch(digits):
        return PiiKind.PHONE
    if _ACCOUNT.search(written) or _ACCOUNT_LABEL.search(
        match.string, max(0, match.start() - _LABEL_CHARS), match.start()
    ):
        return PiiKind.ACCOUNT_NUMBER
    return PiiKind.DIGIT_RUN if len(digits) >= MIN_LONG_NUMBER else None


def _digits(text: str) -> str:
    return "".join(ch for ch in text if ch.isdecimal())


def _holds_a_card(digits: str) -> bool:
    """Any 16 in a row pass the check: a card may stand right next to another number."""
    return any(
        luhn_valid(digits[start : start + CARD_DIGITS])
        for start in range(len(digits) - CARD_DIGITS + 1)
    )


# ------------------------------------------------------------------ names

_LETTER = r"[^\W\d_]"
# What may stand between the introducing words and the name. Not a bracket: that is where a
# mask begins, "[redacted]" or "<NUM>".
_TO_NAME = r"[\s:\-–—.«\"'(]*"
# The device's own markers (sync_mapper.dart). It masks whatever word follows them.
_NAME_FOLLOWS = re.compile(
    rf"(?<!{_LETTER})(?:به\s+نام|صاحب\s+حساب|نام\s+گیرنده|نام\s+فرستنده)(?!{_LETTER})"
    rf"{_TO_NAME}{_LETTER}"
)
_NAME_MAY_FOLLOW = re.compile(
    rf"(?<!{_LETTER})(?:از\s+طرف|انتقال\s+(?:وجه\s+)?به|(?:واریز|دریافت)\s+از(?:\s+طرف)?|کارت\s+به\s+کارت"
    rf"|گیرنده|فرستنده|آقای|خانم)(?!{_LETTER})"
    rf"{_TO_NAME}(?:(?:به|حساب|کارت|آقای|خانم){_TO_NAME})*({_LETTER}+)"
)


def _holds_a_name(normalized: str) -> bool:
    words = normalized.replace("\u200c", " ")
    if _NAME_FOLLOWS.search(words):
        return True
    return any(match[1] in GIVEN_NAMES for match in _NAME_MAY_FOLLOW.finditer(words))

"""The gate in front of ``ai.template_skeletons`` (018 FR-021): structure in, values out.

``pii_gate`` lets amounts, dates, and short numbers through, because the texts it guards have a
use for them. A skeleton has none: the device replaced every value with a placeholder, so one
digit is one too many, and so is anything in brackets that is not a known placeholder.

Names are read harder here as well. A merchant called «کافه علی» is refused along with the
person, which costs one sample of a format that other devices send too.

Like ``pii_gate`` this one repairs nothing (007 FR-030). What is left after it are words that no
list knows, a merchant or a rare name. ``cluster`` shows those to nobody unless k devices share
them.
"""

import re
from collections.abc import Iterator

from smartfinance_ai.induction.placeholders import (
    AMOUNT,
    BALANCE,
    NUM,
    UnknownPlaceholderError,
    canonical,
)
from smartfinance_ai.normalization import normalize_digits, normalize_text
from smartfinance_ai.normalization.text import ZWNJ
from smartfinance_ai.privacy import PiiKind, Stage, pii_gate
from smartfinance_ai.privacy.given_names import GIVEN_NAMES

# What this gate finds besides the kinds of ``PiiKind``. Values of the label ``kind``.
UNKNOWN_PLACEHOLDER = "unknown_placeholder"
FREE_TEXT = "free_text"  # no amount was masked in it, so it is no transaction
MALFORMED_SOURCE = "malformed_source"

MAX_SOURCE_CHARS = 64

# A whole word. Trying again from its middle would take quadratic time.
_WORD = r"(?<![^\W\d_])[^\W\d_]++"
# «آرمیتا عزیز» and «خانم راستگو» are people whatever the word is, «مشتری عزیز» is nobody.
_ADDRESSED = re.compile(rf"({_WORD})\s+(?:عزیز|گرامی|ارجمند|محترم)(?![^\W\d_])")
# The name is only looked at, since in «جناب آقای راستگو» it is the next title.
_TITLED = re.compile(rf"(?<![^\W\d_])(?:آقای|خانم|جناب|سرکار)\s+(?=({_WORD}))")
_NOBODY = frozenset(
    [
        *("مشتری", "مشتریان", "کاربر", "هموطن", "هموطنان", "همراه", "مشترک", "شهروند", "همکار"),
        *("دوست", "پذیرنده", "دارنده", "صاحب", "حساب", "کارت", "سپرده", "گذار", "و"),
        *("آقا", "آقای", "خانم", "جناب", "سرکار", "عزیز", "گرامی", "ارجمند", "محترم"),
    ]
)

_BANK_ID = re.compile(r"(?!.*\d{4})[a-z][a-z0-9_-]*")
_MOBILE = re.compile(r"(?:\+98|0098|98|0)?9\d{9}")
_BULK_NUMBER = re.compile(r"\+?\d{3,14}")  # «+98200033», «30008528000000»


def admit(text: str) -> str | None:
    """The skeleton with its placeholders in one spelling, or ``None`` when it is refused."""
    if pii_gate.blocked(findings(text), Stage.SKELETON):
        return None
    return canonical(text)


def findings(text: str) -> tuple[str, ...]:
    """What the skeleton holds besides structure, sorted. Empty when it may be stored."""
    try:
        skeleton = canonical(text)
    except UnknownPlaceholderError:
        return (UNKNOWN_PLACEHOLDER,)
    kinds: set[str] = set(pii_gate.findings(skeleton))
    if any(ch.isnumeric() for ch in skeleton):
        kinds.add(PiiKind.DIGIT_RUN)
    if _holds_a_name(skeleton):
        kinds.add(PiiKind.PERSON_NAME)
    if not kinds and not any(value in skeleton for value in (AMOUNT, BALANCE, NUM)):
        kinds.add(FREE_TEXT)
    return tuple(sorted(kinds))


def admit_source(bank_id: str, sender_id: str) -> bool:
    """Whether the bank and the sender look like ones. They are stored next to the text."""
    kinds = sorted(set(_source_findings(bank_id, sender_id)))
    return not pii_gate.blocked(kinds, Stage.SKELETON)


def _source_findings(bank_id: str, sender_id: str) -> Iterator[str]:
    number = re.sub(r"[\s\-().]", "", normalize_digits(sender_id))
    if _MOBILE.fullmatch(number):
        yield PiiKind.PHONE
    elif not _BULK_NUMBER.fullmatch(number):
        # A name or an app, so it is read like any text.
        yield from pii_gate.findings(sender_id)
        if _holds_a_name(sender_id):
            yield PiiKind.PERSON_NAME
    if (
        _BANK_ID.fullmatch(bank_id) is None
        or re.search(r"\w", sender_id) is None
        or max(len(bank_id), len(sender_id)) > MAX_SOURCE_CHARS
    ):
        yield MALFORMED_SOURCE


def _holds_a_name(skeleton: str) -> bool:
    words = normalize_text(skeleton).replace(ZWNJ, " ")
    if not GIVEN_NAMES.isdisjoint(re.findall(_WORD, words)):
        return True
    return any(
        match[1] not in _NOBODY
        for pattern in (_ADDRESSED, _TITLED)
        for match in pattern.finditer(words)
    )

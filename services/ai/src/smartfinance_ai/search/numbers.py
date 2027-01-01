"""Number words, for the date and the money reader of a query."""

import re
from collections.abc import Sequence

from smartfinance_ai.normalization.text import ZWNJ
from smartfinance_ai.voice.utterance import MULTIPLIERS as _MULTIPLIERS
from smartfinance_ai.voice.utterance import RIAL_WORDS as _RIAL
from smartfinance_ai.voice.utterance import TOMAN_WORDS as _TOMAN
from smartfinance_ai.voice.utterance import VALUES

# «۳۵۰ هزار تومنی», «گوشی ۲۰ میلیونی»
MULTIPLIERS = {
    **_MULTIPLIERS,
    **{f"{word}ی": value for word, value in _MULTIPLIERS.items()},
    "thousand": 1_000,
    "k": 1_000,
    "million": 1_000_000,
}
TOMAN_WORDS = _TOMAN | {f"{word}ی" for word in _TOMAN} | {"toman", "tomans"}
RIAL_WORDS = _RIAL | {f"{word}ی" for word in _RIAL} | {"rial", "rials"}
CURRENCY_WORDS = TOMAN_WORDS | RIAL_WORDS
RIAL = "ریال"
HALF = "نیم"
# Between the two ends of a range.
TO_WORDS = ("تا", "الی", "to")

# «چهارصدهزار», «۳۵۰هزارتومان», «یک‌ونیم»: a number that is written as one word.
_PART = "|".join(sorted({*VALUES, *MULTIPLIERS, *CURRENCY_WORDS, HALF}, key=len, reverse=True))
_JOINED = re.compile(
    rf"(?<![\w{ZWNJ}])(?:\d+(?:[.,/]\d+)*|{_PART})(?:{ZWNJ}?(?:و{ZWNJ}?)?(?:{_PART}))+(?![\w{ZWNJ}])"
)
_PARTS = re.compile(rf"\d+(?:[.,/]\d+)*|{_PART}|و")
# Ordinary words can look joined too: «سینه» is not «سی» and «نه».
_SURE = re.compile(rf"\d|صد|ست|{HALF}|{'|'.join({*MULTIPLIERS, *CURRENCY_WORDS})}")
# «100-300», but not the dashes of a date.
_DASH = re.compile(r"(?<![\d/-])(\d[\d,]*)\s*[-–]\s*(\d[\d,]*)(?![\d/-])")


# «دوماه», «سه‌روز»
_COUNTED_UNIT = re.compile(rf"(?<![\w{ZWNJ}])({'|'.join(VALUES)})(?=(?:روز|هفته|ماه|سال)(?!\w))")


def separate_numbers(text: str) -> str:
    """``text`` with a space between the parts of every number and its units."""

    def parts(match: re.Match[str]) -> str:
        found = _PARTS.findall(match.group())
        joined = "و" in found or _SURE.search(match.group())
        return " ".join(found) if joined else match.group()

    text = _DASH.sub(rf"\1 {TO_WORDS[0]} \2", text)
    return _JOINED.sub(parts, _COUNTED_UNIT.sub(r"\1 ", text))


def word_at(words: Sequence[str], i: int) -> str:
    return words[i] if 0 <= i < len(words) else ""


def count_at(words: Sequence[str], i: int) -> tuple[int, int]:
    """The number from 1 to 999 at ``i`` and the position after it, or ``(0, i)``.

    «۲۵», «بیست و پنج», «بیست پنج». The parts get smaller, so «صد و دویست» is two numbers.
    """
    word = word_at(words, i)
    if word.isdecimal():
        return (int(word), i + 1) if len(word) <= 3 and int(word) else (0, i)
    total = VALUES.get(word, 0)
    if not total:
        return 0, i
    end, smallest = i + 1, _size(total)
    while True:
        at = end + 1 if word_at(words, end) == "و" else end
        part = VALUES.get(word_at(words, at), 0)
        if not part or _size(part) >= smallest:
            return total, end
        total, end, smallest = total + part, at + 1, _size(part)


def _size(value: int) -> int:
    """Hundreds, tens, or units. Ten to nineteen are units: nothing is added to them."""
    return 3 if value >= 100 else 2 if value >= 20 else 1

"""The amounts a Persian or English phrase means, in Rials: «بالای ۲۰۰ هزار تومان».

Read by rules and never by the LLM. Integer arithmetic throughout (INV-7); a decimal such as
«۱٫۵ میلیون» is counted in thousandths.

People leave out what is obvious to them. «۳۰۰ تومن» is 300 thousand, because nothing costs 300
Toman, «از ۱۰۰ تا ۲۰۰ هزار» starts at 100 thousand, and an amount without a currency is Toman.
"""

import re
from collections.abc import Sequence
from dataclasses import dataclass, replace

from smartfinance_ai.search.jalali_ranges import persian_digits
from smartfinance_ai.search.numbers import (
    CURRENCY_WORDS,
    HALF,
    MULTIPLIERS,
    RIAL,
    RIAL_WORDS,
    TO_WORDS,
    TOMAN_WORDS,
    count_at,
    word_at,
)
from smartfinance_ai.voice.utterance import MAX_AMOUNT_MINOR, RIALS_PER_TOMAN

_AT_LEAST = (
    ("بالای",),
    ("بالاتر", "از"),
    ("بالا", "تر", "از"),
    ("بیشتر", "از"),
    ("بیش", "از"),
    ("حداقل",),
    ("دست", "کم"),
    ("over",),
    ("above",),
    ("more", "than"),
    ("at", "least"),
)
_AT_MOST = (
    ("زیر",),
    ("کمتر", "از"),
    ("کم", "تر", "از"),
    ("پایینتر", "از"),
    ("پایین", "تر", "از"),
    ("پایین",),
    ("حداکثر",),
    ("تا",),
    ("under",),
    ("below",),
    ("less", "than"),
    ("up", "to"),
    ("at", "most"),
)
_ABOUT = (("حدود",), ("حدودا",), ("تقریبا",), ("نزدیک",), ("about",), ("around",))
_BETWEEN = (("بین",), ("از",), ("between",), ("from",))
_ABOUT_PERCENT = 10
# «بالای ۲» can be thousands or millions. From ten thousand Toman up it is thousands.
_LEAST_BARE = 10_000 * RIALS_PER_TOMAN
# What a bare number counts when it is not money: «زیر ۱۸ سال».
_COUNTED = frozenset(
    {"سال", "ماه", "هفته", "روز", "ساعت", "دقیقه", "تا", "عدد", "نفر", "درصد", "کیلو", "متر"}
)
_SEPARATOR = re.compile(r"[.,/]")


@dataclass(frozen=True, slots=True)
class AmountRange:
    """Rials, both ends included. 0 is no limit."""

    min_minor: int = 0
    max_minor: int = 0


@dataclass(frozen=True, slots=True)
class _Amount:
    thousandths: int
    end: int
    # The first scale word: «میلیون» in «۲ میلیون و ۳۰۰ هزار». 0 when there is none.
    scale: int = 0
    currency: str = ""

    @property
    def is_money(self) -> bool:
        return bool(self.scale or self.currency)

    def scaled(self, scale: int) -> "_Amount":
        return replace(self, thousandths=self.thousandths * scale, scale=scale)

    @property
    def minor(self) -> int:
        value = self.thousandths
        if self.currency in RIAL_WORDS:
            return value // 1000
        if not self.scale and value < 1_000_000:
            value *= 1000  # «۳۰۰ تومن»
        return value * RIALS_PER_TOMAN // 1000


def find_amounts(words: Sequence[str]) -> tuple[AmountRange | None, frozenset[int]]:
    """The first amount phrase in ``words`` and the positions of its words."""
    in_rials = not RIAL_WORDS.isdisjoint(words) and TOMAN_WORDS.isdisjoint(words)
    for start in range(len(words)):
        found = _range_at(words, start, RIAL if in_rials else "")
        if found is not None:
            amounts, end = found
            if 0 < max(amounts.min_minor, amounts.max_minor) <= MAX_AMOUNT_MINOR:
                return amounts, frozenset(range(start, end))
    return None, frozenset()


def _range_at(words: Sequence[str], i: int, currency: str) -> tuple[AmountRange, int] | None:
    """``currency`` is what an amount without one is in, or empty for Toman."""
    at_least, at_most, about, between = (
        _phrase_end(words, i, phrases) for phrases in (_AT_LEAST, _AT_MOST, _ABOUT, _BETWEEN)
    )
    limit = at_least or at_most or about
    start = limit or between or i
    low = _amount_at(words, start, alone=bool(limit))
    if low is None:
        return None

    if not (at_least or at_most):
        joiners = (*TO_WORDS, "و", "and") if between else TO_WORDS
        if word_at(words, low.end) in joiners:
            high = _amount_at(words, low.end + 1)
            if high is not None and (low.is_money or high.is_money):
                low = replace(low, currency=low.currency or high.currency or currency)
                ends = sorted(amount.minor for amount in _same_units(low, high))
                return AmountRange(*ends), high.end

    if not limit and not low.is_money:
        return None
    if not low.is_money and (low.minor < _LEAST_BARE or word_at(words, low.end) in _COUNTED):
        return None

    amount, end = replace(low, currency=low.currency or currency).minor, low.end
    after = tuple(words[end : end + 2])
    if after == ("به", "بالا"):
        return AmountRange(min_minor=amount), end + 2
    if after == ("به", "پایین"):
        return AmountRange(max_minor=amount), end + 2
    if at_least or between:
        return AmountRange(min_minor=amount), end
    if at_most:
        return AmountRange(max_minor=amount), end
    if about:
        margin = amount * _ABOUT_PERCENT // 100
        return AmountRange(amount - margin, amount + margin), end
    return AmountRange(amount, amount), end


def _phrase_end(words: Sequence[str], i: int, phrases: Sequence[tuple[str, ...]]) -> int:
    for phrase in phrases:
        if tuple(words[i : i + len(phrase)]) == phrase:
            return i + len(phrase)
    return 0


def _same_units(low: _Amount, high: _Amount) -> tuple[_Amount, _Amount]:
    """Both ends with the units that only one of them names."""
    if not low.currency:
        low = replace(low, currency=high.currency)
    if not high.currency:
        high = replace(high, currency=low.currency)
    if high.scale and not low.scale and low.scaled(high.scale).minor < high.minor:
        low = low.scaled(high.scale)
    if low.scale and not high.scale and high.scaled(low.scale).minor > low.minor:
        high = high.scaled(low.scale)
    return low, high


def _amount_at(words: Sequence[str], i: int, *, alone: bool = False) -> _Amount | None:
    """The number at ``i`` with its currency. ``alone`` also takes a bare «میلیون»."""
    total, scale, smallest, end = 0, 0, 0, i
    at = i
    while True:
        part, after = _part_at(words, at)
        multiplier = MULTIPLIERS.get(word_at(words, after), 0)
        if not part:
            if not (alone and multiplier and at == i):
                break
            part = 1000
        if not multiplier:
            if smallest >= 1_000_000 and part < 1_000_000:
                part *= 1000  # «۲ میلیون و ۳۵۰»
            total, end = total + part, after
            break
        if smallest and multiplier >= smallest:
            break
        total, end = total + part * multiplier, after + 1
        scale, smallest = scale or multiplier, multiplier
        half = tuple(words[end : end + 2]) == ("و", HALF)
        if half and word_at(words, end + 2) not in MULTIPLIERS:  # «یک میلیون و نیم»
            total, end = total + 500 * multiplier, end + 2
            break
        at = end + 1 if word_at(words, end) == "و" else end
    if not total:
        return None
    currency = word_at(words, end)
    if currency in CURRENCY_WORDS:
        return _Amount(total, end + 1, scale, currency)
    return _Amount(total, end, scale)


def _part_at(words: Sequence[str], i: int) -> tuple[int, int]:
    """One number without its scale, in thousandths: «۳۵۰», «سیصد و پنجاه», «۲ و نیم»."""
    word = word_at(words, i)
    if word == HALF:
        return 500, i + 1
    if word[:1].isdecimal():
        number, end = _written(word, scaled=word_at(words, i + 1) in MULTIPLIERS), i + 1
    else:
        count, end = count_at(words, i)
        number = count * 1000
    half = tuple(words[end : end + 2]) == ("و", HALF)
    if number and half and word_at(words, end + 2) in MULTIPLIERS:
        return number + 500, end + 2
    return number, end


def _written(word: str, *, scaled: bool) -> int:
    """Digits in thousandths: "200,000" and "200.000" are whole, "1.5" and "1/5" are not."""
    whole, *rest = _SEPARATOR.split(word)
    if len(word) > 20:
        return 0
    if not rest:
        return int(whole) * 1000
    grouped = "/" not in word and all(len(group) == 3 for group in rest)
    if grouped and ("," in word or not scaled):
        return int(whole + "".join(rest)) * 1000
    if scaled and len(rest) == 1:
        return int(whole) * 1000 + int(rest[0][:3].ljust(3, "0"))
    return 0


def describe_amounts(amounts: AmountRange) -> str:
    """``amounts`` in Persian words: «بیشتر از ۲۰۰ هزار تومان»."""
    low, high = amounts.min_minor, amounts.max_minor
    if low == high:
        text = _money_text(low)
    elif not high:
        text = f"بیشتر از {_money_text(low)}"
    elif not low:
        text = f"کمتر از {_money_text(high)}"
    else:
        first, last = _money_text(low), _money_text(high)
        text = f"از {first.removesuffix(' تومان')} تا {last}"
    return persian_digits(text)


def _money_text(minor: int) -> str:
    toman, rials = divmod(minor, RIALS_PER_TOMAN)
    if rials:
        return f"{minor:,} ریال"
    if toman % 1000:
        return f"{toman:,} تومان"
    parts = []
    for scale, name in ((10**9, "میلیارد"), (10**6, "میلیون"), (10**3, "هزار")):
        count, toman = divmod(toman, scale)
        if count:
            parts.append(f"{count:,} {name}")
    return f"{' و '.join(parts)} تومان"

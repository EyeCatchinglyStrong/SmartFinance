"""What a spoken Persian phrase says: an amount, a merchant, maybe a day.

This is the deterministic reading of the transcript. It is deliberately literal: the
LLM resolver is what copes with "the hundred-and-twenty-ish one", and this module is
the floor under it, used on its own when the LLM is unavailable.

Money is integer minor units (Rials) throughout (INV-7). The colloquial convention
matters more than the words: "صد و بیست" for a taxi means 120 *thousand* Toman, so a
bare number under 1000 with no unit word is read as thousands of Toman. "ریال" and a
multiplier word ("دو میلیون تومان") are taken at face value.
"""

import re
from dataclasses import dataclass
from enum import StrEnum

from smartfinance_ai.normalization import normalize_text

RIALS_PER_TOMAN = 10
# Above this, a bare number is taken literally; below it, as thousands of Toman.
THOUSANDS_CONVENTION_CEILING = 1000
# Rials. Larger than any plausible personal transaction; refuses nonsense.
MAX_AMOUNT_MINOR = 10**15
CURRENCY = "IRR"


class SpokenScale(StrEnum):
    THOUSANDS_OF_TOMAN = "thousands_of_toman"
    TOMAN = "toman"
    RIAL = "rial"


# "یه" is not here on purpose: in speech it is the article ("یه چیزی حدود صد و بیست"),
# not the number one. A bare multiplier after it still means one ("یه میلیون" → 1,000,000),
# which MULTIPLIERS handles.
VALUES: dict[str, int] = {
    "صفر": 0,
    "یک": 1,
    "دو": 2,
    "سه": 3,
    "چهار": 4,
    "چار": 4,
    "پنج": 5,
    "شش": 6,
    "شیش": 6,
    "هفت": 7,
    "هشت": 8,
    "نه": 9,
    "ده": 10,
    "یازده": 11,
    "دوازده": 12,
    "سیزده": 13,
    "چهارده": 14,
    "پانزده": 15,
    "پونزده": 15,
    "شانزده": 16,
    "شونزده": 16,
    "هفده": 17,
    "هیفده": 17,
    "هجده": 18,
    "هیجده": 18,
    "نوزده": 19,
    "بیست": 20,
    "سی": 30,
    "چهل": 40,
    "پنجاه": 50,
    "شصت": 60,
    "هفتاد": 70,
    "هشتاد": 80,
    "نود": 90,
    "صد": 100,
    "دویست": 200,
    "سیصد": 300,
    "چهارصد": 400,
    "چارصد": 400,
    "پانصد": 500,
    "پونصد": 500,
    "ششصد": 600,
    "شیشصد": 600,
    "هفتصد": 700,
    "هفصد": 700,
    "هشتصد": 800,
    "نهصد": 900,
}

MULTIPLIERS: dict[str, int] = {
    "هزار": 1_000,
    "میلیون": 1_000_000,
    "ملیون": 1_000_000,
    "میلیارد": 1_000_000_000,
    "ملیارد": 1_000_000_000,
}

TOMAN_WORDS = frozenset({"تومان", "تومن", "توم"})
RIAL_WORDS = frozenset({"ریال"})

# Words that carry no merchant and no amount: conjunctions, verbs, pronouns, hedges.
FILLERS = frozenset(
    {
        "و",
        "رو",
        "را",
        "به",
        "از",
        "با",
        "در",
        "که",
        "یه",
        "یک",
        "تا",
        "هم",
        "این",
        "اون",
        "آن",
        "همون",
        "همین",
        "چیزی",
        "چیز",
        "حدود",
        "حدودا",
        "تقریبا",
        "نزدیک",
        "بابت",
        "برای",
        "خرید",
        "پرداخت",
        "پرداختی",
        "گرفتم",
        "گرفته",
        "دادم",
        "زدم",
        "بزن",
        "بزنش",
        "کن",
        "کنش",
        "بکن",
        "کردم",
        "شدم",
        "شد",
        "بود",
        "هست",
        "باشه",
        "لطفا",
        "ثبت",
        "دسته",
        "بندی",
        "دستهبندی",
        "برچسب",
        "تراکنش",
        "مبلغ",
        "قیمت",
        "پول",
        "هزینه",
        "فاکتور",
        "اسمش",
        "اسم",
        "بذار",
        "بگذار",
        "عوض",
        "تغییر",
        "بده",
    }
)

# Relative day words → how many days back the phrase points, inclusive range.
DAY_HINTS: dict[str, tuple[int, int]] = {
    "امروز": (0, 0),
    "دیروز": (1, 1),
    "دیشب": (1, 1),
    "پریروز": (2, 2),
    "هفته": (0, 7),
    "ماه": (0, 31),
}
# A day word is only a hint when it is not part of a merchant name.
PAST_WORDS = frozenset({"پیش", "گذشته", "قبل"})

_TOKEN = re.compile(r"\d+(?:[.,]\d+)?|[^\W\d_]+", re.UNICODE)


@dataclass(frozen=True, slots=True)
class ParsedUtterance:
    transcript: str
    amount_minor: int | None = None
    scale: SpokenScale | None = None
    merchant_text: str = ""
    days_back_from: int | None = None
    days_back_to: int | None = None

    @property
    def currency(self) -> str:
        return CURRENCY

    @property
    def usable(self) -> bool:
        """Something to work with: an amount, a merchant, or both."""
        return self.amount_minor is not None or bool(self.merchant_text)


def _tokens(text: str) -> list[str]:
    return _TOKEN.findall(normalize_text(text))


def _digits_amount(token: str) -> tuple[int, int] | None:
    """``("120", …)`` → (whole, fraction-as-thousandths). Integer arithmetic only."""
    whole, _, frac = token.replace(",", "").partition(".")
    if not whole.isdigit():
        return None
    frac = frac[:3]
    return int(whole), int(frac.ljust(3, "0")) if frac else 0


def parse(transcript: str) -> ParsedUtterance:
    """Read an amount, a merchant and a day hint out of ``transcript``.

    Never raises: an unreadable phrase comes back with nothing filled in.
    """
    tokens = _tokens(transcript)
    total = 0
    current = 0
    frac_thousandths = 0
    saw_number = False
    saw_multiplier = False
    unit: str | None = None
    merchant: list[str] = []
    days: tuple[int, int] | None = None
    max_multiplier = 0

    i = 0
    while i < len(tokens):
        token = tokens[i]
        if token[0].isdigit():
            parsed = _digits_amount(token)
            if parsed is not None:
                whole, frac = parsed
                # "صد و بیست، پانصد" heard as a thousands separator: 120 500.
                if (
                    saw_number
                    and not frac
                    and len(token) == 3
                    and current + total >= 1
                    and i + 1 <= len(tokens)
                ):
                    current = current * 1000 + whole if current else whole
                else:
                    current += whole
                frac_thousandths = frac or frac_thousandths
                saw_number = True
            i += 1
            continue

        if token in VALUES:
            current += VALUES[token]
            saw_number = True
            i += 1
            continue

        if token in MULTIPLIERS:
            multiplier = MULTIPLIERS[token]
            saw_multiplier = True
            base = current or 1
            if multiplier >= max_multiplier and max_multiplier:
                total = (total + base) * multiplier
            else:
                total += base * multiplier
            max_multiplier = max(max_multiplier, multiplier)
            current = 0
            saw_number = True
            i += 1
            continue

        if token in TOMAN_WORDS:
            unit = unit or "toman"
            i += 1
            continue
        if token in RIAL_WORDS:
            unit = "rial"
            i += 1
            continue

        if token in DAY_HINTS:
            hint = DAY_HINTS[token]
            # "هفته"/"ماه" only point backwards with a past word after them.
            if hint[0] == hint[1] or (i + 1 < len(tokens) and tokens[i + 1] in PAST_WORDS):
                days = hint if days is None else days
                i += 2 if hint[0] != hint[1] else 1
                continue

        if token in FILLERS or token in PAST_WORDS:
            i += 1
            continue

        merchant.append(token)
        i += 1

    # "دو میلیون و ۳۵۰" is 2,350,000, not 2,000,350: a small group trailing a millions
    # multiplier is thousands, which is how the amount is said out loud.
    if 0 < current < 1000 and max_multiplier >= 1_000_000:
        current *= 1_000

    amount_minor, scale = _to_minor(total + current, frac_thousandths, unit, saw_multiplier)
    if not saw_number:
        amount_minor, scale = None, None

    return ParsedUtterance(
        transcript=transcript.strip(),
        amount_minor=amount_minor,
        scale=scale,
        merchant_text=" ".join(dict.fromkeys(merchant)),
        days_back_from=days[0] if days else None,
        days_back_to=days[1] if days else None,
    )


def _to_minor(
    value: int, frac_thousandths: int, unit: str | None, saw_multiplier: bool
) -> tuple[int | None, SpokenScale | None]:
    if value <= 0 and frac_thousandths <= 0:
        return None, None
    if unit == "rial":
        scale, unit_minor = SpokenScale.RIAL, 1
    elif not saw_multiplier and unit is None and value < THOUSANDS_CONVENTION_CEILING:
        scale, unit_minor = SpokenScale.THOUSANDS_OF_TOMAN, 1_000 * RIALS_PER_TOMAN
    elif not saw_multiplier and unit == "toman" and value < THOUSANDS_CONVENTION_CEILING:
        # "پنجاه تومان شیر" is fifty thousand Toman: nobody means half a Rial.
        scale, unit_minor = SpokenScale.THOUSANDS_OF_TOMAN, 1_000 * RIALS_PER_TOMAN
    else:
        scale, unit_minor = SpokenScale.TOMAN, RIALS_PER_TOMAN
    minor = value * unit_minor + (unit_minor * frac_thousandths) // 1000
    if minor <= 0 or minor > MAX_AMOUNT_MINOR:
        return None, None
    return minor, scale

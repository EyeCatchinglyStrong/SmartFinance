"""The days a Persian or English phrase means: «ماه پیش», «از تیر تا مهر», "last 3 months".

Read by rules and never by the LLM (007 FR-038): a model that is off by one month returns a
filter that looks right and hides the rows the user asked for.

What the phrases mean here:

- A named period is the whole calendar period. «ماه پیش» is the month before this one, from its
  first day to its last, and «سه ماه پیش» is one month, three back. Weeks start on Saturday.
- «سه ماه اخیر» and «سه ماه گذشته» are a window that ends today.
- A month, season, or day without a year is the latest one that has started.
- A weekday is the last one before today.
"""

import re
from collections.abc import Callable, Sequence
from dataclasses import dataclass, replace
from datetime import date, timedelta
from functools import partial

from smartfinance_ai.search.numbers import (
    CURRENCY_WORDS,
    MULTIPLIERS,
    TO_WORDS,
    count_at,
    word_at,
)

MONTHS = (
    "فروردین",
    "اردیبهشت",
    "خرداد",
    "تیر",
    "مرداد",
    "شهریور",
    "مهر",
    "آبان",
    "آذر",
    "دی",
    "بهمن",
    "اسفند",
)
_SEASONS = {"بهار": 1, "تابستان": 4, "تابستون": 4, "پاییز": 7, "زمستان": 10, "زمستون": 10}
_WEEKDAYS = ("شنبه", "یکشنبه", "دوشنبه", "سهشنبه", "چهارشنبه", "پنجشنبه", "جمعه")
_UNITS = {
    "روز": "day",
    "هفته": "week",
    "ماه": "month",
    "سال": "year",
    "روزه": "day",
    "ماهه": "month",
    "ساله": "year",
    "day": "day",
    "days": "day",
    "week": "week",
    "weeks": "week",
    "month": "month",
    "months": "month",
    "year": "year",
    "years": "year",
}
_DAYS_AGO = {
    "امروز": 0,
    "today": 0,
    "دیروز": 1,
    "دیشب": 1,
    "yesterday": 1,
    "پریروز": 2,
    "پریشب": 2,
}
_YEARS_AGO = {"امسال": 0, "پارسال": 1, "پیرارسال": 2}
_THIS = frozenset({"این", "همین", "this"})
_CURRENT = frozenset({"جاری", "فعلی"})
_AGO = frozenset({"پیش", "قبل", "قبلی", "پیشین"})
_PAST = _AGO | {"گذشته"}
_RECENT = frozenset({"اخیر", "گذشته", "آخر"})
_START = frozenset({"اول", "ابتدای", "ابتدا", "شروع", "اوایل"})
_END = frozenset({"آخر", "انتهای", "انتها", "پایان", "اواخر"})
_ORDINALS = {"اول": 1, "سوم": 3}
_IN = frozenset({"تو", "توی", "در", "in"})
_NOW = frozenset({"الان", "حالا", "کنون", "اکنون", "now"})
# The month's name in a bank's or an insurer's name.
_NAMES_A_FIRM = frozenset({"بانک", "بیمه", "موسسه"})

_LONGEST_MONTH = 31
# What a number after a month's name counts when it is not a day.
_MEASURES = frozenset({*MULTIPLIERS, *CURRENCY_WORDS, *_UNITS, *TO_WORDS, "عدد", "بار", "نفر"})

_DATE = re.compile(r"(\d{4})[/-](\d{1,2})[/-](\d{1,2})")
_ISO_DATE = re.compile(r"[0-9]{4}-[0-9]{2}-[0-9]{2}")
# Years the leap rule below is right for. Also what core-api accepts.
_YEARS = range(1300, 1500)

# The calendar repeats every 33 years in this span; these are its leap years.
_CYCLE = 33
_LEAP_YEARS = (1, 5, 9, 13, 17, 22, 26, 30)


@dataclass(frozen=True, slots=True, order=True)
class JalaliDate:
    year: int
    month: int
    day: int

    def __str__(self) -> str:
        return f"{self.year:04d}-{self.month:02d}-{self.day:02d}"

    def to_date(self) -> date:
        first_half = min(self.month - 1, 6)
        day_of_year = first_half * 31 + (self.month - 1 - first_half) * 30 + self.day
        return date.fromordinal(_EPOCH + _days_before(self.year) + day_of_year)

    @classmethod
    def from_date(cls, day: date) -> "JalaliDate":
        year = day.year - 621
        if day < cls(year, 1, 1).to_date():
            year -= 1
        left = (day - cls(year, 1, 1).to_date()).days
        month = left // 31 + 1 if left < 186 else (left - 186) // 30 + 7
        first_half = min(month - 1, 6)
        return cls(year, month, left - first_half * 31 - (month - 1 - first_half) * 30 + 1)

    def plus_days(self, days: int) -> "JalaliDate":
        return JalaliDate.from_date(self.to_date() + timedelta(days=days))

    def minus_months(self, months: int) -> "JalaliDate":
        """The same day ``months`` earlier, or the last day of a month that is shorter."""
        index = self.year * 12 + self.month - 1 - months
        year, month = index // 12, index % 12 + 1
        return JalaliDate(year, month, min(self.day, _month_length(year, month)))


def _days_before(year: int) -> int:
    cycles, rest = divmod(year - 1, _CYCLE)
    leap_days = cycles * len(_LEAP_YEARS) + sum(leap <= rest for leap in _LEAP_YEARS)
    return 365 * (year - 1) + leap_days


_EPOCH = date(2025, 3, 21).toordinal() - _days_before(1404) - 1  # 1404-01-01


def _month_length(year: int, month: int) -> int:
    if month <= 6:
        return 31
    return 30 if month < 12 or year % _CYCLE in _LEAP_YEARS else 29


def parse_jalali(text: str) -> JalaliDate:
    """Read ``YYYY-MM-DD``. Raises ``ValueError`` for anything that is not a day."""
    if not _ISO_DATE.fullmatch(text):
        raise ValueError("not a Jalali date in the form YYYY-MM-DD")
    day = _valid_day(*(int(part) for part in text.split("-")))
    if day is None:
        raise ValueError("not a day of the Jalali calendar")
    return day


def _valid_day(year: int, month: int, day: int) -> JalaliDate | None:
    if year in _YEARS and 1 <= month <= 12 and 1 <= day <= _month_length(year, month):
        return JalaliDate(year, month, day)
    return None


@dataclass(frozen=True, slots=True)
class DateRange:
    """Both days are included. No ``first`` means since ever."""

    first: JalaliDate | None
    last: JalaliDate


@dataclass(frozen=True, slots=True)
class _Period:
    """A stretch of days that one phrase names, and the position after the phrase."""

    first: JalaliDate
    last: JalaliDate
    end: int
    # The phrase named no year, so another year may be meant: «از بهمن تا اردیبهشت».
    any_year: bool = False

    def year_before(self) -> "_Period":
        first, last = self.first, self.last
        return replace(
            self,
            first=JalaliDate(first.year - 1, first.month, 1)
            if first.day == 1
            else first.minus_months(12),
            last=_month(last.year - 1, last.month).last
            if last == _month(last.year, last.month).last
            else last.minus_months(12),
        )


def _month(year: int, month: int, end: int = 0, months: int = 1) -> _Period:
    last = month + months - 1
    return _Period(
        JalaliDate(year, month, 1), JalaliDate(year, last, _month_length(year, last)), end
    )


def _year(year: int, end: int) -> _Period:
    return _month(year, 1, end, months=12)


def find_dates(words: Sequence[str], today: JalaliDate) -> tuple[DateRange | None, frozenset[int]]:
    """The first date phrase in ``words`` and the positions of its words."""
    for start in range(len(words)):
        found = _range_at(words, start, today)
        if found is not None:
            dates, end = found
            return dates, frozenset(range(start, end))
    return None, frozenset()


def _range_at(words: Sequence[str], i: int, today: JalaliDate) -> tuple[DateRange, int] | None:
    word = word_at(words, i)
    period = partial(_period_at, words, today=today)

    if word in TO_WORDS and (until := period(i + 1)):
        return DateRange(None, until.last), until.end
    opens = word in ("از", "بین", "from", "between", "since")
    if opens:
        i += 1

    # «از ۱ تا ۱۵ مهر»
    day, after = _day_number_at(words, i)
    if day and word_at(words, after) in (*TO_WORDS, "و") and (until := period(after + 1)):
        first = _valid_day(until.last.year, until.last.month, day)
        if until.first == until.last and first is not None and first <= until.last:
            return DateRange(first, until.last), until.end

    since = period(i)
    if since is None:
        return None
    joiners = (*TO_WORDS, "و", "and") if opens or since.any_year else TO_WORDS
    if word_at(words, since.end) in joiners:
        if words[since.end] in TO_WORDS and word_at(words, since.end + 1) in _NOW:
            return DateRange(since.first, today), since.end + 2
        until = period(since.end + 1)
        if until is not None:
            if since.any_year and since.first > until.last:
                since = since.year_before()
            if words[since.end] in TO_WORDS and since.first <= until.last:
                return DateRange(since.first, until.last), until.end
            if since.first <= until.last:
                return DateRange(since.first, max(since.last, until.last)), until.end
    if word in ("از", "since") and since.first <= today:
        return DateRange(since.first, today), since.end
    return DateRange(since.first, since.last), since.end


def _period_at(words: Sequence[str], i: int, *, today: JalaliDate) -> _Period | None:
    for read in (
        _named_day,
        _written_date,
        _weekday,
        _edge,
        _month_or_season,  # before the year alone: «پارسال مهر»
        _relative,
        _plain_year,
    ):
        found = read(words, i, today)
        if found is not None:
            return found
    return None


def _named_day(words: Sequence[str], i: int, today: JalaliDate) -> _Period | None:
    ago = _DAYS_AGO.get(word_at(words, i))
    return None if ago is None else _calendar("day", ago, today, i + 1)


def _written_date(words: Sequence[str], i: int, _: JalaliDate) -> _Period | None:
    match = _DATE.fullmatch(word_at(words, i))
    day = _valid_day(*(int(part) for part in match.groups())) if match else None
    return _Period(day, day, i + 1) if day else None


def _weekday(words: Sequence[str], i: int, today: JalaliDate) -> _Period | None:
    name, end = word_at(words, i), i + 1
    if word_at(words, end) == "شنبه":  # «سه شنبه»
        name, end = name + "شنبه", end + 1
    if name not in _WEEKDAYS:
        return None
    if word_at(words, end) in _PAST:
        end += 1
    back = (_days_into_week(today) - _WEEKDAYS.index(name) - 1) % 7 + 1
    return _calendar("day", back, today, end)


def _edge(words: Sequence[str], i: int, today: JalaliDate) -> _Period | None:
    """«اول تیر» is its first day. «آخر شهریور» is the month, so a range can end with it."""
    word, unit = word_at(words, i), _UNITS.get(word_at(words, i + 1))
    if word not in _START and word not in _END:
        return None
    period = _period_at(words, i + 1, today=today)
    if period is None and unit and not (word in _END and unit == "week"):  # a weekend
        period = _calendar(unit, 0, today, i + 2)
    if period is not None and word in _START:
        return replace(period, last=period.first)
    return period


def _relative(words: Sequence[str], i: int, today: JalaliDate) -> _Period | None:
    """«این ماه», «ماه پیش», «دو ماه پیش», «سه ماه اخیر», "last month", "last 3 months"."""
    word = word_at(words, i)
    if word in _YEARS_AGO:
        return _calendar("year", _YEARS_AGO[word], today, i + 1)
    if word in _THIS and word_at(words, i + 1) in _UNITS:
        return _calendar(_UNITS[words[i + 1]], 0, today, i + 2)
    if word in ("last", "past", "previous"):
        count, end = count_at(words, i + 1)
        if count and word_at(words, end) in _UNITS:
            return _window(_UNITS[words[end]], count, today, end + 1)
        if word_at(words, i + 1) in _UNITS:
            return _calendar(_UNITS[words[i + 1]], 1, today, i + 2)
        return None

    count, i = count_at(words, i)
    unit, end = _UNITS.get(word_at(words, i)), i + 1
    if unit is None:
        return None
    if word_at(words, end) == "ی":  # «هفته‌ی گذشته»
        end += 1
    after = word_at(words, end)
    if not count and after in _CURRENT:
        return _calendar(unit, 0, today, end + 1)
    if after in _RECENT and (count or after == "اخیر"):
        return _window(unit, count or 1, today, end + 1)
    if after in _PAST or (count and after == "ago"):
        return _calendar(unit, count or 1, today, end + 1)
    return None


def _month_or_season(words: Sequence[str], i: int, today: JalaliDate) -> _Period | None:
    """«مهر», «۱۵ مهر», «مهر پارسال», «پارسال مهر». Without a year, the latest one that started."""
    year = _whole_year(words, i, today)  # «پارسال تو زمستون»
    at = year.end + (word_at(words, year.end) in _IN) if year else i
    day, at = _day_number_at(words, at)
    if word_at(words, at) == "ماه" and _month_name(word_at(words, at + 1)):  # «ماه مهر»
        at += 1
    name = _month_name(word_at(words, at)) or word_at(words, at)
    if word_at(words, at - 1) in _NAMES_A_FIRM:
        return None
    end = at + 1
    if name in MONTHS and word_at(words, end) == "ماه":
        end += 1

    make: Callable[[int], _Period | None]
    if name in MONTHS:
        if not day:
            day, after = _day_number_at(words, end)  # «مهر ۱۵»
            if day > _LONGEST_MONTH or word_at(words, after) in _MEASURES:
                day, after = 0, end
            end = after
        month = MONTHS.index(name) + 1
        make = partial(_day_of, month, day) if day else partial(_month, month=month)
    elif name in _SEASONS and not day:
        make = partial(_month, month=_SEASONS[name], months=3)
    else:
        return None

    if year is None:
        year = _whole_year(words, end, today)
        end = year.end if year else end
    if year is not None:
        named = make(year.first.year)
        return replace(named, end=end) if named else None
    for candidate in (today.year, today.year - 1):
        found = make(candidate)
        if found is not None and found.first <= today:
            return replace(found, end=end, any_year=True)
    return None


def _whole_year(words: Sequence[str], i: int, today: JalaliDate) -> _Period | None:
    found = _plain_year(words, i, today) or _relative(words, i, today)
    return found if found and replace(found, end=0) == _year(found.first.year, 0) else None


def _month_name(word: str) -> str:
    """«مهر» for «مهر» and «مهرماه», or empty."""
    name = word.removesuffix("ماه")
    return name if name in MONTHS else ""


def _day_number_at(words: Sequence[str], i: int) -> tuple[int, int]:
    """«۱۵», «پانزده», «پانزدهم», «۱۵ام», «اول», and the position after it, or ``(0, i)``."""
    word = word_at(words, i)
    if word in _ORDINALS:
        return _ORDINALS[word], i + 1
    day, end = count_at((*words[:i], word.removesuffix("م"), *words[i + 1 :]), i)
    return day, end + 1 if day and word_at(words, end) in ("ام", "م") else end


def _day_of(month: int, day: int, year: int) -> _Period | None:
    found = _valid_day(year, month, day)
    return _Period(found, found, 0) if found else None


def _plain_year(words: Sequence[str], i: int, _: JalaliDate) -> _Period | None:
    """«سال ۱۴۰۴», «۱۴۰۴». An amount is not a year: «۱۴۰۴ تومان»."""
    at = i + 1 if word_at(words, i) == "سال" else i
    word, after = word_at(words, at), word_at(words, at + 1)
    if not (word.isdecimal() and len(word) == 4 and int(word) in _YEARS):
        return None
    if after in CURRENCY_WORDS or after in MULTIPLIERS:
        return None
    return _year(int(word), at + 1)


def _days_into_week(day: JalaliDate) -> int:
    return (day.to_date().weekday() + 2) % 7  # Saturday is 0


def _calendar(unit: str, ago: int, today: JalaliDate, end: int) -> _Period:
    """The whole calendar period ``ago`` units before the current one."""
    if unit == "month":
        month = today.minus_months(ago)
        return _month(month.year, month.month, end)
    if unit == "year":
        return _year(today.year - ago, end)
    if unit == "week":
        saturday = today.plus_days(-_days_into_week(today) - 7 * ago)
        return _Period(saturday, saturday.plus_days(6), end)
    day = today.plus_days(-ago)
    return _Period(day, day, end)


def _window(unit: str, count: int, today: JalaliDate, end: int) -> _Period:
    """The last ``count`` units up to today."""
    if unit in ("month", "year"):
        first = today.minus_months(count * (12 if unit == "year" else 1)).plus_days(1)
    else:
        first = today.plus_days(1 - count * (7 if unit == "week" else 1))
    return _Period(first, today, end)


_PERSIAN_DIGITS = str.maketrans("0123456789,", "۰۱۲۳۴۵۶۷۸۹٬")


def persian_digits(text: str) -> str:
    return text.translate(_PERSIAN_DIGITS)


def describe_dates(dates: DateRange) -> str:
    """``dates`` in Persian words: «مهر ۱۴۰۵», «از ۹ تا ۱۵ آبان ۱۴۰۵»."""
    first, last = dates.first, dates.last
    whole_end = last.day == _month_length(last.year, last.month)
    if first is None:
        text = f"تا {_day_text(last)} {last.year}"
    elif first == last:
        text = f"{_day_text(last)} {last.year}"
    elif first.day == 1 and whole_end:
        names = MONTHS[first.month - 1], MONTHS[last.month - 1]
        if (first.year, first.month) == (last.year, last.month):
            text = f"{names[1]} {last.year}"
        elif first.year == last.year and (first.month, last.month) == (1, 12):
            text = f"سال {last.year}"
        elif first.year == last.year:
            text = f"از {names[0]} تا {names[1]} {last.year}"
        else:
            text = f"از {names[0]} {first.year} تا {names[1]} {last.year}"
    elif first.year != last.year:
        text = f"از {_day_text(first)} {first.year} تا {_day_text(last)} {last.year}"
    elif first.month != last.month:
        text = f"از {_day_text(first)} تا {_day_text(last)} {last.year}"
    else:
        text = f"از {first.day} تا {_day_text(last)} {last.year}"
    return persian_digits(text)


def _day_text(day: JalaliDate) -> str:
    return f"{day.day} {MONTHS[day.month - 1]}"

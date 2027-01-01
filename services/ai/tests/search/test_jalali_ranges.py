import json
from datetime import date, timedelta
from pathlib import Path

import pytest
from hypothesis import given
from hypothesis import strategies as st

from smartfinance_ai.search.jalali_ranges import (
    DateRange,
    JalaliDate,
    describe_dates,
    find_dates,
    parse_jalali,
)
from smartfinance_ai.search.words import split_words

VECTORS = json.loads((Path(__file__).parents[4] / "testdata/jalali-vectors.json").read_text())
TODAY = JalaliDate(1405, 8, 15)  # a Friday, the last day of the Iranian week


def _read(query: str, today: JalaliDate = TODAY) -> tuple[str, str] | None:
    """The range as text, and the query without the words that gave it."""
    words = split_words(query)
    found, _ = find_dates(words.texts, today)
    return (str(found.first or ""), str(found.last or "")) if found else None


class TestCalendar:
    @pytest.mark.parametrize("vector", VECTORS, ids=lambda v: str(v["utc"]))
    def test_agrees_with_the_shared_vectors(self, vector: dict[str, int | str]) -> None:
        # The vectors give the day in Tehran, 3.5 hours ahead of the instant in UTC.
        instant = str(vector["utc"])
        day = date.fromisoformat(instant[:10])
        if instant[11:] >= "20:30":
            day += timedelta(days=1)

        jalali = JalaliDate(int(vector["year"]), int(vector["month"]), int(vector["day"]))

        assert jalali.to_date() == day
        assert JalaliDate.from_date(day) == jalali

    @given(st.dates(min_value=date(1921, 3, 21), max_value=date(2090, 1, 1)))
    def test_every_day_survives_the_round_trip(self, day: date) -> None:
        jalali = JalaliDate.from_date(day)

        assert jalali.to_date() == day
        assert parse_jalali(str(jalali)) == jalali
        assert JalaliDate.from_date(day + timedelta(days=1)) > jalali

    @pytest.mark.parametrize(
        "text",
        [
            "",
            "1405",
            "1405-8-15",
            "1405-13-01",
            "1405-00-10",
            "1405-07-31",
            "1404-12-30",
            "2026-11-06",
            "1405/08/15",
            "1405-08-15T00:00",
            "۱۴۰۵-۰۸-۱۵",
        ],
    )
    def test_refuses_what_is_not_a_day(self, text: str) -> None:
        with pytest.raises(ValueError, match="Jalali"):
            parse_jalali(text)

    def test_knows_leap_years(self) -> None:
        assert parse_jalali("1403-12-30") == JalaliDate(1403, 12, 30)


@pytest.mark.parametrize(
    ("query", "first", "last"),
    [
        # days
        ("تراکنش‌های امروز", "1405-08-15", "1405-08-15"),
        ("خرید دیروز", "1405-08-14", "1405-08-14"),
        ("شام دیشب", "1405-08-14", "1405-08-14"),
        ("پریروز", "1405-08-13", "1405-08-13"),
        ("دو روز پیش", "1405-08-13", "1405-08-13"),
        ("۲۰ روز قبل", "1405-07-25", "1405-07-25"),
        # weeks start on Saturday
        ("این هفته", "1405-08-09", "1405-08-15"),
        ("هفته پیش", "1405-08-02", "1405-08-08"),
        ("هفته‌ی گذشته", "1405-08-02", "1405-08-08"),
        ("دو هفته پیش", "1405-07-25", "1405-08-01"),
        # calendar months
        ("این ماه", "1405-08-01", "1405-08-30"),
        ("ماه جاری", "1405-08-01", "1405-08-30"),
        ("ماه پیش", "1405-07-01", "1405-07-30"),
        ("ماه قبلی", "1405-07-01", "1405-07-30"),
        ("ماه‌پیش", "1405-07-01", "1405-07-30"),
        ("سه ماه پیش", "1405-05-01", "1405-05-31"),
        ("هزینه های دوماه قبل", "1405-06-01", "1405-06-31"),
        ("last month", "1405-07-01", "1405-07-30"),
        ("this week", "1405-08-09", "1405-08-15"),
        ("yesterday", "1405-08-14", "1405-08-14"),
        # windows that end today
        ("سه ماه اخیر", "1405-05-16", "1405-08-15"),
        ("سه‌ماه گذشته", "1405-05-16", "1405-08-15"),
        ("۱۰ روز اخیر", "1405-08-06", "1405-08-15"),
        ("دو هفته اخیر", "1405-08-02", "1405-08-15"),
        ("یک سال گذشته", "1404-08-16", "1405-08-15"),
        ("سه ماهه‌ی اخیر", "1405-05-16", "1405-08-15"),
        ("این ده روز آخر", "1405-08-06", "1405-08-15"),
        ("last 3 months", "1405-05-16", "1405-08-15"),
        # years
        ("امسال", "1405-01-01", "1405-12-29"),
        ("پارسال", "1404-01-01", "1404-12-29"),
        ("سال گذشته", "1404-01-01", "1404-12-29"),
        ("دو سال پیش", "1403-01-01", "1403-12-30"),
        ("سال ۱۴۰۴", "1404-01-01", "1404-12-29"),
        ("خرج‌های ۱۴۰۳", "1403-01-01", "1403-12-30"),
        # month names mean their latest start
        ("مهر", "1405-07-01", "1405-07-30"),
        ("حقوق مهر ماه", "1405-07-01", "1405-07-30"),
        ("مهرماه امسال", "1405-07-01", "1405-07-30"),
        ("۲۰ مهرماه", "1405-07-20", "1405-07-20"),
        ("آبان", "1405-08-01", "1405-08-30"),
        ("آذر", "1404-09-01", "1404-09-30"),
        ("اسفند", "1404-12-01", "1404-12-29"),
        ("مهر ۱۴۰۳", "1403-07-01", "1403-07-30"),
        ("مهر پارسال", "1404-07-01", "1404-07-30"),
        ("مهر ماه سال گذشته", "1404-07-01", "1404-07-30"),
        ("پارسال مهر", "1404-07-01", "1404-07-30"),
        ("پارسال تو زمستون", "1404-10-01", "1404-12-29"),
        ("سال گذشته ۱۵ مهر", "1404-07-15", "1404-07-15"),
        ("مهر ۱۵", "1405-07-15", "1405-07-15"),
        ("آبان سوم", "1405-08-03", "1405-08-03"),
        ("مهر ۱۵ هزار تومان", "1405-07-01", "1405-07-30"),
        ("مهر ۱۵ تا قهوه", "1405-07-01", "1405-07-30"),
        ("۱۵ مهر", "1405-07-15", "1405-07-15"),
        ("پانزده مهر ۱۴۰۴", "1404-07-15", "1404-07-15"),
        ("۲۰ آبان", "1404-08-20", "1404-08-20"),
        ("1405/07/03", "1405-07-03", "1405-07-03"),
        ("۳۱ مهر", "1405-07-01", "1405-07-30"),  # there is no such day, so the month
        # seasons
        ("بهار", "1405-01-01", "1405-03-31"),
        ("تابستون پارسال", "1404-04-01", "1404-06-31"),
        ("پاییز", "1405-07-01", "1405-09-30"),
        ("زمستان", "1404-10-01", "1404-12-29"),
        # weekdays mean the last one before today
        ("چهارشنبه", "1405-08-13", "1405-08-13"),
        ("سه‌شنبه", "1405-08-12", "1405-08-12"),
        ("پنج شنبه گذشته", "1405-08-14", "1405-08-14"),
        ("جمعه", "1405-08-08", "1405-08-08"),
        # from and to
        ("از تیر تا مهر", "1405-04-01", "1405-07-30"),
        ("تیر تا مهر", "1405-04-01", "1405-07-30"),
        ("بین تیر و مهر", "1405-04-01", "1405-07-30"),
        ("مهر و آبان", "1405-07-01", "1405-08-30"),
        ("از بهمن تا اردیبهشت", "1404-11-01", "1405-02-31"),
        ("از مهر تا آبان پارسال", "1404-07-01", "1404-08-30"),
        ("از ۱ تا ۱۵ مهر", "1405-07-01", "1405-07-15"),
        ("از ۲۰ شهریور تا ۵ مهر", "1405-06-20", "1405-07-05"),
        ("۱۴۰۵/۰۲/۰۱ تا ۱۴۰۵/۰۴/۳۱", "1405-02-01", "1405-04-31"),
        ("از مهر", "1405-07-01", "1405-08-15"),
        ("از مهر تا الان", "1405-07-01", "1405-08-15"),
        ("امسال تا امروز", "1405-01-01", "1405-08-15"),
        ("پارسال تا مهر", "1404-01-01", "1405-07-30"),
        ("از اول ماه", "1405-08-01", "1405-08-15"),
        ("از ابتدای سال", "1405-01-01", "1405-08-15"),
        ("از دیروز", "1405-08-14", "1405-08-15"),
        ("تا مهر", "", "1405-07-30"),
        ("از اول تیر تا آخر شهریور", "1405-04-01", "1405-06-31"),
        ("از ابتدای تیر تا انتهای شهریور امسال", "1405-04-01", "1405-06-31"),
        ("از شروع تیر تا پایان شهریور پارسال", "1404-04-01", "1404-06-31"),
        ("از اول این ماه تا امروز", "1405-08-01", "1405-08-15"),
        ("از اول این هفته", "1405-08-09", "1405-08-15"),
        ("از اول امسال", "1405-01-01", "1405-08-15"),
        ("از اول سال ۱۴۰۴ تا آخر خرداد", "1404-01-01", "1405-03-31"),
        ("از اول مهر", "1405-07-01", "1405-08-15"),
        ("اول مهر", "1405-07-01", "1405-07-01"),
        ("آخر مهر", "1405-07-01", "1405-07-30"),
        ("از پنجم تا دوازدهم آبان", "1405-08-05", "1405-08-12"),
        ("از پنجم تا ۱۲ آبان", "1405-08-05", "1405-08-12"),
        ("۵ الی ۱۲ آبان", "1405-08-05", "1405-08-12"),
        ("۵-۱۲ آبان", "1405-08-05", "1405-08-12"),
        ("تیر الی مهر", "1405-04-01", "1405-07-30"),
    ],
)
def test_reads_a_range(query: str, first: str, last: str) -> None:
    assert _read(query) == (first, last)


@pytest.mark.parametrize(
    "query",
    [
        "قهوه",
        "بانک مهر ایران",  # a bank, not the month
        "بیمه دی",
        "وام بانک دی",
        "۳ تا قهوه",
        "از دیجی کالا",
        "۱۴۰۴ تومان",  # money, not a year
        "بالای ۱۴۰۰ هزار تومان",
        "ماهی",
        "آخر خط",
        "اول صبح",
        "ماه آخر",
        "هفت",
        "",
    ],
)
def test_leaves_other_text_alone(query: str) -> None:
    assert _read(query) is None


@pytest.mark.parametrize(
    ("query", "rest"),
    [
        ("قهوه‌های ماه پیش بالای ۲۰۰ هزار تومان", "قهوه‌های بالای 200 هزار تومان"),
        ("اجاره خونه از فروردین تا مرداد", "اجاره خونه"),
        ("شارژ موبایل از اول ماه", "شارژ موبایل"),
        ("خرید سوپری ۱۵ مهر", "خرید سوپری"),
        ("پارسال چقدر قبض برق دادم", "چقدر قبض برق دادم"),
        ("مهر ماه سال گذشته چقدر حقوق گرفتم", "چقدر حقوق گرفتم"),
    ],
)
def test_says_which_words_it_used(query: str, rest: str) -> None:
    words = split_words(query)

    _, used = find_dates(words.texts, TODAY)

    assert words.without(used) == rest


def test_a_week_and_a_window_cross_the_new_year() -> None:
    new_year = JalaliDate(1405, 1, 2)  # a Sunday

    assert _read("این هفته", new_year) == ("1405-01-01", "1405-01-07")
    assert _read("هفته پیش", new_year) == ("1404-12-23", "1404-12-29")
    assert _read("ماه پیش", new_year) == ("1404-12-01", "1404-12-29")
    assert _read("دو ماه اخیر", JalaliDate(1405, 1, 31)) == ("1404-12-01", "1405-01-31")


@given(
    st.text(alphabet="ازتابینوهفتماهسلپیشخرگذد ۰۱۲۳۴۵۶۷۸۹0123/-\u200c", max_size=40),
    st.dates(min_value=date(2020, 1, 1), max_value=date(2050, 1, 1)),
)
def test_never_raises_and_never_runs_backwards(text: str, day: date) -> None:
    words = split_words(text)

    found, used = find_dates(words.texts, JalaliDate.from_date(day))

    assert (found is None) == (not used)
    if found and found.first and found.last:
        assert found.first <= found.last


@pytest.mark.parametrize(
    ("first", "last", "text"),
    [
        ("1405-07-15", "1405-07-15", "۱۵ مهر ۱۴۰۵"),
        ("1405-07-01", "1405-07-30", "مهر ۱۴۰۵"),
        ("1404-12-01", "1404-12-29", "اسفند ۱۴۰۴"),
        ("1405-01-01", "1405-12-29", "سال ۱۴۰۵"),
        ("1405-04-01", "1405-07-30", "از تیر تا مهر ۱۴۰۵"),
        ("1404-11-01", "1405-02-31", "از بهمن ۱۴۰۴ تا اردیبهشت ۱۴۰۵"),
        ("1405-08-09", "1405-08-15", "از ۹ تا ۱۵ آبان ۱۴۰۵"),
        ("1405-05-16", "1405-08-15", "از ۱۶ مرداد تا ۱۵ آبان ۱۴۰۵"),
        ("1404-08-16", "1405-08-15", "از ۱۶ آبان ۱۴۰۴ تا ۱۵ آبان ۱۴۰۵"),
        ("", "1405-07-30", "تا ۳۰ مهر ۱۴۰۵"),
    ],
)
def test_describes_a_range_in_persian(first: str, last: str, text: str) -> None:
    dates = DateRange(parse_jalali(first) if first else None, parse_jalali(last))

    assert describe_dates(dates) == text

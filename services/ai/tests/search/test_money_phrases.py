import pytest
from hypothesis import given
from hypothesis import strategies as st

from smartfinance_ai.search.money_phrases import AmountRange, describe_amounts, find_amounts
from smartfinance_ai.search.words import split_words


def _read(query: str) -> tuple[int, int] | None:
    found, _ = find_amounts(split_words(query).texts)
    return (found.min_minor, found.max_minor) if found else None


@pytest.mark.parametrize(
    ("query", "min_minor", "max_minor"),
    [
        # at least
        ("بالای ۲۰۰ هزار تومان", 2_000_000, 0),
        ("بیشتر از ۲۰۰ هزار تومن", 2_000_000, 0),
        ("بیش از ۲۰۰ هزار تومان", 2_000_000, 0),
        ("حداقل ۲۰۰ هزار", 2_000_000, 0),
        ("۲۰۰ هزار تومان به بالا", 2_000_000, 0),
        ("از ۲۰۰ هزار تومان به بالا", 2_000_000, 0),
        ("over 200 هزار تومان", 2_000_000, 0),
        # at most
        ("زیر ۱ میلیون", 0, 10_000_000),
        ("کمتر از پنجاه هزار تومن", 0, 500_000),
        ("حداکثر صد هزار تومان", 0, 1_000_000),
        ("تا ۵۰۰ هزار تومان", 0, 5_000_000),
        ("۵۰۰ هزار تومان به پایین", 0, 5_000_000),
        # between
        ("بین ۵۰۰ هزار تا ۲ میلیون تومان", 5_000_000, 20_000_000),
        ("از ۱۰۰ تا ۲۰۰ هزار تومان", 1_000_000, 2_000_000),
        ("بین ۱۰۰ و ۲۰۰ هزار تومان", 1_000_000, 2_000_000),
        ("بین صد و بیست و دویست هزار تومن", 1_200_000, 2_000_000),
        ("یک تا دو میلیون", 10_000_000, 20_000_000),
        ("۵۰۰ تا ۲ میلیون", 5_000_000, 20_000_000),
        ("بین ۲ میلیون تا ۵۰۰ هزار تومان", 5_000_000, 20_000_000),
        ("۱۰۰ هزار الی ۳۰۰ هزار تومن", 1_000_000, 3_000_000),
        ("100-300 هزار تومن", 1_000_000, 3_000_000),
        ("حدود ۱۰۰ هزار تا ۳۰۰ هزار تومان", 1_000_000, 3_000_000),
        # one amount
        ("خرید ۳۵۰ هزار تومنی", 3_500_000, 3_500_000),
        ("۳۵۰هزارتومان", 3_500_000, 3_500_000),
        ("۲۰۰٬۰۰۰ تومان", 2_000_000, 2_000_000),
        ("200,000 تومان", 2_000_000, 2_000_000),
        ("۲۰۰.۰۰۰ تومان", 2_000_000, 2_000_000),
        ("حدود ۲۰۰ هزار تومان", 1_800_000, 2_200_000),
        # how numbers are written and said
        ("بالای دو میلیون و سیصد و پنجاه هزار تومان", 23_500_000, 0),
        ("بالای ۲ میلیون و ۳۵۰", 23_500_000, 0),
        ("بالای یک و نیم میلیون", 15_000_000, 0),
        ("بالای یک میلیون و نیم", 15_000_000, 0),
        ("بالای یک‌ونیم میلیون", 15_000_000, 0),
        ("بالای ۲ونیم میلیون", 25_000_000, 0),
        ("بالای ۲ و نیم میلیون تومان", 25_000_000, 0),
        ("بالای چهارصدهزار تومان", 4_000_000, 0),
        ("بالای صدوبیست هزار تومان", 1_200_000, 0),
        ("بالای هفتصدپنجاه هزار تومن", 7_500_000, 0),
        ("بالای هفتصد پنجاه هزار تومن", 7_500_000, 0),
        ("بالای پنجاه‌هزارتومن", 500_000, 0),
        ("بالای نیم میلیون تومن", 5_000_000, 0),
        ("بالای ۱.۵ میلیون تومان", 15_000_000, 0),
        ("بالای ۱٫۵ میلیون تومان", 15_000_000, 0),
        ("بالای ۱/۵ میلیون تومان", 15_000_000, 0),
        ("بالای میلیون", 10_000_000, 0),
        # Rials and bare numbers: «۳۰۰ تومن» is 300 thousand
        ("بالای ۵ میلیون ریال", 5_000_000, 0),
        ("بالای ۵۰۰۰۰۰ ریال", 500_000, 0),
        ("به ریال بالای ۱۰ میلیون", 10_000_000, 0),
        ("بالای ۳۰۰ تومن", 3_000_000, 0),
        ("بالای ۳۰۰", 3_000_000, 0),
        ("بالای ۵۰۰۰ تومان", 50_000, 0),
    ],
)
def test_reads_amounts_in_rials(query: str, min_minor: int, max_minor: int) -> None:
    assert _read(query) == (min_minor, max_minor)


@pytest.mark.parametrize(
    "query",
    [
        "قهوه",
        "۳ تا قهوه",
        "دو تا پیتزا",
        "قاصدک 24",
        "زیر پل",
        "بالای شهر",
        "تا خونه",
        "نیم ساعت",
        "بالای ۲",  # thousands or millions: nobody can tell
        "سهم دوم",
        "",
    ],
)
def test_leaves_other_text_alone(query: str) -> None:
    assert _read(query) is None


@pytest.mark.parametrize(
    ("query", "rest"),
    [
        ("قهوه بالای ۲۰۰ هزار تومان", "قهوه"),
        ("خرید لباس بین ۵۰۰ هزار تا ۲ میلیون تومان", "خرید لباس"),
        ("طلا و سکه یک و نیم میلیون به بالا", "طلا و سکه"),
        ("بیشتر از پونصد هزار تومن خرج رستوران", "خرج رستوران"),
    ],
)
def test_says_which_words_it_used(query: str, rest: str) -> None:
    words = split_words(query)

    _, used = find_amounts(words.texts)

    assert words.without(used) == rest


@given(st.text(alphabet="ازتابینوهفتماهسلپیشخرگذدصیجکرلمو ۰۱۲۳۴۵۶۷۸۹0123.,/\u200c", max_size=40))
def test_never_raises_and_stays_an_int64(text: str) -> None:
    found, used = find_amounts(split_words(text).texts)

    assert (found is None) == (not used)
    if found:
        assert type(found.min_minor) is type(found.max_minor) is int
        assert 0 <= found.min_minor < 2**63
        assert 0 <= found.max_minor < 2**63
        assert found.min_minor or found.max_minor


@given(st.integers(min_value=1, max_value=999), st.sampled_from(["هزار", "میلیون"]))
def test_every_way_to_write_a_number_means_the_same(number: int, scale: str) -> None:
    persian = str(number).translate(str.maketrans("0123456789", "۰۱۲۳۴۵۶۷۸۹"))

    assert (
        _read(f"بالای {number} {scale} تومان")
        == _read(f"بالای {persian} {scale} تومان")
        == _read(f"بالای {persian}{scale}تومان")
        == (number * (10_000 if scale == "هزار" else 10_000_000), 0)
    )


@pytest.mark.parametrize(
    ("min_minor", "max_minor", "text"),
    [
        (2_000_000, 0, "بیشتر از ۲۰۰ هزار تومان"),
        (0, 10_000_000, "کمتر از ۱ میلیون تومان"),
        (5_000_000, 20_000_000, "از ۵۰۰ هزار تا ۲ میلیون تومان"),
        (3_500_000, 3_500_000, "۳۵۰ هزار تومان"),
        (23_500_000, 0, "بیشتر از ۲ میلیون و ۳۵۰ هزار تومان"),
        (50_000, 0, "بیشتر از ۵ هزار تومان"),
        (12_345, 0, "بیشتر از ۱۲٬۳۴۵ ریال"),
        (12_340, 0, "بیشتر از ۱٬۲۳۴ تومان"),
    ],
)
def test_describes_amounts_in_persian(min_minor: int, max_minor: int, text: str) -> None:
    assert describe_amounts(AmountRange(min_minor, max_minor)) == text

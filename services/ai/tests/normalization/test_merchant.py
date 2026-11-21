import pytest
from hypothesis import given
from hypothesis import strategies as st

from smartfinance_ai.normalization import merchant_key
from smartfinance_ai.normalization.merchant import MAX_KEY_LENGTH

ZWNJ = "‌"


@pytest.mark.parametrize(
    "variants",
    [
        # Spacing variants of Persian compounds
        ["فروشگاه‌های رفاه", "فروشگاه های رفاه", "فروشگاههای رفاه"],
        # Arabic vs Persian letters, digits, terminal ids
        ["كافه كتاب", "کافه کتاب", "کافه کتاب ترمینال ۱۲۳۴۵"],
        # Branch numbers in Persian or ASCII digits
        ["هایپراستار شعبه ۱۲", "هایپراستار شعبه 7", "هایپر استار"],
        # Card processor prefixes, case, punctuation
        ["SNAPP*TRIP", "snapp trip", "Snapp-Trip 0021"],
        # Web addresses
        ["www.digikala.com", "DIGIKALA.COM", "digikala"],
        # Generic business words
        ["شرکت اسنپ", "اسنپ", "فروشگاه اسنپ"],
    ],
)
def test_variants_of_one_merchant_share_a_key(variants: list[str]) -> None:
    keys = {merchant_key(v) for v in variants}
    assert len(keys) == 1, keys
    assert next(iter(keys)) != ""


@pytest.mark.parametrize(
    ("a", "b"),
    [
        ("اسنپ", "تپسی"),
        ("digikala", "snapp"),
        ("رفاه", "افق کوروش"),
    ],
)
def test_different_merchants_get_different_keys(a: str, b: str) -> None:
    assert merchant_key(a) != merchant_key(b)


def test_drops_code_like_tokens_but_keeps_brand_digits() -> None:
    assert merchant_key("POS T4521 Cafe") == merchant_key("cafe")
    assert merchant_key("7up") == "7up"


def test_generic_only_name_is_not_emptied() -> None:
    assert merchant_key("فروشگاه") == "فروشگاه"


def test_only_identifiers_gives_empty_key() -> None:
    assert merchant_key("ترمینال 123456") == ""
    assert merchant_key("   ") == ""


def test_key_is_bounded() -> None:
    assert len(merchant_key("الف" * 100)) == MAX_KEY_LENGTH


@given(st.text(max_size=80))
def test_key_is_stable_under_renormalization(text: str) -> None:
    key = merchant_key(text)
    assert merchant_key(key) == key or key == ""
    assert " " not in key
    assert ZWNJ not in key
    assert len(key) <= MAX_KEY_LENGTH

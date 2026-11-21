import pytest
from hypothesis import given
from hypothesis import strategies as st

from smartfinance_ai.normalization import normalize_digits, normalize_text

ZWNJ = "‌"


@pytest.mark.parametrize(
    ("raw", "expected"),
    [
        ("علي", "علی"),  # Arabic yeh
        ("كتاب", "کتاب"),  # Arabic kaf
        ("موسى", "موسی"),  # alef maksura
        ("خانۀ", "خانه"),  # heh with yeh above
        ("أحمد", "احمد"),  # alef with hamza
        ("ﻓﺮﻭﺷﮕﺎﻩ", "فروشگاه"),  # presentation forms
        ("ＳＮＡＰＰ", "SNAPP"),  # full-width Latin
        ("مـــــحمد", "محمد"),  # tatweel
        ("مُحَمَّد", "محمد"),  # harakat
        ("‏رفاه‎", "رفاه"),  # RLM / LRM
        ("  اسنپ \t  فود \n", "اسنپ فود"),
    ],
)
def test_folds_meaningless_variation(raw: str, expected: str) -> None:
    assert normalize_text(raw) == expected


def test_converts_persian_and_arabic_digits() -> None:
    assert normalize_digits("۱۲۳۴۵۶۷۸۹۰") == "1234567890"
    assert normalize_digits("١٢٣") == "123"
    assert normalize_digits("۱٬۲۵۰٫۵") == "1,250.5"


def test_keeps_zwnj_between_letters_only() -> None:
    assert normalize_text(f"فروشگاه{ZWNJ}ها") == f"فروشگاه{ZWNJ}ها"
    assert normalize_text(f"فروشگاه{ZWNJ}{ZWNJ}ها") == f"فروشگاه{ZWNJ}ها"
    assert normalize_text(f"{ZWNJ}رفاه {ZWNJ}") == "رفاه"


_PERSIANISH = st.text(
    alphabet=st.sampled_from(
        [
            *"ابپتثجچحخدذرزژسشصضطظعغفقکگلمنوهیيكىةۀأإآءؤ۰۱۲۳٤٥ ",
            *(ZWNJ, "\u200f", "\u0640", "\u064e", "a", "B", "1", "*", "-", "."),
        ]
    ),
    max_size=40,
)


@given(_PERSIANISH)
def test_normalize_text_is_idempotent(text: str) -> None:
    once = normalize_text(text)
    assert normalize_text(once) == once


@given(st.text(max_size=60))
def test_normalize_text_never_crashes_and_has_no_edge_space(text: str) -> None:
    result = normalize_text(text)
    assert result == result.strip()
    assert "  " not in result

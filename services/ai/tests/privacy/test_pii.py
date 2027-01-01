import re
import time

import pytest
from hypothesis import given
from hypothesis import strategies as st

from smartfinance_ai.normalization import normalize_digits
from smartfinance_ai.privacy import PiiKind, redact, strip_placeholders
from smartfinance_ai.privacy.pii import MIN_DIGIT_RUN


def _luhn_complete(prefix15: str) -> str:
    """Append the check digit that makes a 16-digit Luhn-valid number."""
    for check in "0123456789":
        number = prefix15 + check
        total = 0
        for i, ch in enumerate(reversed(number)):
            d = int(ch)
            if i % 2 == 1:
                d = d * 2 - 9 if d > 4 else d * 2
            total += d
        if total % 10 == 0:
            return number
    raise AssertionError("unreachable")


def _iban(bban24: str) -> str:
    """Build a checksum-valid Iranian IBAN for a 22-digit BBAN (fake test data)."""
    rearranged = bban24[2:] + "1827" + "00"  # I=18, R=27
    check = 98 - int(rearranged) % 97
    return f"IR{check:02d}{bban24[2:]}"


CARD = _luhn_complete("603799123456789")
PERSIAN = str.maketrans("0123456789", "۰۱۲۳۴۵۶۷۸۹")


@pytest.mark.parametrize(
    "card",
    [
        CARD,
        " ".join(CARD[i : i + 4] for i in range(0, 16, 4)),
        "-".join(CARD[i : i + 4] for i in range(0, 16, 4)),
        CARD.translate(PERSIAN),
    ],
)
def test_redacts_card_numbers_in_any_format(card: str) -> None:
    result = redact(f"انتقال به {card} موفق")

    assert result.text == "انتقال به <CARD> موفق"
    assert [f.kind for f in result.findings] == [PiiKind.CARD_NUMBER]


def test_sixteen_digits_failing_luhn_are_still_redacted() -> None:
    not_a_card = CARD[:-1] + str((int(CARD[-1]) + 1) % 10)

    result = redact(not_a_card)

    assert result.text == "<NUM>"
    assert result.findings[0].kind is PiiKind.DIGIT_RUN


def test_redacts_iban_with_or_without_spaces() -> None:
    iban = _iban("00" + "0170000000" + "123456789012")
    spaced = " ".join(iban[i : i + 4] for i in range(0, len(iban), 4))

    assert redact(f"شبا {iban}").text == "شبا <IBAN>"
    assert redact(f"شبا {spaced.lower()}").text == "شبا <IBAN>"


@pytest.mark.parametrize("phone", ["09121234567", "+989121234567", "00989121234567", "9121234567"])
def test_redacts_iranian_mobile_numbers(phone: str) -> None:
    result = redact(f"تماس {phone}")

    assert result.text == "تماس <PHONE>"


def test_email_does_not_shield_neighbouring_digits() -> None:
    assert redact("000000 0@0.ir").text == "<NUM> <EMAIL>"


def test_redacts_email() -> None:
    assert redact("support@shop.example.ir").text == "<EMAIL>"


def test_separator_tricks_do_not_bypass_the_gate() -> None:
    assert redact("6037--9912..3456 - 7890 1").text == "<NUM>"


def test_redacts_long_digit_runs_like_account_numbers() -> None:
    assert redact("حساب 0123456789").text == "حساب <NUM>"
    assert redact("ترمینال ۱۲۳۴۵۶۷۸").text == "ترمینال <NUM>"


@pytest.mark.parametrize(
    "merchant",
    ["اسنپ", "7up", "Cafe 21", "هایپراستار شعبه ۱۲", "SNAPP*TRIP", "فروشگاه 12345"],
)
def test_ordinary_merchant_text_is_untouched(merchant: str) -> None:
    result = redact(merchant)

    assert result.clean
    assert result.text == normalize_digits(merchant)


def test_multiple_findings_are_counted() -> None:
    result = redact(f"{CARD} و 09121234567 و {CARD}")

    assert result.text == "<CARD> و <PHONE> و <CARD>"
    assert result.counts() == {PiiKind.CARD_NUMBER: 2, PiiKind.PHONE: 1}


def test_findings_never_contain_the_value() -> None:
    result = redact(CARD)

    assert CARD not in repr(result.findings)


_LONG_RUN = re.compile(rf"\d{{{MIN_DIGIT_RUN},}}")


@given(st.text(alphabet=st.sampled_from(list("0123456789۰۱۲۳ -+IRab@.اسنپ")), max_size=60))
def test_output_never_contains_a_long_digit_run(text: str) -> None:
    out = normalize_digits(redact(text).text)

    assert not _LONG_RUN.search(re.sub(r"[ .\-]", "", out))


@given(st.text(max_size=60))
def test_redaction_is_idempotent(text: str) -> None:
    once = redact(text).text
    assert redact(once).text == once


def test_strip_placeholders() -> None:
    assert strip_placeholders("کافه <CARD> لمیز <NUM>") == "کافه لمیز"
    assert strip_placeholders("کافه [redacted] لمیز") == "کافه لمیز"
    assert strip_placeholders("Card Shop") == "Card Shop"


def test_redaction_time_grows_linearly_with_input() -> None:
    # Was quadratic: 40,000 word characters took ~6 s in the e-mail pattern.
    started = time.monotonic()
    redact("ا" * 1_000_000)
    assert time.monotonic() - started < 1.0


def test_email_inside_longer_text_is_still_found() -> None:
    assert redact("پرداخت به ali.r+x@mail.example.com بابت خرید").text == (
        "پرداخت به <EMAIL> بابت خرید"
    )

"""Masking of log lines and error reports (001/T082).

``testdata/pii-redaction-vectors.json`` is shared with core-api, so both services mask the
same values the same way. Every number in here is invented.
"""

import json
import re
import time
from pathlib import Path

import pytest
from hypothesis import given
from hypothesis import strategies as st

from smartfinance_ai.normalization import normalize_digits
from smartfinance_ai.privacy import luhn_valid, mask, mask_fields

_VECTORS = json.loads(
    (Path(__file__).parents[4] / "testdata" / "pii-redaction-vectors.json").read_text("utf-8")
)["cases"]

_SEPARATORS = st.sampled_from(["", "", " ", "-", ".", " - "])


def _with_check_digit(payload: str) -> str:
    return next(payload + str(d) for d in range(10) if luhn_valid(payload + str(d)))


cards = st.text("0123456789", min_size=15, max_size=15).map(_with_check_digit)
# Text that cannot itself hold the digits a test looks for.
wordy = st.text(st.characters(exclude_categories=["Nd", "Cs"]))


def _joined(text: str) -> str:
    """``text`` as a reader sees its numbers: ASCII digits, grouping removed."""
    return re.sub(r"(?<=\d)[ .\-]+(?=\d)", "", normalize_digits(text))


@pytest.mark.parametrize("case", _VECTORS, ids=[c["id"] for c in _VECTORS])
def test_shared_vectors(case: dict[str, str]) -> None:
    assert mask(case["input"]) == case["expected"]


@given(before=st.text(), after=st.text(), card=cards, separators=st.lists(_SEPARATORS, min_size=15))
def test_no_card_number_survives(before: str, after: str, card: str, separators: list[str]) -> None:
    """Wherever it stands, also next to other digits, and however it is grouped."""
    written = "".join(d + s for d, s in zip(card, [*separators[:15], ""], strict=True))

    assert card not in _joined(mask(before + written + after))


@given(before=wordy, after=wordy, digits=st.text("0123456789", min_size=24, max_size=24))
def test_no_iban_survives(before: str, after: str, digits: str) -> None:
    masked = mask(f"{before} IR{digits} {after}")

    assert digits[:20] not in _joined(masked)


@given(
    before=wordy,
    after=wordy,
    prefix=st.sampled_from(["0", "+98", "0098"]),
    subscriber=st.text("0123456789", min_size=9, max_size=9),
    gap=st.sampled_from(["", " ", "-"]),
)
def test_no_mobile_number_survives(
    before: str, after: str, prefix: str, subscriber: str, gap: str
) -> None:
    number = f"{prefix}{gap}9{subscriber[:2]}{gap}{subscriber[2:5]}{gap}{subscriber[5:]}"

    assert f"9{subscriber}" not in _joined(mask(f"{before} {number} {after}"))


@given(st.text())
def test_masking_twice_changes_nothing(text: str) -> None:
    assert mask(mask(text)) == mask(text)


@pytest.mark.parametrize(
    "text",
    [
        "019377a5-1234-7123-8456-123456789012",
        # All decimal, and digits 2 to 17 happen to pass the Luhn check.
        "event 01937712-1234-7123-8456-123456789012 handled",
        "4bf92f3577b34da6a3ce929d0e0e4736",
        "1bf92f3577b34da6a3ce929d1e1e4736",  # an id, not a Bitcoin address
        "took 12.5 ms at 2026-12-27T10:04:05.123Z",
        "amount 1250000000 IRR",
    ],
)
def test_ids_times_and_amounts_stay_readable(text: str) -> None:
    assert mask(text) == text


def test_card_next_to_another_number() -> None:
    assert _joined(mask("row 12 6037991122334455 34")).count("603799") == 0
    # Two cards that share no separator other than a space.
    masked = mask("6037 9911 2233 4455 6219 8610 0000 1239")
    assert "6037" not in masked
    assert "6219" not in masked
    assert masked.endswith("1239")


@pytest.mark.parametrize(
    "unit",
    ["7", "1 ", "IR", "IR 1", "eyJ-", "eyJaaaaaa.", "bc1q", "0912-", "x://a", "Bearer ", "3A"],
)
def test_crafted_text_takes_linear_time(unit: str) -> None:
    started = time.perf_counter()

    mask(unit * (200_000 // len(unit)))

    assert time.perf_counter() - started < 5


@pytest.mark.parametrize(
    "secret",
    [
        "0x52908400098527886E0F7030069857D2E4169EE7",
        "bc1qw508d6qejxtdg4y5r3zarvary0c5xw7kv8f3t4",
        "1BvBMSEYstWetqTFn5Au4m4GFg7xJaNVN2",
        "TNPeeaaTK7K93GdchkKyQVs5qnxLpmETPF",
    ],
)
def test_crypto_addresses_are_removed(secret: str) -> None:
    masked = mask(f"sync of {secret} failed")

    assert secret not in masked
    assert masked.startswith("sync of ")
    assert masked.endswith(" failed")


@pytest.mark.parametrize(
    ("text", "secret"),
    [
        ("authorization: Bearer abc.def-123", "abc.def-123"),
        ("token eyJhbGciOi.eyJzdWIiOi.c2lnbmF0dXJl expired", "eyJzdWIiOi"),
        ("cannot reach postgresql://sf_ai_app:hunter2@db:5432/x", "hunter2"),
        ("cannot reach amqp://guest:pa:ss@broker:5672/", "pa:ss"),
        ("bad dsn https://0123abcd@errors.example.org/7", "0123abcd"),
    ],
)
def test_credentials_are_removed(text: str, secret: str) -> None:
    assert secret not in mask(text)


def test_fields_are_masked_at_any_depth() -> None:
    masked = mask_fields(
        {
            "items": 3,
            "ok": True,
            "ratio": 0.5,
            "nothing": None,
            "note": "card 6037991122334455",
            "nested": {"list": ["09123456789", 7], "pair": ("IR120560081680001234567890", 1)},
        }
    )

    assert masked == {
        "items": 3,
        "ok": True,
        "ratio": 0.5,
        "nothing": None,
        "note": "card ****-****-****-4455",
        "nested": {"list": ["*********89", 7], "pair": ["IR********************7890", 1]},
    }


@pytest.mark.parametrize(
    "key", ["Authorization", "cookie", "api_key", "request_body", "merchant_text", "transcript"]
)
def test_content_and_credentials_are_dropped_by_name(key: str) -> None:
    """Whatever they hold: FR-055 wants them absent, not masked."""
    assert mask_fields({key: "کافه لمیز", "deep": {key: {"a": 1}}}) == {
        key: "[REDACTED]",
        "deep": {key: "[REDACTED]"},
    }


def test_objects_become_masked_text_and_bytes_only_a_size() -> None:
    masked = mask_fields({"path": Path("/tmp/09123456789"), "audio": b"\x01\x02\x03"})  # noqa: S108

    assert masked == {"path": "/tmp/*********89", "audio": "<3 bytes>"}  # noqa: S108

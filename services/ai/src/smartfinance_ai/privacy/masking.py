"""Masking for what operators read: log lines and error reports (001 FR-054 to FR-056).

``redact`` (pii.py) prepares merchant text for a model and takes every long number with
it. Here amounts, dates, and ids must stay readable, so only what is certainly a card
number, an IBAN, or a mobile number is masked, and its last digits stay for support work.
core-api masks its logs by the same rules; ``testdata/pii-redaction-vectors.json`` is what
both are tested against.

Crypto addresses and credentials have no business in a log even masked, and neither has
the content of a request. They go completely: the first two by their shape, content by
the name of its field.
"""

import re
from collections.abc import Mapping
from typing import Any

from smartfinance_ai.normalization import normalize_digits
from smartfinance_ai.privacy.pii import SEPARATORS, luhn_valid

CARD_DIGITS = 16
IBAN_DIGITS = 24
VISIBLE_DIGITS = 4  # of a card or an IBAN
VISIBLE_MOBILE_DIGITS = 2

REDACTED = "[REDACTED]"
_ADDRESS = "[REDACTED_CRYPTO_ADDRESS]"
_TOKEN = "[REDACTED_TOKEN]"  # noqa: S105 - the placeholder, not a token

# Dropped whatever they hold, at any depth. The first group is core-api's list.
_SENSITIVE_FIELDS = frozenset(
    {
        "authorization", "cookie", "set-cookie", "password", "passcode", "pin", "secret",
        "token", "access_token", "refresh_token", "otp", "otp_code", "body", "request_body",
        "response_body", "raw_sms", "raw_body", "sms_body", "address", "wallet_address",
        "crypto_address",
    }
    | {"api_key", "dsn", "merchant_text", "messages", "prompt", "query", "transcript"}
)  # fmt: skip

# Ids are what logs are searched by. One made of decimal digits only can look like a card.
_UUID = re.compile(r"(\b[0-9a-f]{8}-(?:[0-9a-f]{4}-){3}[0-9a-f]{12}\b)", re.IGNORECASE)

_IBAN = re.compile(rf"(?<![A-Za-z0-9])IR(?:{SEPARATORS}\d){{{IBAN_DIGITS}}}(?!\d)", re.IGNORECASE)
_MOBILE = re.compile(r"(?:\+98|(?<!\d)0098|(?<!\d)0)[ .\-]?9(?:[ .\-]?\d){9}(?!\d)")
_LONG_NUMBER = re.compile(rf"\d(?:{SEPARATORS}\d){{{CARD_DIGITS - 1},}}")

_SECRETS: tuple[tuple[re.Pattern[str], str], ...] = (
    (re.compile(r"\bBearer\s+[A-Za-z0-9\-._~+/]+=*", re.IGNORECASE), _TOKEN),
    # Not \b: "eyJ-eyJ-..." would be scanned to its end from every "eyJ" (quadratic).
    (re.compile(r"(?<![\w-])eyJ[\w-]{6,}\.[\w-]{6,}\.[\w-]{6,}"), _TOKEN),
    (re.compile(r"(?<=://)[^/\s]*(?=@)"), REDACTED),  # user:password of a connection URL
    (re.compile(r"\b0x[0-9a-f]{40}\b", re.IGNORECASE), _ADDRESS),
    (re.compile(r"\bbc1[ac-hj-np-z02-9]{25,87}\b"), _ADDRESS),
    (re.compile(r"\bT[1-9A-HJ-NP-Za-km-z]{33}\b"), _ADDRESS),
    # A letter past F, or every ninth hex id would do.
    (re.compile(r"\b(?=[1-9A-Fa-f]*[G-Zg-z])[13][1-9A-HJ-NP-Za-km-z]{25,34}\b"), _ADDRESS),
)


def _digits(text: str) -> str:
    return "".join(ch for ch in text if ch.isdecimal())


def _mask_iban(match: re.Match[str]) -> str:
    digits = _digits(match.group())
    return "IR" + "*" * (IBAN_DIGITS - VISIBLE_DIGITS) + digits[-VISIBLE_DIGITS:]


def _mask_mobile(match: re.Match[str]) -> str:
    digits = _digits(match.group())
    plus = "+" if match.group().startswith("+") else ""
    hidden = len(digits) - VISIBLE_MOBILE_DIGITS
    return plus + "*" * hidden + digits[-VISIBLE_MOBILE_DIGITS:]


def _mask_cards(match: re.Match[str]) -> str:
    """Hide the first 12 digits of every 16 in a row that pass the card check.

    A card can stand next to other numbers ("2 items 12 6037 9911 ..."), so where it starts
    is not known. Trying every start leaves no arrangement in which one gets through.
    """
    run = match.group()
    at = [i for i, ch in enumerate(run) if ch.isdecimal()]
    digits = _digits(run)
    hidden: set[int] = set()
    for start in range(len(digits) - CARD_DIGITS + 1):
        if luhn_valid(digits[start : start + CARD_DIGITS]):
            hidden.update(at[start : start + CARD_DIGITS - VISIBLE_DIGITS])
    if hidden and len(digits) == CARD_DIGITS:
        return "****-****-****-" + digits[-VISIBLE_DIGITS:]
    return "".join("*" if i in hidden else ch for i, ch in enumerate(run))


def _mask_part(text: str) -> str:
    for pattern, placeholder in _SECRETS:
        text = pattern.sub(placeholder, text)
    # Cards last: an IBAN or a mobile number can hold digits that pass as a card.
    text = _IBAN.sub(_mask_iban, text)
    text = _MOBILE.sub(_mask_mobile, text)
    return _LONG_NUMBER.sub(_mask_cards, text)


def mask(text: str) -> str:
    """``text`` with personal numbers masked and secrets removed.

    Persian and Arabic-Indic digits are recognized; a masked text has its digits in ASCII.
    A text with nothing to mask comes back exactly as it was.
    """
    normalized = normalize_digits(text)
    parts = _UUID.split(normalized)  # the ids are at the odd places
    parts[::2] = [_mask_part(part) for part in parts[::2]]
    masked = "".join(parts)
    return text if masked == normalized else masked


def _mask_value(value: object) -> Any:
    if value is None or isinstance(value, bool | int | float):
        return value
    if isinstance(value, bytes | bytearray | memoryview):
        return f"<{len(value)} bytes>"
    if isinstance(value, Mapping):
        return mask_fields(value)
    if isinstance(value, list | tuple | set | frozenset):
        return [_mask_value(item) for item in value]
    return mask(str(value))


def mask_fields(fields: Mapping[Any, object]) -> dict[str, Any]:
    """Structured fields made safe to write, at any depth. The result is plain JSON."""
    return {
        str(name): REDACTED
        if str(name).strip().lower() in _SENSITIVE_FIELDS
        else _mask_value(value)
        for name, value in fields.items()
    }

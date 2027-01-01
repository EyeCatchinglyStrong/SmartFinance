"""The placeholders a masked skeleton may hold, in one spelling.

Three spellings of one vocabulary are around: the device and the shared vectors write
``<AMT>``, the spec writes ``[مبلغ]``, and core's gate allows ``{amount}``. Everything past the
gate works with the names below.
"""

import re

from smartfinance_ai.normalization import normalize_text

AMOUNT = "<AMOUNT>"
BALANCE = "<BALANCE>"
FEE = "<FEE>"
CARD = "<CARD>"
ACCOUNT = "<ACCOUNT>"
IBAN = "<IBAN>"
PHONE = "<PHONE>"
DATE = "<DATE>"
TIME = "<TIME>"
NUM = "<NUM>"  # a number the device could not tell the meaning of
NAME = "<NAME>"
MERCHANT = "<MERCHANT>"
TEXT = "<TEXT>"

PLACEHOLDERS = frozenset(
    {AMOUNT, BALANCE, FEE, CARD, ACCOUNT, IBAN, PHONE, DATE, TIME, NUM, NAME, MERCHANT, TEXT}
)

_OTHER_SPELLINGS = {
    "<AMT>": AMOUNT,
    "[مبلغ]": AMOUNT,
    "{amount}": AMOUNT,
    "[مانده]": BALANCE,
    "{balance}": BALANCE,
    "[کارت]": CARD,
    "{card}": CARD,
    "{account}": ACCOUNT,
    "[تاریخ]": DATE,
    "{date}": DATE,
    "[ساعت]": TIME,
    "{time}": TIME,
    "[کد]": NUM,
    "[نام]": NAME,
    "{merchant}": MERCHANT,
    "{bank}": TEXT,
    "[متن]": TEXT,
}

_BRACKETED = re.compile(r"<[^<>\[\]{}]*>|\[[^<>\[\]{}]*\]|\{[^<>\[\]{}]*\}")
_BRACKET = re.compile(r"[<>\[\]{}]")


class UnknownPlaceholderError(ValueError):
    """Something in brackets that is no placeholder. It may well be a value."""


def canonical(text: str) -> str:
    """``text`` with its placeholders in the spelling of this module, and otherwise unchanged."""

    def spelled(match: re.Match[str]) -> str:
        written = match.group()
        if written in PLACEHOLDERS:
            return written
        known = _OTHER_SPELLINGS.get(normalize_text(written))
        if known is None:
            raise UnknownPlaceholderError
        return known

    result = _BRACKETED.sub(spelled, text)
    if _BRACKET.search(_BRACKETED.sub("", result)):
        raise UnknownPlaceholderError
    return result

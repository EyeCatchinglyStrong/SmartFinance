"""Merchant keys.

A merchant key is a compact, lossy identifier for "which merchant is this". It is
built from normalized text by dropping what differs between transactions of the
same merchant: terminal and branch numbers, generic words ("store", "company"),
web prefixes and TLDs, punctuation, case, and all spacing.

Spacing is dropped entirely (not collapsed) because Persian writers vary between a
space, a ZWNJ, and nothing at all in compound words ("فروشگاه ها", "فروشگاه‌ها",
"فروشگاهها"). The cost is that two different merchants whose names only differ in
spacing would collide; that is rare and the feedback loop corrects it.
"""

import re
from typing import NewType

from smartfinance_ai.normalization.text import ZWNJ, normalize_text

MerchantKey = NewType("MerchantKey", str)

MAX_KEY_LENGTH = 64

# Generic words that describe the kind of business, not which business it is.
_GENERIC_WORDS = frozenset(
    {
        # Persian
        "فروشگاه",
        "شرکت",
        "پذیرنده",
        "موسسه",
        "خرید",
        "از",
        "پرداخت",
        "اینترنتی",
        # Latin
        "store",
        "shop",
        "co",
        "company",
        "ltd",
        "inc",
        "llc",
        "pos",
    }
)

# Words that introduce an identifier; the word and the identifier after it are dropped.
_ID_INTRODUCERS = frozenset(
    {"شعبه", "پایانه", "ترمینال", "کد", "شماره", "branch", "terminal", "term", "tid"}
)

# Persian plural / ezafe endings, longest first.
_PLURAL_SUFFIXES = ("هایی", "های", "ها", "ی")

_URL_PREFIX = re.compile(r"^(?:https?://)?(?:www\.)?", re.IGNORECASE)
_TLD = re.compile(r"\.(?:com|ir|net|org|co|app|shop)\b", re.IGNORECASE)
# Anything that is not a letter or digit separates tokens (ZWNJ joins).
_SEPARATORS = re.compile(rf"[^\w{ZWNJ}]+")
_HAS_LETTER = re.compile(r"[^\W\d_]")


def _is_identifier(token: str) -> bool:
    """Numbers and code-like tokens (``12``, ``t4521``, ``a1b2c3``).

    A token with digits is a code when digits are at least as many as letters.
    Using a ratio (not a fixed digit count) keeps the rule stable when kept tokens
    are concatenated into the key, so ``merchant_key`` is idempotent.
    """
    digits = sum(ch.isdigit() for ch in token)
    if digits == 0:
        return False
    letters = len(_HAS_LETTER.findall(token))
    return digits >= letters or len(token) <= 2


def _is_generic(token: str) -> bool:
    """Generic word, including Persian plural/ezafe forms (فروشگاه‌های → فروشگاه)."""
    if token in _GENERIC_WORDS:
        return True
    return any(
        token.endswith(suffix) and token[: -len(suffix)] in _GENERIC_WORDS
        for suffix in _PLURAL_SUFFIXES
    )


def _tokens(text: str) -> list[str]:
    text = _URL_PREFIX.sub("", text)
    text = _TLD.sub(" ", text)
    return [t.replace(ZWNJ, "") for t in _SEPARATORS.split(text.casefold()) if t]


def merchant_key(text: str) -> MerchantKey:
    """Map merchant text to its key. Returns an empty key when nothing is left."""
    tokens = _tokens(normalize_text(text))

    kept: list[str] = []
    previous_dropped_generic = False
    skip_identifier = False
    for token in tokens:
        if skip_identifier:
            skip_identifier = False
            if _is_identifier(token):
                continue
        # A plural suffix written as its own word after a generic word: "فروشگاه های"
        if previous_dropped_generic and token in _PLURAL_SUFFIXES:
            continue
        previous_dropped_generic = False
        if token in _ID_INTRODUCERS:
            skip_identifier = True
            continue
        if _is_generic(token):
            previous_dropped_generic = True
            continue
        if _is_identifier(token):
            continue
        kept.append(token)

    # Text made only of generic words ("فروشگاه") is still a merchant name.
    if not kept:
        kept = [t for t in tokens if not _is_identifier(t) and t not in _ID_INTRODUCERS]

    return MerchantKey("".join(kept)[:MAX_KEY_LENGTH])

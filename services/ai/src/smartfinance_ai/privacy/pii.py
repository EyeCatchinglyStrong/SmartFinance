"""Detect and redact identifying data in merchant text.

Detected kinds: card numbers, Iranian IBANs (شبا), phone numbers, e-mail addresses,
and any run of six or more digits (account numbers, national ids, terminal ids).
Person names cannot be detected reliably with patterns; they are the device
scrubber's and the consent preview's job (architecture §16.1).

Detectors run one after another, each on the output of the previous one. A match
that one detector claims can therefore never hide digits from a later, broader
detector. That is the property tested by ``test_output_never_contains_a_long_digit_run``.

A ``Finding`` records only the kind, never the matched value, so findings are safe
to log and count.
"""

import re
from collections import Counter
from collections.abc import Callable
from dataclasses import dataclass
from enum import StrEnum

from smartfinance_ai.normalization import normalize_digits

MIN_DIGIT_RUN = 6


class PiiKind(StrEnum):
    EMAIL = "email"
    IBAN = "iban"
    CARD_NUMBER = "card_number"
    PHONE = "phone"
    DIGIT_RUN = "digit_run"
    # Known to the gate only. ``redact`` never sees a text that holds one.
    ACCOUNT_NUMBER = "account_number"
    PERSON_NAME = "person_name"


PLACEHOLDERS: dict[PiiKind, str] = {
    PiiKind.EMAIL: "<EMAIL>",
    PiiKind.IBAN: "<IBAN>",
    PiiKind.CARD_NUMBER: "<CARD>",
    PiiKind.PHONE: "<PHONE>",
    PiiKind.DIGIT_RUN: "<NUM>",
}


@dataclass(frozen=True, slots=True)
class Finding:
    kind: PiiKind


@dataclass(frozen=True, slots=True)
class Redaction:
    text: str
    findings: tuple[Finding, ...]

    @property
    def clean(self) -> bool:
        return not self.findings

    def counts(self) -> dict[PiiKind, int]:
        """Findings per kind, for metrics (``pii_gate_hits_total{kind}``)."""
        return dict(Counter(f.kind for f in self.findings))


# Digits may be grouped by spaces, dashes, or dots ("6037 9912 ...", "6037--9912").
# Any run of separators is allowed so formatting cannot be used to slip past the gate.
# The class is disjoint from \d, so the patterns cannot backtrack catastrophically.
_SEPARATOR_CHARS = " .-"
SEPARATORS = r"[ .\-]*"
# Starts only at a token boundary and never gives back what it consumed: without
# both, a long run of word characters is scanned once per start position (quadratic).
EMAIL = re.compile(r"(?<![\w.+-])[\w.+-]++@[\w-]+(?:\.[\w-]+)+")
_IBAN = re.compile(rf"\bIR{SEPARATORS}(?:\d{SEPARATORS}){{23}}\d\b", re.IGNORECASE)
_CARD = re.compile(rf"(?<!\d)(?:\d{SEPARATORS}){{15}}\d(?!\d)")
_PHONE = re.compile(r"(?<!\d)(?:\+98|0098|0)?9\d{9}(?!\d)")
_DIGIT_RUN = re.compile(rf"(?<!\d)\d(?:{SEPARATORS}\d){{{MIN_DIGIT_RUN - 1},}}(?!\d)")


def luhn_valid(digits: str) -> bool:
    """The check digit of a card number is right."""
    total = 0
    for i, ch in enumerate(reversed(digits)):
        d = int(ch)
        if i % 2 == 1:
            d = d * 2 - 9 if d > 4 else d * 2
        total += d
    return total % 10 == 0


def _touches_more_digits(match: re.Match[str]) -> bool:
    """True if more digits continue the match on either side across separators."""
    before = match.string[: match.start()].rstrip(_SEPARATOR_CHARS)
    after = match.string[match.end() :].lstrip(_SEPARATOR_CHARS)
    return bool(before and before[-1].isdigit()) or bool(after and after[0].isdigit())


def _classify_card(match: re.Match[str]) -> PiiKind | None:
    if _touches_more_digits(match):
        return None  # part of a longer number; DIGIT_RUN takes it whole
    digits = "".join(ch for ch in match.group() if ch.isdigit())
    return PiiKind.CARD_NUMBER if luhn_valid(digits) else PiiKind.DIGIT_RUN


# (pattern, classifier). The classifier returns the kind to redact as, or None to
# leave the match for a later detector. Order matters: specific before generic.
_Classifier = Callable[[re.Match[str]], PiiKind | None]
_DETECTORS: tuple[tuple[re.Pattern[str], _Classifier], ...] = (
    (EMAIL, lambda _: PiiKind.EMAIL),
    (_IBAN, lambda _: PiiKind.IBAN),
    (_CARD, _classify_card),
    (_PHONE, lambda _: PiiKind.PHONE),
    (_DIGIT_RUN, lambda _: PiiKind.DIGIT_RUN),
)


# What the scrubbers before this service leave behind (``testdata/scrubber-vectors.json``).
SCRUBBER_MASK = "[redacted]"
_MASK = re.compile("|".join(re.escape(p) for p in (SCRUBBER_MASK, *PLACEHOLDERS.values())))


def strip_placeholders(text: str) -> str:
    """Remove the scrubbers' mask and our placeholders, e.g. before building a merchant key,
    so that "[redacted]" never becomes part of a merchant's identity."""
    return " ".join(_MASK.sub(" ", text).split())


def holds_a_mask(text: str) -> bool:
    """Something personal stood in ``text``, and nobody here knows what."""
    return _MASK.search(text) is not None


def redact(text: str) -> Redaction:
    """Replace identifying data in ``text`` with typed placeholders.

    Persian and Arabic-Indic digits are detected too; the returned text has all
    digits in ASCII form.
    """
    out = normalize_digits(text)
    findings: list[Finding] = []

    for pattern, classify in _DETECTORS:

        def substitute(match: re.Match[str], classify: _Classifier = classify) -> str:
            kind = classify(match)
            if kind is None:
                return match.group()
            findings.append(Finding(kind))
            return PLACEHOLDERS[kind]

        out = pattern.sub(substitute, out)

    return Redaction(out, tuple(findings))

"""Masked SMS skeletons: tokens, clustering, and synthetic instantiation.

A skeleton is a bank message with every value replaced by a typed placeholder, built
on the device and sent only with per-sample consent::

    برداشت <AMOUNT> ریال از کارت <CARD4> در <DATE> <TIME> مانده <BALANCE>

It holds the *structure* of a format and none of its values (INV-1). A template
pattern has to work on real messages, so validating one against skeletons needs
values back: ``instantiate`` fills placeholders with synthetic ones, chosen so a test
can tell which value a capture group picked up.
"""

import re
from collections import Counter
from collections.abc import Mapping, Sequence
from dataclasses import dataclass, field
from difflib import SequenceMatcher

_PLACEHOLDER = re.compile(r"<[A-Z0-9_]+>")
_TOKEN = re.compile(r"<[A-Z0-9_]+>|[^\s<]+|<")

# Each value is distinct, so a group capturing the wrong field fails validation.
SYNTHETIC_VALUES: Mapping[str, str] = {
    "<AMOUNT>": "1,250,000",
    "<BALANCE>": "9,876,000",
    "<CARD4>": "4821",
    "<ACCOUNT4>": "7730",
    "<DATE>": "1405/08/12",
    "<TIME>": "14:37",
    "<MERCHANT>": "فروشگاه نمونه",
    "<NAME>": "نام نمونه",
    "<NUM>": "5529107",
}
FALLBACK_VALUE = "نمونه"

# (capture group, or None to match without capturing; what the value looks like).
# Digit classes spell out Persian digits: \\d covers them in Python but not in RE2.
_PLACEHOLDER_PATTERNS: Mapping[str, tuple[str | None, str]] = {
    "<AMOUNT>": ("amount", r"[\d۰-۹,]+"),
    "<BALANCE>": ("balance", r"[\d۰-۹,]+"),
    "<CARD4>": ("card_last4", r"[\d۰-۹]{4}"),
    "<ACCOUNT4>": ("account_last4", r"[\d۰-۹]{4}"),
    "<DATE>": ("date", r"[\d۰-۹/]+"),
    "<TIME>": ("time", r"[\d۰-۹:]+"),
    "<MERCHANT>": ("merchant", r".+?"),
    "<NAME>": (None, r".+?"),
    "<NUM>": (None, r"[\d۰-۹]+"),
}
_DEBIT_WORDS = frozenset({"برداشت", "خرید", "پرداخت", "کسر"})
_CREDIT_WORDS = frozenset({"واریز", "بازگشت", "برگشت", "دریافت"})


@dataclass(frozen=True, slots=True)
class BuiltPattern:
    pattern: str
    # Filled when a word in the message tells the direction, e.g. {"واریز": "credit"}.
    direction_map: Mapping[str, str] = field(default_factory=dict)


def has_values(skeleton: str) -> bool:
    """True if digits remain outside placeholders (some names hold one: ``<CARD4>``)."""
    return any(ch.isdigit() for ch in _PLACEHOLDER.sub("", skeleton))


def tokens(skeleton: str) -> list[str]:
    return _TOKEN.findall(skeleton)


def similarity(a: Sequence[str], b: Sequence[str]) -> float:
    return SequenceMatcher(None, a, b, autojunk=False).ratio()


def cluster(skeletons: Sequence[str], threshold: float = 0.8) -> list[list[str]]:
    """Greedy leader clustering: a skeleton joins the first cluster it is close to.

    Linear in clusters per skeleton, and one sender only has a handful of formats.
    Results are stable for a given input order, so a cluster keeps its leader (and
    so its identity) as more samples arrive.
    """
    leaders: list[list[str]] = []
    clusters: list[list[str]] = []
    for skeleton in skeletons:
        toks = tokens(skeleton)
        for leader, members in zip(leaders, clusters, strict=True):
            if similarity(toks, leader) >= threshold:
                members.append(skeleton)
                break
        else:
            leaders.append(toks)
            clusters.append([skeleton])
    return clusters


def instantiate(skeleton: str) -> str:
    """The skeleton with synthetic values in place of its placeholders."""
    return _PLACEHOLDER.sub(
        lambda match: SYNTHETIC_VALUES.get(match.group(), FALLBACK_VALUE), skeleton
    )


def build_pattern(members: Sequence[str]) -> BuiltPattern | None:
    """The pattern for a cluster, from its aligned tokens; None if nothing lines up.

    Fixed words stay literal, words that vary become an alternation, and placeholders
    become capture groups. The result is correct by construction, where a model asked to
    write the same regex misspells Persian words it only has to copy.
    """
    rows = [tokens(member) for member in members]
    width, _ = Counter(len(row) for row in rows).most_common(1)[0]
    aligned = [row for row in rows if len(row) == width]

    parts: list[str] = []
    named: set[str] = set()
    direction_map: dict[str, str] = {}
    for position in range(width):
        values = list(dict.fromkeys(row[position] for row in aligned))
        placeholders = [v for v in values if _PLACEHOLDER.fullmatch(v)]
        if placeholders and len(values) > 1:
            parts.append(r"\S+")  # sometimes a value, sometimes a word: match, don't capture
        elif placeholders:
            parts.append(_group(values[0], named, last=position == width - 1))
        elif len(values) == 1:
            parts.append(re.escape(values[0]))
        else:
            alternation = "|".join(re.escape(v) for v in values)
            debit = [v for v in values if v in _DEBIT_WORDS]
            credit = [v for v in values if v in _CREDIT_WORDS]
            if debit and credit and not direction_map:
                direction_map = {v: "debit" for v in debit} | {v: "credit" for v in credit}
                parts.append(f"(?P<direction>{alternation})")
            else:
                parts.append(f"(?:{alternation})")
    if not parts:
        return None
    return BuiltPattern(r"\s+".join(parts), direction_map)


def _group(placeholder: str, named: set[str], *, last: bool) -> str:
    name, value = _PLACEHOLDER_PATTERNS.get(placeholder, (None, r".+?"))
    if last and value == r".+?":
        value = r".+"  # nothing after it to stop at: lazy would capture one character
    if name is None or name in named:
        return f"(?:{value})"
    named.add(name)
    return f"(?P<{name}>{value})"

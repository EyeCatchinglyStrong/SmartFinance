"""The deterministic floor under voice labelling.

Ranking, in order: a row nobody has labelled beats one a prediction labelled, which
beats one the user labelled themselves; then the closest amount; then the most recent.
A user-set label is never replaced silently — the proposal says so and the device asks
again.

This is what answers when the LLM is unavailable or over budget, and it is what the
LLM's choice is checked against. All arithmetic is integer (INV-7).
"""

from collections.abc import Sequence
from datetime import datetime, timedelta

from smartfinance_ai.voice.types import LABEL_PRIORITY, Candidate, Direction, LabelSource

# ±10% of what was said, with a floor so small amounts stay matchable.
TOLERANCE_DIVISOR = 10
MIN_TOLERANCE_MINOR = 50_000
# How far back a phrase with no day word may reach.
RECENCY_WINDOW = timedelta(days=90)
# Two candidates this close together, in the same label state, are a tie.
AMBIGUITY_DIVISOR = 100


def tolerance_for(amount_minor: int) -> int:
    return max(amount_minor // TOLERANCE_DIVISOR, MIN_TOLERANCE_MINOR)


def eligible(
    candidates: Sequence[Candidate],
    *,
    amount_minor: int | None,
    now: datetime,
    days_back_from: int | None = None,
    days_back_to: int | None = None,
) -> list[Candidate]:
    """Candidates within the amount tolerance and the time window, unranked.

    ``amount_minor=None`` means the phrase named no amount ("اون قبض اینترنت شاتل رو
    دسته‌بندی کن"): the time window alone decides, and the resolver leans on the
    merchant words instead.
    """
    tolerance = None if amount_minor is None else tolerance_for(amount_minor)
    if days_back_to is None:
        oldest, newest = now - RECENCY_WINDOW, now
    else:
        oldest = now - timedelta(days=days_back_to, hours=23, minutes=59)
        newest = now - timedelta(days=days_back_from or 0)
        newest = max(newest, oldest)
        newest = newest + timedelta(hours=23, minutes=59)
    return [
        c
        for c in candidates
        if c.direction is not Direction.CREDIT
        and (tolerance is None or abs(c.amount_minor - (amount_minor or 0)) <= tolerance)
        and oldest <= c.occurred_at <= newest
    ]


def rank(candidates: Sequence[Candidate], amount_minor: int | None) -> list[Candidate]:
    """Best first. Pure: the given sequence is not reordered."""
    return sorted(
        candidates,
        key=lambda c: (
            LABEL_PRIORITY[c.label_source],
            abs(c.amount_minor - amount_minor) if amount_minor is not None else 0,
            -c.occurred_at.timestamp(),
        ),
    )


def is_ambiguous(ranked: Sequence[Candidate], amount_minor: int) -> bool:
    """Two rows in the same label state, equally close: the user has to pick."""
    if len(ranked) < 2:
        return False
    first, second = ranked[0], ranked[1]
    if first.label_source is not second.label_source:
        return False
    band = max(amount_minor // AMBIGUITY_DIVISOR, 1)
    d1 = abs(first.amount_minor - amount_minor)
    d2 = abs(second.amount_minor - amount_minor)
    return abs(d1 - d2) <= band


def match(
    candidates: Sequence[Candidate],
    *,
    amount_minor: int | None,
    now: datetime,
    days_back_from: int | None = None,
    days_back_to: int | None = None,
) -> list[Candidate]:
    """Ranked eligible candidates. Empty means nothing fits; two or more where
    ``is_ambiguous`` holds means the user picks."""
    return rank(
        eligible(
            candidates,
            amount_minor=amount_minor,
            now=now,
            days_back_from=days_back_from,
            days_back_to=days_back_to,
        ),
        amount_minor,
    )


def replaces_user_label(candidate: Candidate) -> bool:
    return candidate.label_source is LabelSource.USER

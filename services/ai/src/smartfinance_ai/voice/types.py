"""Request and answer types for voice labelling.

A candidate is one transaction the device offers. The service holds none of them: they
live for the length of the request, are not logged and are not stored (INV-1, INV-3).
Amounts are integer minor units in Rials (INV-7).
"""

from dataclasses import dataclass
from datetime import datetime
from enum import StrEnum


class LabelSource(StrEnum):
    """Who last set a transaction's label."""

    NONE = "none"
    AI = "ai"
    USER = "user"


class VoiceOutcome(StrEnum):
    MATCHED = "matched"
    AMBIGUOUS = "ambiguous"
    NOT_FOUND = "not_found"
    NOT_UNDERSTOOD = "not_understood"


class Direction(StrEnum):
    UNSPECIFIED = "unspecified"
    DEBIT = "debit"
    CREDIT = "credit"


# Rank order for "prefer a row nobody has labelled".
LABEL_PRIORITY: dict[LabelSource, int] = {
    LabelSource.NONE: 0,
    LabelSource.AI: 1,
    LabelSource.USER: 2,
}


@dataclass(frozen=True, slots=True)
class Candidate:
    row_id: str
    amount_minor: int
    occurred_at: datetime
    currency: str = "IRR"
    direction: Direction = Direction.DEBIT
    merchant_display: str = ""
    category_id: str = ""
    label_source: LabelSource = LabelSource.NONE
    # Short scrubbed description the device already shows. An unlabelled row says
    # nothing about which merchant it is without this.
    note: str = ""


@dataclass(frozen=True, slots=True)
class Proposal:
    row_id: str
    merchant_key: str = ""
    merchant_display_fa: str = ""
    category_id: str = ""
    confidence: float = 0.0
    replaces_user_label: bool = False
    reason_fa: str = ""


@dataclass(frozen=True, slots=True)
class VoiceLabelResult:
    transcript: str
    outcome: VoiceOutcome
    proposals: tuple[Proposal, ...] = ()
    spoken_amount_minor: int | None = None
    spoken_merchant_text: str = ""
    level: str = "none"
    stt_model_id: str = ""
    model_id: str = ""
    prompt_version: str = ""

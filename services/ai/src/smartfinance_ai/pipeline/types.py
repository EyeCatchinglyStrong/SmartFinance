"""Domain types of the classification pipeline.

Deliberately independent of the generated protobuf classes: the pipeline is used by
the gRPC server, the async workers, and the eval harness, and only the server
should know about the wire format.
"""

from dataclasses import dataclass, field
from enum import StrEnum

from smartfinance_ai.normalization import MerchantKey


class Direction(StrEnum):
    UNSPECIFIED = "unspecified"
    DEBIT = "debit"
    CREDIT = "credit"


class TransactionType(StrEnum):
    UNSPECIFIED = "unspecified"
    PURCHASE = "purchase"
    TRANSFER = "transfer"
    ATM_WITHDRAWAL = "atm_withdrawal"
    FEE = "fee"
    SALARY = "salary"
    BILL_PAYMENT = "bill_payment"
    OTHER = "other"


class Channel(StrEnum):
    UNSPECIFIED = "unspecified"
    SMS = "sms"
    NOTIFICATION = "notification"
    MANUAL = "manual"


class Level(StrEnum):
    """Cloud cascade levels, cheapest first. Device levels L0–L2 never reach us."""

    CACHE = "cache"
    DICTIONARY = "dictionary"
    RETRIEVAL = "retrieval"
    LLM = "llm"
    NONE = "none"


class Decision(StrEnum):
    AUTO_ACCEPT = "auto_accept"
    SUGGEST = "suggest"
    UNCATEGORIZED = "uncategorized"


@dataclass(frozen=True, slots=True)
class Item:
    """One transaction to classify, as received (already scrubbed by the device).

    ``merchant_key`` is the caller's own, for a text that names no merchant.
    """

    item_id: str
    merchant_text: str
    direction: Direction = Direction.UNSPECIFIED
    amount_bucket: int | None = None
    bank_id: str = ""
    transaction_type: TransactionType = TransactionType.UNSPECIFIED
    channel: Channel = Channel.UNSPECIFIED
    locale: str = ""
    merchant_key: str = ""


@dataclass(frozen=True, slots=True)
class PreparedItem:
    """An item that passed the PII gate, normalized. This is all a level ever sees."""

    item: Item
    merchant_text: str  # without the numbers the gate lets through
    merchant_key: MerchantKey

    @property
    def item_id(self) -> str:
        return self.item.item_id


@dataclass(frozen=True, slots=True)
class Alternative:
    category_id: str
    confidence: float


@dataclass(frozen=True, slots=True)
class Candidate:
    """A level's answer for one item. ``confidence`` must be calibrated."""

    category_id: str
    confidence: float
    level: Level
    model_id: str = ""
    prompt_version: str = ""
    alternatives: tuple[Alternative, ...] = ()
    # What the level's calibrator was fed; lets `calibrate` refit it on labeled data.
    raw_score: float | None = None
    # The LLM has had its say, and there is nobody left to ask. The item is settled, however
    # sure the answer is: asking again costs a call and brings the same answer.
    final: bool = False

    def __post_init__(self) -> None:
        if not 0.0 <= self.confidence <= 1.0:
            raise ValueError(f"confidence out of range: {self.confidence}")


@dataclass(frozen=True, slots=True)
class Example:
    """A labeled merchant shown to the LLM as evidence (few-shot)."""

    merchant: str
    category_id: str


@dataclass(frozen=True, slots=True)
class Prediction:
    item_id: str
    merchant_key: MerchantKey
    decision: Decision
    level: Level
    category_id: str = ""
    confidence: float = 0.0
    model_id: str = ""
    prompt_version: str = ""
    alternatives: tuple[Alternative, ...] = field(default=())
    # The text held personal data, so no level was asked.
    pii_gate_blocked: bool = False

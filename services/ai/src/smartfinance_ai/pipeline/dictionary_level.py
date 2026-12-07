"""Cascade level: exact merchant-key lookup in the global dictionary.

Money coming *from* a merchant we know as an expense is almost always a refund, but
that is an inference about this transaction rather than a fact about the merchant,
so it is only ever a suggestion for the user to confirm.
"""

from collections.abc import Mapping, Sequence

from smartfinance_ai.knowledge import CategoryKind
from smartfinance_ai.knowledge.dictionary import MerchantDictionary
from smartfinance_ai.pipeline.types import Candidate, Direction, Level, PreparedItem

REFUND_ID = "income.refund"


class DictionaryLevel:
    def __init__(
        self, dictionary: MerchantDictionary, confidence: float, refund_confidence: float = 0.60
    ) -> None:
        self._dictionary = dictionary
        self._confidence = confidence
        self._refund_confidence = refund_confidence

    @property
    def level(self) -> Level:
        return Level.DICTIONARY

    async def classify(self, items: Sequence[PreparedItem]) -> Mapping[str, Candidate]:
        answers: dict[str, Candidate] = {}
        for item in items:
            if not item.merchant_key:
                continue
            category_id = self._dictionary.lookup(item.merchant_key)
            if category_id is None:
                continue
            model_id = f"dictionary-v{self._dictionary.version}"
            if self._is_refund(item, category_id):
                answers[item.item_id] = Candidate(
                    REFUND_ID,
                    self._refund_confidence,
                    Level.DICTIONARY,
                    model_id=model_id,
                )
            else:
                answers[item.item_id] = Candidate(
                    category_id,
                    self._confidence,
                    Level.DICTIONARY,
                    model_id=model_id,
                )
        return answers

    def _is_refund(self, item: PreparedItem, category_id: str) -> bool:
        taxonomy = self._dictionary.taxonomy
        return (
            item.item.direction is Direction.CREDIT
            and REFUND_ID in taxonomy
            and taxonomy.get(category_id).kind is CategoryKind.EXPENSE
        )

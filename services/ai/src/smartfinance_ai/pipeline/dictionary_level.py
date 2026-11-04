"""Cascade level: exact merchant-key lookup in the global dictionary."""

from collections.abc import Mapping, Sequence

from smartfinance_ai.knowledge.dictionary import MerchantDictionary
from smartfinance_ai.pipeline.types import Candidate, Level, PreparedItem


class DictionaryLevel:
    def __init__(self, dictionary: MerchantDictionary, confidence: float) -> None:
        self._dictionary = dictionary
        self._confidence = confidence

    @property
    def level(self) -> Level:
        return Level.DICTIONARY

    async def classify(self, items: Sequence[PreparedItem]) -> Mapping[str, Candidate]:
        answers: dict[str, Candidate] = {}
        for item in items:
            if not item.merchant_key:
                continue
            category_id = self._dictionary.lookup(item.merchant_key)
            if category_id is not None:
                answers[item.item_id] = Candidate(category_id, self._confidence, Level.DICTIONARY)
        return answers

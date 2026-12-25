"""The merchant words in a phrase → a merchant key, a display name and a category.

Three stages, cheapest first:

1. the normalized key, looked up in the global dictionary. This is what catches the
   spelling variation speech recognition produces in spacing, ZWNJ and Arabic letters,
   because ``merchant_key`` folds exactly that away.
2. the same lookup on each word of the phrase, so "قبض اینترنت شاتل" finds "شاتل".
3. nearest neighbours in the merchant index, for a word the dictionary does not hold.

Everything here is the public catalog: no user data is involved.
"""

import logging
from collections.abc import Sequence
from dataclasses import dataclass
from itertools import pairwise
from typing import Protocol

from smartfinance_ai.knowledge.dictionary import MerchantDictionary
from smartfinance_ai.normalization import merchant_key, normalize_text

logger = logging.getLogger(__name__)

# A single letter prefix-matches half the catalog; it is not a merchant name.
MIN_TOKEN_CHARS = 2


@dataclass(frozen=True, slots=True)
class MerchantResolution:
    merchant_key: str
    display_name_fa: str
    category_id: str
    source: str  # "dictionary" | "index" | "unresolved"
    score: float = 1.0

    @property
    def resolved(self) -> bool:
        return self.source != "unresolved"


class MerchantIndexSearch(Protocol):
    """The slice of ``SemanticSearch`` this needs."""

    def search(self, query: str, limit: int = ...) -> object: ...


class CatalogMerchantResolver:
    def __init__(
        self,
        dictionary: MerchantDictionary,
        search: MerchantIndexSearch | None = None,
        *,
        min_index_score: float = 0.90,
    ) -> None:
        self._dictionary = dictionary
        self._search = search
        self._min_index_score = min_index_score

    def resolve(self, text: str) -> MerchantResolution:
        clean = normalize_text(text).strip()
        if len(clean) < MIN_TOKEN_CHARS:
            return MerchantResolution("", "", "", "unresolved", 0.0)

        for phrase in self._phrases(clean):
            key = merchant_key(phrase)
            if not key:
                continue
            category_id = self._dictionary.lookup(key)
            if category_id is not None:
                return MerchantResolution(key, phrase, category_id, "dictionary")

        return self._from_index(clean)

    @staticmethod
    def _phrases(clean: str) -> Sequence[str]:
        """The whole phrase first, then its words longest first, then adjacent pairs.

        "قبض اینترنت شاتل" is not a merchant, "شاتل" is; "دیجی کالا" is, neither word is.
        """
        words = [w for w in clean.split() if len(w) >= MIN_TOKEN_CHARS]
        pairs = [f"{a} {b}" for a, b in pairwise(words)]
        return [clean, *pairs, *sorted(words, key=len, reverse=True)]

    def _from_index(self, clean: str) -> MerchantResolution:
        if self._search is None:
            return MerchantResolution("", clean, "", "unresolved", 0.0)
        try:
            result = self._search.search(clean, 3)
        except Exception:  # the index is evidence, never the reason a request fails
            logger.warning("merchant index unavailable for voice labelling", exc_info=True)
            return MerchantResolution("", clean, "", "unresolved", 0.0)
        merchants = getattr(result, "merchants", ())
        for match in merchants:
            if match.score >= self._min_index_score:
                return MerchantResolution(
                    match.merchant_key, match.text, match.category_id, "index", match.score
                )
        return MerchantResolution("", clean, "", "unresolved", 0.0)

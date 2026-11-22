"""Natural-language search that never sees the ledger.

The ledger lives on the device (ADR-0001), so the service cannot search it. It answers
a different question: "which categories and merchants does this sentence mean?". The
app sends "کجا قهوه خوردم", gets back ``food.cafe`` and nearby merchant keys, and filters
its own transactions by them. The query crosses the network and the transactions don't.

The query is scrubbed like any merchant text, and it is not logged or stored.
"""

import json
import logging
from collections.abc import Mapping, Sequence
from dataclasses import dataclass
from importlib import resources

from smartfinance_ai.knowledge import Taxonomy
from smartfinance_ai.knowledge.taxonomy import FALLBACK_ID, TaxonomyError
from smartfinance_ai.normalization import normalize_text
from smartfinance_ai.observability.metrics import PII_GATE_HITS
from smartfinance_ai.privacy import redact
from smartfinance_ai.retrieval import Embedder, VectorIndex, Vectors, build_entries, embedding_text
from smartfinance_ai.retrieval.csls import CslsScorer

logger = logging.getLogger(__name__)

MAX_QUERY_CHARS = 200
MAX_LIMIT = 20

# Thresholds on the CSLS score, chosen on the tune split of evals/datasets/search_v1.jsonl.
DEFAULT_MIN_SCORE = 0.0
DEFAULT_MAX_GAP = 0.03
# Merchants are names, not meanings: a match has to be a close one.
DEFAULT_MERCHANT_MIN_SIMILARITY = 0.90


@dataclass(frozen=True, slots=True)
class CategoryMatch:
    category_id: str
    score: float


@dataclass(frozen=True, slots=True)
class MerchantMatch:
    merchant_key: str
    text: str
    category_id: str
    score: float


@dataclass(frozen=True, slots=True)
class SearchResult:
    categories: tuple[CategoryMatch, ...] = ()
    merchants: tuple[MerchantMatch, ...] = ()
    model_id: str = ""


def search_terms(taxonomy: Taxonomy, version: int = 1) -> list[tuple[str, str]]:
    """``(phrase, category_id)``: labels in both languages plus how people phrase them."""
    resource = (
        resources.files("smartfinance_ai.knowledge") / "data" / f"search_terms_v{version}.json"
    )
    raw = json.loads(resource.read_text(encoding="utf-8"))
    if raw["taxonomy_version"] != taxonomy.version:
        raise TaxonomyError(
            f"search terms target taxonomy v{raw['taxonomy_version']}, serving v{taxonomy.version}"
        )
    pairs = [
        (label, c.id) for c in taxonomy if c.id != FALLBACK_ID for label in (c.label_fa, c.label_en)
    ]
    for category_id, phrases in raw["terms"].items():
        if category_id not in taxonomy:
            raise TaxonomyError(f"search terms name unknown category {category_id!r}")
        pairs += [(phrase, category_id) for phrase in phrases]
    return pairs


class SemanticSearch:
    def __init__(
        self,
        embedder: Embedder,
        taxonomy: Taxonomy,
        merchants: VectorIndex,
        *,
        min_score: float = DEFAULT_MIN_SCORE,
        max_gap: float = DEFAULT_MAX_GAP,
        merchant_min_similarity: float = DEFAULT_MERCHANT_MIN_SIMILARITY,
    ) -> None:
        self._embedder = embedder
        self._merchants = merchants
        self._min_score = min_score
        self._max_gap = max_gap
        self._merchant_min_similarity = merchant_min_similarity

        entries = build_entries(search_terms(taxonomy))
        self._term_keys = {entry.merchant_key for entry in entries}
        self._term_categories = [entry.category_id for entry in entries]
        self._scorer = CslsScorer(embedder.embed([entry.text for entry in entries]))

    @property
    def model_id(self) -> str:
        return self._embedder.model_id

    def search(self, query: str, limit: int = 5) -> SearchResult:
        """Blocking: embeds and may hit the database. Run it off the event loop."""
        redacted = redact(query[:MAX_QUERY_CHARS])
        for kind, count in redacted.counts().items():
            PII_GATE_HITS.labels(kind).inc(count)
        text = embedding_text(redacted.text)
        if not text:
            return SearchResult(model_id=self.model_id)

        limit = max(1, min(limit, MAX_LIMIT))
        vector = self._embedder.embed([text])
        return SearchResult(
            categories=self._categories(vector, limit),
            merchants=self._merchant_matches(vector, limit),
            model_id=self.model_id,
        )

    def _categories(self, vector: Vectors, limit: int) -> tuple[CategoryMatch, ...]:
        best: dict[str, float] = {}
        scores = self._scorer.scores(vector)
        for category_id, score in zip(self._term_categories, scores, strict=True):
            best[category_id] = max(best.get(category_id, -2.0), float(score))
        ranked = sorted(best.items(), key=lambda kv: kv[1], reverse=True)
        top = ranked[0][1]
        return tuple(
            CategoryMatch(category_id, score)
            for category_id, score in ranked[:limit]
            if score >= self._min_score and top - score <= self._max_gap
        )

    def _merchant_matches(self, vector: Vectors, limit: int) -> tuple[MerchantMatch, ...]:
        # The retrieval index also holds taxonomy labels; only real merchants belong here.
        (neighbours,) = self._merchants.search(vector, limit * 8)
        matches = [
            MerchantMatch(n.entry.merchant_key, n.entry.text, n.entry.category_id, n.similarity)
            for n in neighbours
            if n.similarity >= self._merchant_min_similarity
            and n.entry.merchant_key not in self._term_keys
        ]
        return tuple(matches[:limit])


def keyword_categories(query: str, pairs: Sequence[tuple[str, str]]) -> Mapping[str, int]:
    """Substring search, the baseline semantic search replaces: categories with a phrase
    sharing a word with the query, by number of shared words."""
    words = set(normalize_text(query).casefold().split())
    hits: dict[str, int] = {}
    for phrase, category_id in pairs:
        shared = len(words & set(normalize_text(phrase).casefold().split()))
        if shared:
            hits[category_id] = max(hits.get(category_id, 0), shared)
    return hits

"""Keeps the retrieval index in step with dictionary changes from feedback.

A promoted merchant becomes a labeled neighbour, so its spelling variants resolve at
the retrieval level too. Runs in the worker, off the request path, so embedding one
text here does not cost any request latency.
"""

from smartfinance_ai.learning.feedback import DictionaryChange
from smartfinance_ai.retrieval import Embedder, IndexEntry, VectorIndex


class RetrievalIndexer:
    def __init__(self, embedder: Embedder, index: VectorIndex) -> None:
        self._embedder = embedder
        self._index = index

    def __call__(self, change: DictionaryChange) -> None:
        entry = change.entry
        if entry.deleted:
            self._index.remove([entry.merchant_key])
        elif change.text:
            indexed = IndexEntry(entry.merchant_key, change.text, entry.category_id)
            self._index.upsert([indexed], self._embedder.embed([change.text]))

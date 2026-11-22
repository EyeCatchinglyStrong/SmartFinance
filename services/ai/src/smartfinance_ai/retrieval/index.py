"""Vector index over labeled merchants.

Each entry is one merchant key with the text it was embedded from and its
category. ``InMemoryVectorIndex`` is an exact (brute-force) search over a numpy
matrix: at tens of thousands of entries that is a millisecond-scale matrix product,
and exact search keeps eval numbers reproducible. A pgvector store implements the
same ``VectorIndex`` protocol once labeled merchants live in Postgres.
"""

import threading
from collections.abc import Iterable, Sequence
from dataclasses import dataclass
from typing import Protocol

import numpy as np

from smartfinance_ai.normalization import MerchantKey, merchant_key
from smartfinance_ai.retrieval.embedding import Embedder, Vectors, embedding_text


@dataclass(frozen=True, slots=True)
class IndexEntry:
    merchant_key: MerchantKey
    text: str
    category_id: str


@dataclass(frozen=True, slots=True)
class Neighbour:
    entry: IndexEntry
    similarity: float


class VectorIndex(Protocol):
    def __len__(self) -> int: ...

    def upsert(self, entries: Sequence[IndexEntry], vectors: Vectors) -> None:
        """Insert or replace by merchant key; ``vectors`` row ``i`` belongs to entry ``i``."""
        ...

    def remove(self, keys: Sequence[MerchantKey]) -> None:
        """Drop entries by merchant key; unknown keys are ignored."""
        ...

    def search(self, queries: Vectors, k: int) -> list[list[Neighbour]]:
        """The ``k`` most similar entries per query row, most similar first."""
        ...


class InMemoryVectorIndex:
    def __init__(self, dim: int) -> None:
        self._dim = dim
        self._entries: list[IndexEntry] = []
        self._rows: dict[MerchantKey, int] = {}
        self._matrix: Vectors = np.zeros((0, dim), dtype=np.float32)
        self._lock = threading.Lock()

    def __len__(self) -> int:
        return len(self._entries)

    def upsert(self, entries: Sequence[IndexEntry], vectors: Vectors) -> None:
        if vectors.shape != (len(entries), self._dim):
            raise ValueError(f"expected vectors of shape ({len(entries)}, {self._dim})")
        with self._lock:
            matrix = self._matrix.copy()  # readers keep the old matrix, unlocked
            new_rows: list[Vectors] = []
            for entry, vector in zip(entries, vectors, strict=True):
                row = self._rows.get(entry.merchant_key)
                if row is None:
                    self._rows[entry.merchant_key] = len(self._entries)
                    self._entries.append(entry)
                    new_rows.append(vector[None, :])
                elif row < len(matrix):
                    self._entries[row] = entry
                    matrix[row] = vector
                else:  # key repeated within this call
                    self._entries[row] = entry
                    new_rows[row - len(matrix)] = vector[None, :]
            if new_rows:
                matrix = np.vstack([matrix, *new_rows]).astype(np.float32)
            self._matrix = matrix

    def remove(self, keys: Sequence[MerchantKey]) -> None:
        with self._lock:
            drop = {self._rows[key] for key in keys if key in self._rows}
            if not drop:
                return
            keep = [i for i in range(len(self._entries)) if i not in drop]
            self._matrix = self._matrix[keep]
            self._entries = [self._entries[i] for i in keep]
            self._rows = {entry.merchant_key: i for i, entry in enumerate(self._entries)}

    def search(self, queries: Vectors, k: int) -> list[list[Neighbour]]:
        with self._lock:
            matrix, entries = self._matrix, list(self._entries)
        if not entries or k <= 0:
            return [[] for _ in range(len(queries))]
        k = min(k, len(entries))
        scores = queries @ matrix.T
        top = np.argpartition(-scores, k - 1, axis=1)[:, :k]
        results: list[list[Neighbour]] = []
        for row, candidates in zip(scores, top, strict=True):
            ranked = sorted(candidates, key=lambda i: -row[i])
            results.append([Neighbour(entries[i], float(row[i])) for i in ranked])
        return results


def build_entries(pairs: Iterable[tuple[str, str]]) -> list[IndexEntry]:
    """``(merchant name, category_id)`` → entries, one per merchant key (last wins)."""
    by_key: dict[MerchantKey, IndexEntry] = {}
    for name, category_id in pairs:
        key = merchant_key(name)
        if key:
            by_key[key] = IndexEntry(key, embedding_text(name), category_id)
    return list(by_key.values())


def index_pairs(
    index: VectorIndex, embedder: Embedder, pairs: Iterable[tuple[str, str]], batch: int = 64
) -> int:
    """Embed and upsert labeled merchant names. Returns entries written."""
    entries = build_entries(pairs)
    for start in range(0, len(entries), batch):
        chunk = entries[start : start + batch]
        index.upsert(chunk, embedder.embed([e.text for e in chunk]))
    return len(entries)

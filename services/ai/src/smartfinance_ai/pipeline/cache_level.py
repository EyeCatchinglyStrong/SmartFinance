"""Cascade level: cross-user prediction cache.

The cache is the main cost lever (architecture §14.2). Merchant keys are shared
across users, so once any user's "SNAPP*TRIP" has been resolved by retrieval or the
LLM, every later identical merchant is answered here for free. The hit rate rises
with the number of users.

Dictionary answers are not cached: the dictionary level runs first, so a dictionary
change is visible immediately.

The cache key includes the money direction (a merchant's refund and its purchase
are different categories), the taxonomy version, and a namespace that combines a
fingerprint of the prompt and models with a value operators bump to invalidate
everything. Provenance of the original answer (model id, prompt
version) is kept on the cached candidate (INV-6).

``InMemoryPredictionCache`` is per process. A Redis implementation of
``PredictionCache`` shares it across replicas.
"""

import time
from collections import OrderedDict
from collections.abc import Callable, Mapping, Sequence
from dataclasses import replace
from typing import Protocol

from smartfinance_ai.pipeline.types import Candidate, Level, PreparedItem


class PredictionCache(Protocol):
    def get(self, key: str) -> Candidate | None: ...

    def put(self, key: str, candidate: Candidate) -> None: ...


class InMemoryPredictionCache:
    """Bounded LRU with per-entry expiry."""

    def __init__(
        self,
        max_entries: int,
        ttl_s: float,
        clock: Callable[[], float] = time.monotonic,
    ) -> None:
        self._max_entries = max_entries
        self._ttl_s = ttl_s
        self._clock = clock
        self._data: OrderedDict[str, tuple[float, Candidate]] = OrderedDict()

    def __len__(self) -> int:
        return len(self._data)

    def get(self, key: str) -> Candidate | None:
        found = self._data.get(key)
        if found is None:
            return None
        expires_at, candidate = found
        if self._clock() >= expires_at:
            del self._data[key]
            return None
        self._data.move_to_end(key)
        return candidate

    def put(self, key: str, candidate: Candidate) -> None:
        self._data[key] = (self._clock() + self._ttl_s, candidate)
        self._data.move_to_end(key)
        while len(self._data) > self._max_entries:
            self._data.popitem(last=False)


class CacheLevel:
    def __init__(self, cache: PredictionCache, *, namespace: str, taxonomy_version: int) -> None:
        self._cache = cache
        self._prefix = f"{namespace}:t{taxonomy_version}"

    @property
    def level(self) -> Level:
        return Level.CACHE

    def key_for(self, item: PreparedItem) -> str:
        return f"{self._prefix}:{item.item.direction}:{item.merchant_key}"

    async def classify(self, items: Sequence[PreparedItem]) -> Mapping[str, Candidate]:
        answers: dict[str, Candidate] = {}
        for item in items:
            if not item.merchant_key:
                continue
            cached = self._cache.get(self.key_for(item))
            if cached is not None:
                answers[item.item_id] = replace(cached, level=Level.CACHE)
        return answers

    async def learn(self, resolved: Sequence[tuple[PreparedItem, Candidate]]) -> None:
        for item, candidate in resolved:
            if item.merchant_key:
                self._cache.put(self.key_for(item), candidate)

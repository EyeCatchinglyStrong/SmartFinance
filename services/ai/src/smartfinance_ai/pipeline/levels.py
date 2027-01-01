"""Contract between the cascade and its levels."""

from collections.abc import Mapping, Sequence
from typing import Protocol, runtime_checkable

from smartfinance_ai.pipeline.types import Candidate, Level, PreparedItem


class ClassificationLevel(Protocol):
    """One stage of the cascade.

    A level receives only the items no earlier level was confident about and returns
    a candidate for the ones it can answer. Leaving an item out means "no opinion".
    Levels work on batches so expensive ones (LLM, database) can amortize calls.
    """

    @property
    def level(self) -> Level: ...

    async def classify(self, items: Sequence[PreparedItem]) -> Mapping[str, Candidate]:
        """Candidates keyed by ``item_id``."""
        ...


@runtime_checkable
class LearningLevel(Protocol):
    """A level that learns answers worth keeping from the levels after it: the confident ones,
    and whatever came out once the LLM was asked.

    Example: the cache records what the LLM decided so the next identical merchant
    never reaches the LLM.
    """

    async def learn(self, resolved: Sequence[tuple[PreparedItem, Candidate]]) -> None: ...

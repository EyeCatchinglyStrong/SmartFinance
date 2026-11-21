import asyncio
from collections.abc import Mapping, Sequence

import pytest

from smartfinance_ai.knowledge import load_taxonomy
from smartfinance_ai.knowledge.taxonomy import parse_taxonomy
from smartfinance_ai.pipeline import (
    Candidate,
    Cascade,
    Decision,
    Direction,
    InvalidBatchError,
    Item,
    Level,
    PreparedItem,
    Thresholds,
)
from smartfinance_ai.pipeline.cascade import MAX_MERCHANT_CHARS

THRESHOLDS = Thresholds(auto=0.9, suggest=0.5)


class FakeLevel:
    def __init__(self, level: Level, answers: Mapping[str, tuple[str, float]]) -> None:
        self._level = level
        self._answers = answers
        self.seen: list[PreparedItem] = []

    @property
    def level(self) -> Level:
        return self._level

    async def classify(self, items: Sequence[PreparedItem]) -> Mapping[str, Candidate]:
        self.seen.extend(items)
        return {
            item.item_id: Candidate(*self._answers[item.item_id], level=self._level)
            for item in items
            if item.item_id in self._answers
        }


class LearningFake(FakeLevel):
    def __init__(self, level: Level, answers: Mapping[str, tuple[str, float]]) -> None:
        super().__init__(level, answers)
        self.lessons: list[tuple[PreparedItem, Candidate]] = []

    async def learn(self, resolved: Sequence[tuple[PreparedItem, Candidate]]) -> None:
        self.lessons.extend(resolved)


class BrokenLevel(FakeLevel):
    async def classify(self, items: Sequence[PreparedItem]) -> Mapping[str, Candidate]:
        raise RuntimeError("provider down")


class SlowLevel(FakeLevel):
    async def classify(self, items: Sequence[PreparedItem]) -> Mapping[str, Candidate]:
        await asyncio.sleep(10)
        return {}


def _cascade(*levels: FakeLevel, timeout: float = 1.0) -> Cascade:
    return Cascade(levels, load_taxonomy(1), THRESHOLDS, level_timeout_s=timeout)


def _item(item_id: str = "t1", text: str = "اسنپ", **kw: object) -> Item:
    return Item(item_id=item_id, merchant_text=text, **kw)  # type: ignore[arg-type]


async def test_stops_escalating_once_confident() -> None:
    first = FakeLevel(Level.DICTIONARY, {"t1": ("transport.ride_hailing", 0.95)})
    second = FakeLevel(Level.LLM, {"t1": ("food.cafe", 0.99)})

    [prediction] = await _cascade(first, second).classify([_item()])

    assert prediction.category_id == "transport.ride_hailing"
    assert prediction.level is Level.DICTIONARY
    assert prediction.decision is Decision.AUTO_ACCEPT
    assert second.seen == []


async def test_escalates_unresolved_items_only() -> None:
    first = FakeLevel(Level.DICTIONARY, {"a": ("food.cafe", 0.97), "b": ("food.cafe", 0.6)})
    second = FakeLevel(Level.LLM, {"b": ("food.restaurant", 0.93)})

    a, b = await _cascade(first, second).classify([_item("a"), _item("b")])

    assert [p.item_id for p in second.seen] == ["b"]
    assert a.level is Level.DICTIONARY
    assert (b.category_id, b.level) == ("food.restaurant", Level.LLM)
    assert [alt.category_id for alt in b.alternatives] == ["food.cafe"]


async def test_best_candidate_wins_when_nobody_is_confident() -> None:
    first = FakeLevel(Level.RETRIEVAL, {"t1": ("food.cafe", 0.7)})
    second = FakeLevel(Level.LLM, {"t1": ("food.restaurant", 0.6)})

    [prediction] = await _cascade(first, second).classify([_item()])

    assert prediction.category_id == "food.cafe"
    assert prediction.decision is Decision.SUGGEST


async def test_weak_guess_is_uncategorized_but_exposed_as_alternative() -> None:
    level = FakeLevel(Level.LLM, {"t1": ("food.cafe", 0.3)})

    [prediction] = await _cascade(level).classify([_item()])

    assert prediction.decision is Decision.UNCATEGORIZED
    assert prediction.level is Level.NONE
    assert prediction.category_id == ""
    assert prediction.alternatives[0].category_id == "food.cafe"


async def test_no_answer_at_all() -> None:
    [prediction] = await _cascade(FakeLevel(Level.LLM, {})).classify([_item()])

    assert prediction.decision is Decision.UNCATEGORIZED
    assert prediction.alternatives == ()


async def test_unknown_category_is_discarded() -> None:
    level = FakeLevel(Level.LLM, {"t1": ("food.made_up", 0.99)})

    [prediction] = await _cascade(level).classify([_item()])

    assert prediction.decision is Decision.UNCATEGORIZED


async def test_migrated_category_ids_are_resolved() -> None:
    raw = {
        "version": 2,
        "migrations": {"food.coffee": "food.cafe"},
        "categories": [
            {"id": "food", "kind": "expense", "label_fa": "x", "label_en": "x"},
            {"id": "food.cafe", "label_fa": "x", "label_en": "x"},
            {"id": "other", "kind": "any", "label_fa": "x", "label_en": "x"},
        ],
    }
    level = FakeLevel(Level.CACHE, {"t1": ("food.coffee", 0.95)})
    cascade = Cascade([level], parse_taxonomy(raw), THRESHOLDS)

    [prediction] = await cascade.classify([_item()])

    assert prediction.category_id == "food.cafe"


@pytest.mark.parametrize(
    ("direction", "category", "accepted"),
    [
        (Direction.CREDIT, "food.groceries", False),
        (Direction.DEBIT, "income.salary", False),
        (Direction.CREDIT, "income.salary", True),
        (Direction.DEBIT, "transfer.to_person", True),
        (Direction.CREDIT, "other", True),
        (Direction.UNSPECIFIED, "food.groceries", True),
    ],
)
async def test_candidates_must_fit_money_direction(
    direction: Direction, category: str, accepted: bool
) -> None:
    level = FakeLevel(Level.LLM, {"t1": (category, 0.95)})

    [prediction] = await _cascade(level).classify([_item(direction=direction)])

    assert (prediction.category_id == category) is accepted


async def test_failing_level_degrades_to_next_level() -> None:
    broken = BrokenLevel(Level.RETRIEVAL, {})
    llm = FakeLevel(Level.LLM, {"t1": ("food.cafe", 0.92)})

    [prediction] = await _cascade(broken, llm).classify([_item()])

    assert prediction.level is Level.LLM


async def test_slow_level_is_cut_off() -> None:
    slow = SlowLevel(Level.LLM, {})

    [prediction] = await _cascade(slow, timeout=0.05).classify([_item()])

    assert prediction.decision is Decision.UNCATEGORIZED


async def test_levels_only_see_redacted_text() -> None:
    level = FakeLevel(Level.LLM, {})

    await _cascade(level).classify([_item(text="انتقال 6037991234567893 اسنپ")])

    [seen] = level.seen
    assert seen.merchant_text == "انتقال <CARD> اسنپ"
    assert seen.merchant_key == "انتقالاسنپ"


async def test_learning_levels_get_confident_answers_from_later_levels() -> None:
    cache = LearningFake(Level.CACHE, {"hit": ("food.cafe", 0.99)})
    llm = FakeLevel(Level.LLM, {"miss": ("food.restaurant", 0.95), "weak": ("food.cafe", 0.6)})

    await _cascade(cache, llm).classify([_item("hit"), _item("miss"), _item("weak")])

    assert [(p.item_id, c.category_id) for p, c in cache.lessons] == [("miss", "food.restaurant")]


@pytest.mark.parametrize(
    ("items", "message"),
    [
        ([_item("same"), _item("same")], "unique"),
        ([_item("")], "empty"),
        ([_item(str(i)) for i in range(51)], "at most"),
    ],
)
async def test_rejects_invalid_batches(items: list[Item], message: str) -> None:
    with pytest.raises(InvalidBatchError, match=message):
        await _cascade(FakeLevel(Level.LLM, {})).classify(items)


def test_thresholds_must_be_ordered() -> None:
    with pytest.raises(ValueError, match="suggest < auto"):
        Thresholds(auto=0.5, suggest=0.6)
    assert THRESHOLDS.decide(0.9) is Decision.AUTO_ACCEPT
    assert THRESHOLDS.decide(0.5) is Decision.SUGGEST
    assert THRESHOLDS.decide(0.49) is Decision.UNCATEGORIZED


async def test_long_merchant_text_is_cut_before_any_level_sees_it() -> None:
    level = FakeLevel(Level.LLM, {})
    cascade = Cascade([level], load_taxonomy(1), THRESHOLDS)

    await asyncio.wait_for(cascade.classify([Item("1", "ا" * 4_000_000)]), 5)

    assert len(level.seen[0].merchant_text) == MAX_MERCHANT_CHARS

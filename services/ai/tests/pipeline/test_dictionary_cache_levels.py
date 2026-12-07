from collections.abc import Mapping, Sequence

from smartfinance_ai.knowledge import load_taxonomy
from smartfinance_ai.knowledge.dictionary import MerchantDictionary, load_seed
from smartfinance_ai.normalization import merchant_key
from smartfinance_ai.pipeline import (
    Candidate,
    Cascade,
    Decision,
    Direction,
    Item,
    Level,
    PreparedItem,
    Thresholds,
)
from smartfinance_ai.pipeline.cache_level import CacheLevel, InMemoryPredictionCache
from smartfinance_ai.pipeline.dictionary_level import DictionaryLevel


def _prepared(
    text: str, item_id: str = "t1", direction: Direction = Direction.DEBIT
) -> PreparedItem:
    item = Item(item_id=item_id, merchant_text=text, direction=direction)
    return PreparedItem(item, text, merchant_key(text))


def _dictionary_level() -> DictionaryLevel:
    dictionary = MerchantDictionary(load_taxonomy(1))
    load_seed(dictionary)
    return DictionaryLevel(dictionary, confidence=0.97)


class FakeClock:
    def __init__(self) -> None:
        self.now = 0.0

    def __call__(self) -> float:
        return self.now


class CountingLlm:
    def __init__(self, category_id: str, confidence: float = 0.95) -> None:
        self.calls = 0
        self._candidate = Candidate(category_id, confidence, Level.LLM, "model-x", "p-1")

    @property
    def level(self) -> Level:
        return Level.LLM

    async def classify(self, items: Sequence[PreparedItem]) -> Mapping[str, Candidate]:
        self.calls += len(items)
        return {item.item_id: self._candidate for item in items}


class TestDictionaryLevel:
    async def test_answers_known_merchants(self) -> None:
        answers = await _dictionary_level().classify([_prepared("SNAPP"), _prepared("x", "t2")])

        assert answers["t1"].category_id == "transport.ride_hailing"
        assert answers["t1"].level is Level.DICTIONARY
        assert answers["t1"].model_id.startswith("dictionary-v")
        assert "t2" not in answers

    async def test_skips_empty_keys(self) -> None:
        assert await _dictionary_level().classify([_prepared("ترمینال 123456")]) == {}


class TestCacheLevel:
    def _level(self, cache: InMemoryPredictionCache, namespace: str = "v1") -> CacheLevel:
        return CacheLevel(cache, namespace=namespace, taxonomy_version=1)

    async def test_learned_answers_are_served_with_provenance(self) -> None:
        level = self._level(InMemoryPredictionCache(10, 60))
        learned = Candidate("food.cafe", 0.93, Level.LLM, "model-x", "p-1")

        assert await level.classify([_prepared("کافه لمیز")]) == {}
        await level.learn([(_prepared("کافه لمیز"), learned)])
        hit = (await level.classify([_prepared("کافه  لمیز", "t9")]))["t9"]

        assert (hit.category_id, hit.level) == ("food.cafe", Level.CACHE)
        assert (hit.model_id, hit.prompt_version) == ("model-x", "p-1")

    async def test_direction_and_namespace_isolate_entries(self) -> None:
        cache = InMemoryPredictionCache(10, 60)
        await self._level(cache).learn(
            [(_prepared("اسنپ"), Candidate("transport.ride_hailing", 0.95, Level.LLM))]
        )

        refund = _prepared("اسنپ", direction=Direction.CREDIT)
        assert await self._level(cache).classify([refund]) == {}
        assert await self._level(cache, namespace="v2").classify([_prepared("اسنپ")]) == {}

    def test_entries_expire(self) -> None:
        clock = FakeClock()
        cache = InMemoryPredictionCache(10, ttl_s=60, clock=clock)
        cache.put("k", Candidate("food.cafe", 0.9, Level.LLM))

        clock.now = 59
        assert cache.get("k") is not None
        clock.now = 60
        assert cache.get("k") is None
        assert len(cache) == 0

    def test_evicts_least_recently_used(self) -> None:
        cache = InMemoryPredictionCache(2, ttl_s=60)
        candidate = Candidate("food.cafe", 0.9, Level.LLM)
        cache.put("a", candidate)
        cache.put("b", candidate)
        cache.get("a")
        cache.put("c", candidate)

        assert cache.get("b") is None
        assert cache.get("a") is not None
        assert cache.get("c") is not None


async def test_cache_absorbs_repeat_merchants_across_requests() -> None:
    llm = CountingLlm("food.cafe")
    cache = CacheLevel(InMemoryPredictionCache(100, 60), namespace="v1", taxonomy_version=1)
    cascade = Cascade(
        [cache, _dictionary_level(), llm], load_taxonomy(1), Thresholds(auto=0.9, suggest=0.5)
    )

    first = await cascade.classify([Item("a", "کافه لمیز", Direction.DEBIT)])
    second = await cascade.classify([Item("b", "كافه لميز شعبه ۲", Direction.DEBIT)])
    known = await cascade.classify([Item("c", "SNAPP", Direction.DEBIT)])

    assert llm.calls == 1
    assert first[0].level is Level.LLM
    assert second[0].level is Level.CACHE
    assert second[0].decision is Decision.AUTO_ACCEPT
    assert known[0].level is Level.DICTIONARY


async def test_credit_from_a_known_expense_merchant_is_suggested_as_a_refund() -> None:
    level = _dictionary_level()

    answers = await level.classify([_prepared("اسنپ", direction=Direction.CREDIT)])

    assert answers["t1"].category_id == "income.refund"
    assert answers["t1"].confidence < 0.9  # an inference, never auto-accepted

import asyncio
from collections.abc import Mapping, Sequence
from dataclasses import replace
from pathlib import Path

import pytest

from smartfinance_ai.knowledge import load_taxonomy
from smartfinance_ai.knowledge.taxonomy import parse_taxonomy
from smartfinance_ai.normalization import MerchantKey, merchant_key
from smartfinance_ai.pipeline import (
    Candidate,
    Cascade,
    Decision,
    Direction,
    InvalidBatchError,
    Item,
    Level,
    Prediction,
    PreparedItem,
    Thresholds,
)
from smartfinance_ai.pipeline.cache_level import CacheLevel, InMemoryPredictionCache
from smartfinance_ai.pipeline.calibration import (
    CalibrationError,
    fit_isotonic,
    load_calibration,
    save_calibration,
)
from smartfinance_ai.pipeline.call_log import CallLog, InMemoryCallLogStore
from smartfinance_ai.pipeline.cascade import MAX_MERCHANT_CHARS
from smartfinance_ai.pipeline.levels import ClassificationLevel

THRESHOLDS = Thresholds(auto=0.9, suggest=0.5)
CARD = "6037 9912 3456 7893"  # invented, with a valid check digit


class FakeLevel:
    def __init__(self, level: Level, answers: Mapping[str, tuple[str, float]]) -> None:
        self._level = level
        self.answers = answers
        self.seen: list[PreparedItem] = []

    @property
    def level(self) -> Level:
        return self._level

    async def classify(self, items: Sequence[PreparedItem]) -> Mapping[str, Candidate]:
        self.seen.extend(items)
        return {
            item.item_id: Candidate(*self.answers[item.item_id], level=self._level)
            for item in items
            if item.item_id in self.answers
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


def _cascade(*levels: ClassificationLevel, timeout: float = 1.0) -> Cascade:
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


async def test_an_item_with_personal_data_goes_no_further() -> None:
    cache = LearningFake(Level.CACHE, {})
    llm = FakeLevel(Level.LLM, {"leak": ("food.cafe", 0.99), "clean": ("food.cafe", 0.95)})
    store = InMemoryCallLogStore()
    log = CallLog(store)
    cascade = Cascade([cache, llm], load_taxonomy(1), THRESHOLDS, call_log=log)

    leak, clean = await cascade.classify([_item("leak", f"اسنپ {CARD}"), _item("clean")])

    assert leak == Prediction(
        "leak", MerchantKey(""), Decision.UNCATEGORIZED, Level.NONE, pii_gate_blocked=True
    )
    assert (clean.category_id, clean.pii_gate_blocked) == ("food.cafe", False)
    assert [i.item_id for i in [*cache.seen, *llm.seen]] == ["clean", "clean"]
    assert [p.item_id for p, _ in cache.lessons] == ["clean"]
    assert log.flush() == 1
    assert store.entries[0].merchant_key == "اسنپ"


async def test_numbers_that_identify_nobody_are_taken_out() -> None:
    level = FakeLevel(Level.LLM, {})

    await _cascade(level).classify([_item(text="پایانه 45128899 اسنپ")])

    [seen] = level.seen
    assert seen.merchant_text == "پایانه <NUM> اسنپ"
    assert seen.merchant_key == "اسنپ"


async def test_a_masked_name_is_no_merchant() -> None:
    """Or everyone the scrubbers masked would share one key, and one answer."""
    level = FakeLevel(Level.LLM, {})

    await _cascade(level).classify([_item("a", "[redacted]"), _item("b", "انتقال به [redacted]")])

    assert [i.merchant_key for i in level.seen] == ["", merchant_key("انتقال به")]


async def test_a_key_stands_in_for_a_text_that_names_no_merchant() -> None:
    level = FakeLevel(Level.LLM, {})

    await _cascade(level).classify(
        [
            _item("no text", "", merchant_key="Snapp"),
            _item("only a terminal", "پایانه 45128899", merchant_key="Snapp"),
            _item("a text of its own", "کافه لمیز", merchant_key="Snapp"),
        ]
    )

    # The text a level reads and the key its answer is kept under always belong together. A key
    # that came with another merchant's text would put a wrong answer in everyone's cache.
    assert [(i.merchant_text, i.merchant_key) for i in level.seen] == [
        ("Snapp", "snapp"),
        ("Snapp", "snapp"),
        ("کافه لمیز", "کافهلمیز"),
    ]


@pytest.mark.parametrize(
    ("text", "key"), [("", CARD), (CARD, "snapp")], ids=["leak in the key", "leak in the text"]
)
async def test_a_key_does_not_lead_around_the_gate(text: str, key: str) -> None:
    level = FakeLevel(Level.LLM, {})

    [prediction] = await _cascade(level).classify([_item(text=text, merchant_key=key)])

    assert prediction.pii_gate_blocked
    assert level.seen == []


async def test_learning_levels_get_confident_answers_from_later_levels() -> None:
    cache = LearningFake(Level.CACHE, {"hit": ("food.cafe", 0.99)})
    llm = FakeLevel(Level.LLM, {"miss": ("food.restaurant", 0.95), "weak": ("food.cafe", 0.6)})

    await _cascade(cache, llm).classify([_item("hit"), _item("miss"), _item("weak")])

    assert [(p.item_id, c.category_id) for p, c in cache.lessons] == [
        ("miss", "food.restaurant"),
        ("weak", "food.cafe"),
    ]


class TestAnswersAreKept:
    """An LLM call costs money and seconds, and the same question gets the same answer."""

    @staticmethod
    def _levels(
        llm: FakeLevel | tuple[str, float],
        retrieval: tuple[str, float] = ("food.cafe", 0.6),
        dictionary: tuple[str, float] | None = None,
    ) -> tuple[Cascade, FakeLevel, FakeLevel, FakeLevel]:
        known = FakeLevel(Level.DICTIONARY, {"t1": dictionary} if dictionary else {})
        cache = CacheLevel(InMemoryPredictionCache(100, 60), namespace="v1", taxonomy_version=1)
        nearest = FakeLevel(Level.RETRIEVAL, {"t1": retrieval})
        last = llm if isinstance(llm, FakeLevel) else FakeLevel(Level.LLM, {"t1": llm})
        return _cascade(known, cache, nearest, last), known, nearest, last

    @pytest.mark.parametrize("confidence", [0.95, 0.84, 0.3])
    async def test_what_the_llm_said_is_not_asked_for_twice(self, confidence: float) -> None:
        cascade, _, nearest, llm = self._levels(("food.restaurant", confidence))

        [first] = await cascade.classify([_item()])
        [again] = await cascade.classify([_item()])

        assert len(nearest.seen) == len(llm.seen) == 1
        assert first.level is (Level.LLM if confidence > 0.6 else Level.RETRIEVAL)
        assert again == replace(first, level=Level.CACHE)

    async def test_a_guess_too_weak_to_suggest_is_kept_as_such(self) -> None:
        cascade, _, _, llm = self._levels(("food.restaurant", 0.3), ("food.cafe", 0.2))

        [first] = await cascade.classify([_item()])
        [again] = await cascade.classify([_item()])

        assert len(llm.seen) == 1
        assert first.decision is Decision.UNCATEGORIZED
        assert again == first

    async def test_what_the_dictionary_said_is_not_kept(self) -> None:
        """It is asked first every time, so that a change in it shows at once."""
        cascade, known, _, llm = self._levels(("food.restaurant", 0.84), dictionary=("bills", 0.88))

        [first] = await cascade.classify([_item()])
        known.answers = {}
        [again] = await cascade.classify([_item()])

        assert len(llm.seen) == 1
        assert first.category_id == "bills"
        assert (again.category_id, again.level) == ("food.restaurant", Level.CACHE)

    async def test_while_the_llm_was_not_asked_nothing_is_settled(self) -> None:
        cascade, _, _, llm = self._levels(("food.restaurant", 0.84))

        await cascade.classify([_item()], allow_llm=False)
        [prediction] = await cascade.classify([_item()])

        assert len(llm.seen) == 1
        assert prediction.category_id == "food.restaurant"

    async def test_an_llm_that_failed_is_asked_again(self) -> None:
        cascade, _, nearest, _ = self._levels(BrokenLevel(Level.LLM, {}))

        await cascade.classify([_item()])
        await cascade.classify([_item()])

        assert len(nearest.seen) == 2

    async def test_money_in_and_money_out_are_kept_apart(self) -> None:
        cascade, _, _, llm = self._levels(("transfer.internal", 0.84))

        await cascade.classify([_item(direction=Direction.DEBIT)])
        await cascade.classify([_item(direction=Direction.CREDIT)])

        assert len(llm.seen) == 2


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


class TestFitIsotonic:
    def test_is_monotone_and_never_certain(self) -> None:
        samples = [(0.1, False)] * 10 + [(0.5, True), (0.5, False)] * 5 + [(0.9, True)] * 10

        fitted = fit_isotonic(samples)

        low, mid, high = fitted(0.1), fitted(0.5), fitted(0.9)
        assert low < mid < high < 1.0
        assert low > 0.0

    def test_violating_scores_are_pooled(self) -> None:
        # Higher raw score, worse answers: must not produce a decreasing map.
        fitted = fit_isotonic([(0.2, True)] * 5 + [(0.8, False)] * 5)

        assert fitted(0.2) == fitted(0.8)

    def test_round_trip_through_file(self, tmp_path: Path) -> None:
        fitted = fit_isotonic([(0.2, False)] * 5 + [(0.8, True)] * 5)
        path = tmp_path / "calibration.json"

        save_calibration(path, {"llm": fitted})

        assert load_calibration(path)["llm"].points == fitted.points

    def test_malformed_file_fails_loudly(self, tmp_path: Path) -> None:
        path = tmp_path / "calibration.json"
        path.write_text('{"llm": [[0.5, 0.2], [0.1, 0.9]]}')

        with pytest.raises(CalibrationError):
            load_calibration(path)

    def test_no_samples(self) -> None:
        with pytest.raises(CalibrationError):
            fit_isotonic([])

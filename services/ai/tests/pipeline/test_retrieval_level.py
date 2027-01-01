import json
from collections.abc import Mapping, Sequence
from importlib import resources

import numpy as np
import pytest

from smartfinance_ai.knowledge import load_taxonomy
from smartfinance_ai.knowledge.dictionary import MerchantDictionary, load_seed, seed_pairs
from smartfinance_ai.knowledge.taxonomy import parse_taxonomy
from smartfinance_ai.normalization import merchant_key
from smartfinance_ai.pipeline import (
    Candidate,
    Cascade,
    Decision,
    Direction,
    Example,
    Item,
    Level,
    PreparedItem,
    Thresholds,
)
from smartfinance_ai.pipeline.calibration import RETRIEVAL_PRIOR, PiecewiseLinearCalibrator
from smartfinance_ai.pipeline.dictionary_level import DictionaryLevel
from smartfinance_ai.pipeline.retrieval_level import RetrievalLevel
from smartfinance_ai.retrieval import IndexEntry, InMemoryVectorIndex, index_pairs
from tests.retrieval.fakes import TrigramEmbedder, unit

TAXONOMY = load_taxonomy(1)
IDENTITY = PiecewiseLinearCalibrator(((0.0, 0.0), (1.0, 1.0)))
# Stands in for the real prior in the level-order test below: the trigram embedder
# scores a true variant around 0.76 and unrelated text around 0.30, so the knee sits
# between them. It must stay a floor, not a flat 0.95 from 0.3 up: without one, any
# nearest neighbour at all auto-accepts, and the test then passes or fails on how
# many names the curated seed happens to hold.
LENIENT = PiecewiseLinearCalibrator(((0.0, 0.0), (0.60, 0.0), (0.70, 0.95), (1.0, 0.95)))


def _prepared(
    text: str, item_id: str = "t1", direction: Direction = Direction.DEBIT
) -> PreparedItem:
    return PreparedItem(Item(item_id, text, direction), text, merchant_key(text))


def _level(
    vectors: Mapping[str, list[float]],
    labels: Mapping[str, str],
    *,
    k: int = 3,
    calibrator: PiecewiseLinearCalibrator = IDENTITY,
) -> tuple[RetrievalLevel, TrigramEmbedder]:
    """Index ``labels`` (text → category) with hand-picked vectors."""
    embedder = TrigramEmbedder(dim=4, fixed=vectors)
    index = InMemoryVectorIndex(embedder.dim)
    index_pairs(index, embedder, labels.items())
    embedder.calls.clear()
    return RetrievalLevel(embedder, index, TAXONOMY, k=k, calibrator=calibrator), embedder


async def test_unanimous_neighbours_score_their_similarity() -> None:
    level, _ = _level(
        {"cafe a": unit(1, 0), "cafe b": unit(1, 0.05), "query": unit(1, 0.02)},
        {"cafe a": "food.cafe", "cafe b": "food.cafe"},
    )

    (candidate,) = (await level.classify([_prepared("query")])).values()

    assert candidate.category_id == "food.cafe"
    assert candidate.level is Level.RETRIEVAL
    assert candidate.model_id == "fake/trigram@0"
    assert candidate.confidence == pytest.approx(1.0, abs=1e-3)
    assert candidate.alternatives == ()


async def test_disagreeing_neighbours_lower_the_score() -> None:
    vectors = {"cafe": unit(1, 0), "restaurant": unit(1, 0.01), "query": unit(1, 0.005)}
    level, _ = _level(vectors, {"cafe": "food.cafe", "restaurant": "food.restaurant"})

    candidate = (await level.classify([_prepared("query")]))["t1"]

    # Two equally close neighbours, two categories: about half the agreement.
    assert candidate.confidence == pytest.approx(0.5, abs=0.01)
    assert candidate.alternatives[0].category_id in {"food.cafe", "food.restaurant"}
    assert candidate.alternatives[0].category_id != candidate.category_id


async def test_distant_neighbours_barely_count() -> None:
    vectors = {"cafe": unit(1, 0), "restaurant": unit(1, 0.6), "query": unit(1, 0)}
    level, _ = _level(vectors, {"cafe": "food.cafe", "restaurant": "food.restaurant"})

    candidate = (await level.classify([_prepared("query")]))["t1"]

    assert candidate.category_id == "food.cafe"
    assert candidate.confidence > 0.99


async def test_neighbours_that_contradict_the_direction_are_ignored() -> None:
    vectors = {"snapp": unit(1, 0), "refund": unit(0.9, 0.4), "query": unit(1, 0)}
    level, _ = _level(vectors, {"snapp": "transport.ride_hailing", "refund": "income.refund"})

    debit = (await level.classify([_prepared("query")]))["t1"]
    credit = (await level.classify([_prepared("query", direction=Direction.CREDIT)]))["t1"]

    assert debit.category_id == "transport.ride_hailing"
    assert credit.category_id == "income.refund"


async def test_no_answer_when_no_neighbour_fits_the_direction() -> None:
    level, _ = _level({"snapp": unit(1, 0)}, {"snapp": "transport.ride_hailing"})

    assert await level.classify([_prepared("snapp", direction=Direction.CREDIT)]) == {}


async def test_skips_empty_keys_and_embeds_each_text_once() -> None:
    level, embedder = _level({"cafe": unit(1, 0)}, {"cafe": "food.cafe"})
    items = [_prepared("cafe", "a"), _prepared("cafe", "b"), _prepared("ترمینال 123", "c")]

    answers = await level.classify(items)

    assert set(answers) == {"a", "b"}
    assert embedder.calls == [["cafe"]]


async def test_looking_for_examples_does_not_embed_again() -> None:
    """The LLM level asks for them right after this one has looked at the same merchants."""
    names = ["کافه", "کافه لمیز", "کافه نادری"]
    level, embedder = _level({name: unit(1) for name in names}, {"کافه": "food.cafe"})
    items = [_prepared("کافه لمیز", "a"), _prepared("کافه نادری", "b")]

    await level.classify(items)
    examples = await level.examples(items, 3)
    await level.classify([_prepared("کافه نادری", "c"), _prepared("سینما", "d")])

    assert embedder.calls == [["کافه لمیز", "کافه نادری"], ["سینما"]]
    assert set(examples) == {"a", "b"}


async def test_empty_index_answers_nothing() -> None:
    embedder = TrigramEmbedder()
    level = RetrievalLevel(embedder, InMemoryVectorIndex(embedder.dim), TAXONOMY)

    assert await level.classify([_prepared("کافه")]) == {}


async def test_neighbours_with_retired_categories_are_ignored() -> None:
    embedder = TrigramEmbedder(dim=2, fixed={"q": unit(1, 0)})
    index = InMemoryVectorIndex(2)
    index.upsert(
        [IndexEntry(merchant_key("x"), "x", "no.such.category")],
        np.array([unit(1, 0)], dtype=np.float32),
    )

    level = RetrievalLevel(embedder, index, TAXONOMY)

    assert await level.classify([_prepared("q")]) == {}


async def test_neighbours_with_migrated_categories_vote_for_the_current_id() -> None:
    raw = json.loads(
        (resources.files("smartfinance_ai.knowledge") / "data" / "taxonomy_v1.json").read_text()
    )
    raw["migrations"] = {"food.coffee": "food.cafe"}
    taxonomy = parse_taxonomy(raw)
    embedder = TrigramEmbedder(dim=2, fixed={"q": unit(1, 0)})
    index = InMemoryVectorIndex(2)
    index.upsert(
        [
            IndexEntry(merchant_key("a"), "a", "food.coffee"),
            IndexEntry(merchant_key("b"), "b", "food.cafe"),
        ],
        np.array([unit(1, 0), unit(1, 0)], dtype=np.float32),
    )

    level = RetrievalLevel(embedder, index, taxonomy, calibrator=IDENTITY)
    candidate = (await level.classify([_prepared("q")]))["t1"]

    assert candidate.category_id == "food.cafe"
    assert candidate.confidence == pytest.approx(1.0)


@pytest.mark.parametrize(("k", "temperature"), [(0, 0.02), (5, 0.0)])
def test_rejects_bad_parameters(k: int, temperature: float) -> None:
    embedder = TrigramEmbedder()
    with pytest.raises(ValueError, match="must"):
        RetrievalLevel(
            embedder, InMemoryVectorIndex(embedder.dim), TAXONOMY, k=k, temperature=temperature
        )


def test_prior_needs_a_near_duplicate_to_auto_accept() -> None:
    assert RETRIEVAL_PRIOR(0.78) == 0.0
    assert 0.55 <= RETRIEVAL_PRIOR(0.88) < 0.90
    assert RETRIEVAL_PRIOR(0.99) >= 0.90


class CountingLlm:
    def __init__(self) -> None:
        self.seen: list[str] = []

    @property
    def level(self) -> Level:
        return Level.LLM

    async def classify(self, items: Sequence[PreparedItem]) -> Mapping[str, Candidate]:
        self.seen += [item.item_id for item in items]
        return {}


async def test_cascade_asks_retrieval_after_the_dictionary_and_before_the_llm() -> None:
    dictionary = MerchantDictionary(TAXONOMY)
    load_seed(dictionary)
    embedder = TrigramEmbedder()
    index = InMemoryVectorIndex(embedder.dim)
    index_pairs(index, embedder, seed_pairs(TAXONOMY.version))
    llm = CountingLlm()
    cascade = Cascade(
        [
            DictionaryLevel(dictionary, 0.97),
            # Any trigram overlap counts: this test is about level order, not scoring.
            RetrievalLevel(embedder, index, TAXONOMY, calibrator=LENIENT),
            llm,
        ],
        TAXONOMY,
        Thresholds(auto=0.9, suggest=0.55),
    )

    seed, variant, unknown = await cascade.classify(
        [
            Item("seed", "دیجی کالا", Direction.DEBIT),
            Item("variant", "دیجی کالا آنلاین", Direction.DEBIT),
            Item("unknown", "zzzz qqqq", Direction.DEBIT),
        ]
    )

    assert seed.level is Level.DICTIONARY
    assert (variant.level, variant.category_id) == (Level.RETRIEVAL, "shopping.online")
    assert unknown.decision is Decision.UNCATEGORIZED
    assert "seed" not in llm.seen
    assert "unknown" in llm.seen


async def test_examples_are_close_fitting_labeled_merchants_closest_first() -> None:
    fixed = {
        "query": unit(1, 0.1),
        "near": unit(1, 0.2),
        "far": unit(0, 1),
        "income": unit(1, 0.15),
    }
    embedder = TrigramEmbedder(dim=4, fixed=fixed)
    index = InMemoryVectorIndex(4)
    index_pairs(
        index,
        embedder,
        [("near", "food.cafe"), ("far", "food.groceries"), ("income", "income.salary")],
    )
    level = RetrievalLevel(embedder, index, TAXONOMY, k=3)

    found = await level.examples([_prepared("query", "t")], limit=2)

    assert found["t"] == [Example("near", "food.cafe")]  # income contradicts, far is unrelated

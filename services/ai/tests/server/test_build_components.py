from pathlib import Path

import pytest

from smartfinance_ai.config import Settings
from smartfinance_ai.knowledge import load_taxonomy
from smartfinance_ai.normalization import merchant_key
from smartfinance_ai.pipeline import Direction, Item, Level
from smartfinance_ai.server.app import build_components, build_retrieval_level, label_anchors
from tests.retrieval.fakes import TrigramEmbedder

TAXONOMY = load_taxonomy(1)


def test_retrieval_is_skipped_when_disabled() -> None:
    assert (
        build_retrieval_level(Settings(_env_file=None, retrieval_enabled=False), TAXONOMY) is None
    )


def test_retrieval_is_skipped_when_the_model_is_missing(
    tmp_path: Path, caplog: pytest.LogCaptureFixture
) -> None:
    level = build_retrieval_level(Settings(_env_file=None, embedding_model_dir=tmp_path), TAXONOMY)

    assert level is None
    assert "embedding model missing" in caplog.text


def test_label_anchors_cover_leaves_in_both_languages_except_the_fallback() -> None:
    anchors = label_anchors(TAXONOMY)
    cafe = TAXONOMY.get("food.cafe")

    assert (cafe.label_fa, "food.cafe") in anchors
    assert (cafe.label_en, "food.cafe") in anchors
    assert all(category_id != "other" for _, category_id in anchors)


@pytest.mark.parametrize(("anchors", "expected_level"), [(True, Level.RETRIEVAL), (False, None)])
async def test_cascade_runs_retrieval_between_dictionary_and_llm(
    anchors: bool, expected_level: Level | None
) -> None:
    settings = Settings(_env_file=None, retrieval_label_anchors=anchors)

    components = build_components(settings, embedder=TrigramEmbedder())
    label = TAXONOMY.get("health.pharmacy").label_fa
    (prediction,) = await components.cascade.classify([Item("1", label, Direction.DEBIT)])

    if expected_level is None:
        assert prediction.category_id != "health.pharmacy"
    else:
        assert (prediction.level, prediction.category_id) == (expected_level, "health.pharmacy")


async def test_dictionary_change_beats_earlier_answers_immediately() -> None:
    components = build_components(Settings(_env_file=None), embedder=TrigramEmbedder())
    item = Item("1", "اسنپ", Direction.DEBIT)
    await components.cascade.classify([item])

    components.dictionary.upsert(merchant_key("اسنپ"), "food.cafe")
    (prediction,) = await components.cascade.classify([item])

    assert (prediction.category_id, prediction.level) == ("food.cafe", Level.DICTIONARY)

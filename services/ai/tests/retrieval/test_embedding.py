from pathlib import Path

import numpy as np
import pytest
from hypothesis import given
from hypothesis import strategies as st

from smartfinance_ai.config import Settings
from smartfinance_ai.retrieval import (
    MULTILINGUAL_E5_SMALL,
    ModelFileError,
    OnnxEmbedder,
    embedding_text,
    missing_files,
)
from smartfinance_ai.retrieval.embedding import RememberingEmbedder
from tests.retrieval.fakes import TrigramEmbedder

MODEL_DIR = Settings(_env_file=None).embedding_model_dir
needs_model = pytest.mark.skipif(
    bool(missing_files(MULTILINGUAL_E5_SMALL, MODEL_DIR)),
    reason="embedding model not downloaded (make model)",
)


def test_embedding_text_drops_placeholders_and_normalizes() -> None:
    assert embedding_text("انتقال به <CARD>") == "انتقال به"
    assert embedding_text("افق كوروش  ۲۳۱") == "افق کوروش 231"


def test_missing_model_files_fail_loudly(tmp_path: Path) -> None:
    with pytest.raises(ModelFileError, match="missing"):
        OnnxEmbedder(MULTILINGUAL_E5_SMALL, tmp_path)


@given(st.lists(st.lists(st.sampled_from("abcdef"), max_size=5), max_size=8))
def test_remembered_vectors_are_those_of_the_model(batches: list[list[str]]) -> None:
    model, embedder = TrigramEmbedder(), RememberingEmbedder(TrigramEmbedder(), size=3)

    for batch in batches:
        np.testing.assert_array_equal(embedder.embed(batch), model.embed(batch))


def test_the_text_not_asked_for_longest_is_forgotten() -> None:
    model = TrigramEmbedder()
    embedder = RememberingEmbedder(model, size=2)

    for batch in (["a", "b"], ["a", "c"], ["a", "b"]):
        embedder.embed(batch)

    assert model.calls == [["a", "b"], ["c"], ["b"]]


@pytest.fixture(scope="module")
def embedder() -> OnnxEmbedder:
    return OnnxEmbedder(MULTILINGUAL_E5_SMALL, MODEL_DIR)


@needs_model
def test_real_model_returns_unit_vectors(embedder: OnnxEmbedder) -> None:
    vectors = embedder.embed(["اسنپ", "دیجی کالا", "x"])

    assert vectors.shape == (3, 384)
    assert vectors.dtype == np.float32
    np.testing.assert_allclose(np.linalg.norm(vectors, axis=1), 1.0, rtol=1e-5)
    assert embedder.embed([]).shape == (0, 384)


@needs_model
def test_real_model_puts_variants_of_a_merchant_closest(embedder: OnnxEmbedder) -> None:
    query, variant, other = embedder.embed(["شارژ ایرانسل", "ایرانسل", "جاباما"])

    assert float(query @ variant) > float(query @ other)


@needs_model
def test_real_model_vector_does_not_depend_on_the_rest_of_the_batch(
    embedder: OnnxEmbedder,
) -> None:
    alone = embedder.embed(["داروخانه دکتر احمدی"])[0]
    batched = embedder.embed(["داروخانه دکتر احمدی", "کافه رستوران سنتی شب‌های تهران"])[0]

    np.testing.assert_array_equal(alone, batched)

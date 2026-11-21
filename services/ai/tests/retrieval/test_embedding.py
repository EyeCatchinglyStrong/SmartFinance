from pathlib import Path

import numpy as np
import pytest

from smartfinance_ai.config import Settings
from smartfinance_ai.retrieval import (
    MULTILINGUAL_E5_SMALL,
    ModelFileError,
    OnnxEmbedder,
    embedding_text,
    missing_files,
)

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

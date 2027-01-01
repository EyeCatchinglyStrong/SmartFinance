import json

from tests.induction.engine_vectors import VECTORS, vectors


def test_the_engines_are_tested_with_what_is_proposed_today() -> None:
    """If not: ``uv run python -m tests.induction.engine_vectors``, then run their tests."""
    assert json.loads(VECTORS.read_text("utf-8")) == {"vectors": vectors()}

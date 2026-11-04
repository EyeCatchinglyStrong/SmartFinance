import numpy as np
import pytest

from smartfinance_ai.normalization import merchant_key
from smartfinance_ai.retrieval import IndexEntry, InMemoryVectorIndex, build_entries, index_pairs
from tests.retrieval.fakes import TrigramEmbedder, unit


def _entry(name: str, category_id: str) -> IndexEntry:
    return IndexEntry(merchant_key(name), name, category_id)


def _vectors(*rows: list[float]) -> np.ndarray:
    return np.array(rows, dtype=np.float32)


def _index() -> InMemoryVectorIndex:
    index = InMemoryVectorIndex(dim=2)
    index.upsert(
        [_entry("east", "a.x"), _entry("north", "b.y"), _entry("northeast", "c.z")],
        _vectors(unit(1, 0), unit(0, 1), unit(1, 1)),
    )
    return index


def test_search_returns_most_similar_first() -> None:
    (hits,) = _index().search(_vectors(unit(1, 0.1)), k=2)

    assert [h.entry.text for h in hits] == ["east", "northeast"]
    assert hits[0].similarity == pytest.approx(0.995, abs=1e-3)
    assert hits[0].similarity > hits[1].similarity


def test_search_caps_k_at_index_size_and_handles_batches() -> None:
    results = _index().search(_vectors(unit(1, 0), unit(0, 1)), k=10)

    assert [len(r) for r in results] == [3, 3]
    assert results[1][0].entry.text == "north"


def test_empty_index_finds_nothing() -> None:
    assert InMemoryVectorIndex(dim=2).search(_vectors(unit(1, 0)), k=3) == [[]]


def test_upsert_replaces_by_merchant_key() -> None:
    index = _index()

    index.upsert([_entry("EAST", "d.w")], _vectors(unit(0, 1)))

    assert len(index) == 3
    (hits,) = index.search(_vectors(unit(0, 1)), k=2)
    assert {h.entry.category_id for h in hits} == {"b.y", "d.w"}


def test_upsert_with_a_key_repeated_in_one_call_keeps_the_last() -> None:
    index = InMemoryVectorIndex(dim=2)

    index.upsert([_entry("x", "a.x"), _entry("X", "b.y")], _vectors(unit(1, 0), unit(0, 1)))

    assert len(index) == 1
    (hits,) = index.search(_vectors(unit(0, 1)), k=1)
    assert hits[0].entry.category_id == "b.y"
    assert hits[0].similarity == pytest.approx(1.0)


def test_upsert_rejects_mismatched_vectors() -> None:
    with pytest.raises(ValueError, match="shape"):
        InMemoryVectorIndex(dim=3).upsert([_entry("x", "a.x")], _vectors(unit(1, 0)))


def test_build_entries_keys_names_and_drops_empty_keys() -> None:
    entries = build_entries([("فروشگاه رفاه", "food.groceries"), ("ترمینال 12", "other")])

    assert entries == [IndexEntry(merchant_key("رفاه"), "فروشگاه رفاه", "food.groceries")]


def test_index_pairs_embeds_in_batches() -> None:
    embedder = TrigramEmbedder()
    index = InMemoryVectorIndex(embedder.dim)

    written = index_pairs(index, embedder, [(f"merchant {c}", "other") for c in "abcde"], batch=2)

    assert (written, len(index)) == (5, 5)
    assert [len(call) for call in embedder.calls] == [2, 2, 1]


def test_remove_drops_only_the_given_keys() -> None:
    index = InMemoryVectorIndex(2)
    a, b = _entry("a", "food.cafe"), _entry("b", "food")
    index.upsert([a, b], np.array([[1.0, 0.0], [0.0, 1.0]], dtype=np.float32))

    index.remove([a.merchant_key, merchant_key("unknown")])

    assert len(index) == 1
    (neighbours,) = index.search(np.array([[1.0, 0.0]], dtype=np.float32), 5)
    assert [n.entry for n in neighbours] == [b]
    index.upsert([a], np.array([[1.0, 0.0]], dtype=np.float32))  # rows stayed consistent
    assert index.search(np.array([[1.0, 0.0]], dtype=np.float32), 1)[0][0].entry == a

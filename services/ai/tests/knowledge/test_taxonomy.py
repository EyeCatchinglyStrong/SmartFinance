from typing import Any

import pytest

from smartfinance_ai.knowledge import CategoryKind, TaxonomyError, load_taxonomy
from smartfinance_ai.knowledge.taxonomy import FALLBACK_ID, parse_taxonomy


def _raw(*categories: dict[str, Any], migrations: dict[str, str] | None = None) -> dict[str, Any]:
    base = [{"id": "other", "kind": "any", "label_fa": "سایر", "label_en": "Other"}]
    return {"version": 9, "categories": [*categories, *base], "migrations": migrations or {}}


def _top(cid: str, kind: str = "expense") -> dict[str, Any]:
    return {"id": cid, "kind": kind, "label_fa": "x", "label_en": "x"}


def _leaf(cid: str) -> dict[str, Any]:
    return {"id": cid, "label_fa": "x", "label_en": "x"}


class TestBundledV1:
    def test_loads_and_is_valid(self) -> None:
        taxonomy = load_taxonomy(1)

        assert taxonomy.version == 1
        assert FALLBACK_ID in taxonomy
        assert len(taxonomy.leaves()) >= 40

    def test_leaves_inherit_kind(self) -> None:
        taxonomy = load_taxonomy(1)

        assert taxonomy.get("income.salary").kind is CategoryKind.INCOME
        assert taxonomy.get("food.groceries").kind is CategoryKind.EXPENSE
        assert taxonomy.get("transfer.internal").kind is CategoryKind.TRANSFER

    def test_every_top_level_has_an_other_or_leaves(self) -> None:
        taxonomy = load_taxonomy(1)
        parents = {c.id for c in taxonomy if not c.is_leaf} - {FALLBACK_ID}

        for parent in parents:
            assert any(c.parent_id == parent for c in taxonomy), parent

    def test_is_cached(self) -> None:
        assert load_taxonomy(1) is load_taxonomy(1)

    def test_unknown_version(self) -> None:
        with pytest.raises(TaxonomyError):
            load_taxonomy(999)


class TestValidation:
    def test_rejects_bad_id(self) -> None:
        with pytest.raises(TaxonomyError, match="invalid category id"):
            parse_taxonomy(_raw(_top("Food")))

    def test_rejects_three_levels(self) -> None:
        with pytest.raises(TaxonomyError, match="invalid category id"):
            parse_taxonomy(_raw(_top("food"), _leaf("food.a.b")))

    def test_rejects_duplicates(self) -> None:
        with pytest.raises(TaxonomyError, match="duplicate"):
            parse_taxonomy(_raw(_top("food"), _top("food")))

    def test_rejects_orphan_leaf(self) -> None:
        with pytest.raises(TaxonomyError, match="before its parent"):
            parse_taxonomy(_raw(_leaf("food.cafe")))

    def test_rejects_leaf_kind_conflicting_with_parent(self) -> None:
        leaf = {**_leaf("food.cafe"), "kind": "income"}
        with pytest.raises(TaxonomyError, match="conflicts"):
            parse_taxonomy(_raw(_top("food"), leaf))

    def test_accepts_leaf_kind_matching_parent(self) -> None:
        leaf = {**_leaf("food.cafe"), "kind": "expense"}

        taxonomy = parse_taxonomy(_raw(_top("food"), leaf))

        assert taxonomy.get("food.cafe").kind is CategoryKind.EXPENSE

    def test_requires_both_labels(self) -> None:
        with pytest.raises(TaxonomyError, match="label"):
            parse_taxonomy(_raw({"id": "food", "kind": "expense", "label_fa": "خوراک"}))

    def test_requires_fallback(self) -> None:
        with pytest.raises(TaxonomyError, match="fallback"):
            parse_taxonomy({"version": 1, "categories": [_top("food")]})


class TestMigrations:
    def test_resolve_follows_chains(self) -> None:
        taxonomy = parse_taxonomy(
            _raw(
                _top("food"), _leaf("food.cafe"), migrations={"coffee": "cafe", "cafe": "food.cafe"}
            )
        )

        assert taxonomy.resolve("food.cafe") == "food.cafe"
        assert taxonomy.resolve("coffee") == "food.cafe"
        assert taxonomy.resolve("nope") is None

    def test_rejects_migration_from_live_id(self) -> None:
        with pytest.raises(TaxonomyError, match="still exists"):
            parse_taxonomy(_raw(_top("food"), migrations={"food": "other"}))

    def test_rejects_dangling_target(self) -> None:
        with pytest.raises(TaxonomyError, match="does not exist"):
            parse_taxonomy(_raw(_top("food"), migrations={"old": "gone"}))

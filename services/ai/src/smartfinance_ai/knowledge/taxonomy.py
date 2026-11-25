"""Versioned global category taxonomy (ADR-0009).

Two levels with stable dotted ids (``food.groceries``). Every prediction the service
makes is an id from this taxonomy, which is what lets the LLM output be constrained
to an enum and lets corrections from all users improve one knowledge base.

Top-level categories carry a ``kind`` (income, expense, transfer, any). Leaves
inherit it and may repeat it (the generated catalog does), but never contradict it.
The cascade uses it to reject predictions that contradict the money direction,
e.g. a credit classified as groceries.
"""

import json
import re
from collections.abc import Iterator, Mapping
from dataclasses import dataclass
from enum import StrEnum
from functools import cache
from importlib import resources
from typing import Any

_ID = re.compile(r"^[a-z][a-z_]*(?:\.[a-z][a-z_]*)?$")
FALLBACK_ID = "other"


class TaxonomyError(ValueError):
    """The taxonomy file is malformed. Raised at load time, never at request time."""


class CategoryKind(StrEnum):
    INCOME = "income"
    EXPENSE = "expense"
    TRANSFER = "transfer"
    ANY = "any"


@dataclass(frozen=True, slots=True)
class Category:
    id: str
    kind: CategoryKind
    label_fa: str
    label_en: str

    @property
    def parent_id(self) -> str | None:
        head, _, tail = self.id.partition(".")
        return head if tail else None

    @property
    def is_leaf(self) -> bool:
        return self.parent_id is not None


class Taxonomy:
    def __init__(
        self, version: int, categories: list[Category], migrations: Mapping[str, str]
    ) -> None:
        self.version = version
        self._by_id = {c.id: c for c in categories}
        self._migrations = dict(migrations)

    def __contains__(self, category_id: object) -> bool:
        return category_id in self._by_id

    def __iter__(self) -> Iterator[Category]:
        return iter(self._by_id.values())

    def __len__(self) -> int:
        return len(self._by_id)

    def get(self, category_id: str) -> Category:
        return self._by_id[category_id]

    def ids(self) -> frozenset[str]:
        return frozenset(self._by_id)

    def leaves(self) -> list[Category]:
        return [c for c in self if c.is_leaf]

    def resolve(self, category_id: str) -> str | None:
        """Current id for ``category_id``, following migrations from older versions."""
        seen: set[str] = set()
        while category_id not in self._by_id:
            if category_id in seen or category_id not in self._migrations:
                return None
            seen.add(category_id)
            category_id = self._migrations[category_id]
        return category_id


def parse_taxonomy(raw: Mapping[str, Any]) -> Taxonomy:
    """Validate and build a taxonomy from its JSON structure."""
    try:
        version = int(raw["version"])
        entries = list(raw["categories"])
        migrations = dict(raw.get("migrations", {}))
    except (KeyError, TypeError, ValueError) as exc:
        raise TaxonomyError(f"malformed taxonomy header: {exc}") from exc

    kinds: dict[str, CategoryKind] = {}
    categories: list[Category] = []
    for entry in entries:
        cid = str(entry.get("id", ""))
        if not _ID.match(cid):
            raise TaxonomyError(f"invalid category id {cid!r}")
        if cid in kinds:
            raise TaxonomyError(f"duplicate category id {cid!r}")

        parent, _, _ = cid.partition(".")
        if parent != cid:
            if parent not in kinds:
                raise TaxonomyError(f"{cid!r} listed before its parent {parent!r}")
            kind = kinds[parent]
            if "kind" in entry and entry["kind"] != kind.value:
                raise TaxonomyError(
                    f"leaf {cid!r} kind {entry['kind']!r} conflicts with "
                    f"{parent!r} kind {kind.value!r}"
                )
        else:
            try:
                kind = CategoryKind(entry["kind"])
            except (KeyError, ValueError) as exc:
                raise TaxonomyError(f"top-level {cid!r} needs a valid kind") from exc

        label_fa, label_en = entry.get("label_fa"), entry.get("label_en")
        if not label_fa or not label_en:
            raise TaxonomyError(f"{cid!r} needs label_fa and label_en")

        kinds[cid] = kind
        categories.append(Category(cid, kind, str(label_fa), str(label_en)))

    if FALLBACK_ID not in kinds:
        raise TaxonomyError(f"taxonomy must contain the fallback category {FALLBACK_ID!r}")
    for old, new in migrations.items():
        if old in kinds:
            raise TaxonomyError(f"migration source {old!r} still exists")
        if new not in kinds and new not in migrations:
            raise TaxonomyError(f"migration target {new!r} does not exist")

    return Taxonomy(version, categories, migrations)


@cache
def load_taxonomy(version: int = 1) -> Taxonomy:
    """Load a bundled taxonomy version. Cached: taxonomies are immutable."""
    resource = resources.files("smartfinance_ai.knowledge") / "data" / f"taxonomy_v{version}.json"
    try:
        raw = json.loads(resource.read_text(encoding="utf-8"))
    except FileNotFoundError as exc:
        raise TaxonomyError(f"no bundled taxonomy version {version}") from exc
    taxonomy = parse_taxonomy(raw)
    if taxonomy.version != version:
        raise TaxonomyError(f"file for v{version} declares version {taxonomy.version}")
    return taxonomy

"""Global merchant dictionary: merchant key → category.

Authoritative in the AI service (architecture §9.1). Devices hold a snapshot and use
it as cascade level L2. The service uses it as its own dictionary level and serves
deltas through ``KnowledgeService.GetDictionaryDelta``.

Every change bumps a monotonically increasing version and is recorded on the entry,
so a device that has version N can be brought up to date with only the entries
changed after N. Removed entries are kept as tombstones for the same reason.

This in-memory implementation is the sprint-1 store. A Postgres-backed store with
the same interface replaces it once feedback promotion lands.
"""

import json
import threading
from collections.abc import Iterable
from dataclasses import dataclass
from enum import StrEnum
from importlib import resources
from typing import Protocol

from smartfinance_ai.knowledge.taxonomy import Taxonomy, TaxonomyError
from smartfinance_ai.normalization import MerchantKey, merchant_key


class EntrySource(StrEnum):
    CURATED = "curated"  # the bundled seed or an admin decision; votes never overwrite it
    PROMOTED = "promoted"  # k-anonymous user feedback (learning.feedback)


@dataclass(frozen=True, slots=True)
class DictionaryEntry:
    merchant_key: MerchantKey
    category_id: str
    version: int
    deleted: bool = False
    source: EntrySource = EntrySource.CURATED


@dataclass(frozen=True, slots=True)
class DictionaryDelta:
    entries: tuple[DictionaryEntry, ...]
    current_version: int
    full_snapshot: bool


class DictionaryStore(Protocol):
    """What the feedback aggregator writes to: this class, or the Postgres dictionary."""

    @property
    def taxonomy(self) -> Taxonomy: ...

    @property
    def version(self) -> int: ...

    def entry(self, key: MerchantKey) -> DictionaryEntry | None: ...

    def upsert(
        self, key: MerchantKey, category_id: str, source: EntrySource = EntrySource.CURATED
    ) -> DictionaryEntry | None: ...

    def remove(self, key: MerchantKey) -> DictionaryEntry | None: ...


class MerchantDictionary:
    def __init__(self, taxonomy: Taxonomy, *, tombstone_horizon: int = 10_000) -> None:
        self._taxonomy = taxonomy
        self._entries: dict[MerchantKey, DictionaryEntry] = {}
        self._version = 0
        # Callers older than (current - horizon) get a full snapshot, so tombstones
        # older than that could be compacted away.
        self._tombstone_horizon = tombstone_horizon
        self._lock = threading.Lock()

    @property
    def version(self) -> int:
        return self._version

    @property
    def taxonomy(self) -> Taxonomy:
        return self._taxonomy

    @property
    def taxonomy_version(self) -> int:
        return self._taxonomy.version

    def __len__(self) -> int:
        return sum(not e.deleted for e in self._entries.values())

    def lookup(self, key: MerchantKey) -> str | None:
        entry = self._entries.get(key)
        if entry is None or entry.deleted:
            return None
        return entry.category_id

    def entry(self, key: MerchantKey) -> DictionaryEntry | None:
        """The live entry for ``key``; tombstones count as absent."""
        entry = self._entries.get(key)
        return None if entry is None or entry.deleted else entry

    def upsert(
        self, key: MerchantKey, category_id: str, source: EntrySource = EntrySource.CURATED
    ) -> DictionaryEntry | None:
        """Set ``key`` to ``category_id``. Returns the new entry, or None if unchanged."""
        if not key:
            raise ValueError("empty merchant key")
        if category_id not in self._taxonomy:
            raise TaxonomyError(f"unknown category {category_id!r}")
        with self._lock:
            current = self._entries.get(key)
            if current is not None and not current.deleted and current.category_id == category_id:
                return None
            self._version += 1
            entry = DictionaryEntry(key, category_id, self._version, source=source)
            self._entries[key] = entry
            return entry

    def remove(self, key: MerchantKey) -> DictionaryEntry | None:
        with self._lock:
            current = self._entries.get(key)
            if current is None or current.deleted:
                return None
            self._version += 1
            entry = DictionaryEntry(
                key, current.category_id, self._version, deleted=True, source=current.source
            )
            self._entries[key] = entry
            return entry

    def delta(self, since_version: int) -> DictionaryDelta:
        with self._lock:
            entries = list(self._entries.values())
            current = self._version
        too_old = since_version <= 0 or since_version < current - self._tombstone_horizon
        if too_old or since_version > current:
            live = tuple(sorted((e for e in entries if not e.deleted), key=_by_version))
            return DictionaryDelta(live, current, full_snapshot=True)
        changed = tuple(sorted((e for e in entries if e.version > since_version), key=_by_version))
        return DictionaryDelta(changed, current, full_snapshot=False)

    def apply(self, delta: DictionaryDelta) -> None:
        """Follow an authoritative store, keeping its versions and tombstones."""
        with self._lock:
            for entry in delta.entries:
                self._entries[entry.merchant_key] = entry
            self._version = max(self._version, delta.current_version)

    def load(self, pairs: Iterable[tuple[str, str]]) -> int:
        """Bulk insert ``(merchant name, category_id)``. Returns entries changed."""
        changed = 0
        for name, category_id in pairs:
            key = merchant_key(name)
            if key and self.upsert(key, category_id) is not None:
                changed += 1
        return changed


def _by_version(entry: DictionaryEntry) -> int:
    return entry.version


@dataclass(frozen=True, slots=True)
class SeedMerchant:
    """One business with every spelling of its name."""

    names: tuple[str, ...]
    category_id: str
    # A kind of business («تاکسی») and not the name of one.
    is_generic: bool = False


def seed_entries(taxonomy_version: int, version: int = 1) -> list[SeedMerchant]:
    """The bundled curated seed."""
    resource = (
        resources.files("smartfinance_ai.knowledge") / "data" / f"merchant_seed_v{version}.json"
    )
    raw = json.loads(resource.read_text(encoding="utf-8"))
    if raw["taxonomy_version"] != taxonomy_version:
        raise TaxonomyError(
            f"seed targets taxonomy v{raw['taxonomy_version']}, dictionary uses v{taxonomy_version}"
        )
    return [
        SeedMerchant(tuple(entry["names"]), entry["category_id"], entry.get("generic", False))
        for entry in raw["entries"]
    ]


def seed_pairs(taxonomy_version: int, version: int = 1) -> list[tuple[str, str]]:
    """The seed as ``(merchant name, category_id)`` pairs, one for each spelling."""
    return [
        (name, merchant.category_id)
        for merchant in seed_entries(taxonomy_version, version)
        for name in merchant.names
    ]


def load_seed(dictionary: MerchantDictionary, version: int = 1) -> int:
    """Load the bundled curated seed into ``dictionary``."""
    return dictionary.load(seed_pairs(dictionary.taxonomy_version, version))

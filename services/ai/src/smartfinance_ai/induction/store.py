"""Skeletons, the formats they belong to, and the proposals made from them (018 T007, T019)."""

import threading
import uuid
from collections.abc import Mapping, Sequence
from dataclasses import dataclass
from datetime import datetime
from typing import Any, Protocol

from smartfinance_ai.induction.cluster import Member, cluster_id

# Read per cluster, newest first. A device gets few places, so none can crowd out the rest.
MAX_PER_DEVICE = 5
MAX_MEMBERS = 500


@dataclass(frozen=True, slots=True)
class Skeleton:
    """One masked message that passed the gate."""

    bank_id: str
    sender_id: str
    text: str  # placeholders in one spelling
    text_hash: str  # of the text as the device sent it
    shape_key: str
    contributor: str  # HMAC of the device id, in hex
    bundle_version: int
    at: datetime

    @property
    def cluster_id(self) -> str:
        return cluster_id(self.bank_id, self.shape_key)


@dataclass(frozen=True, slots=True)
class Proposal:
    proposal_id: uuid.UUID
    cluster_id: str
    pattern: str
    yaml: str
    provenance: Mapping[str, Any]  # INV-6
    at: datetime


class SkeletonStore(Protocol):
    def submit(self, skeletons: Sequence[Skeleton]) -> int:
        """Keep them and return how many were new. A device sends a text only once; the same
        text from another device is new, since devices are what k counts."""
        ...

    def members(self, cluster: str) -> list[Member]:
        """The newest skeletons of every device in a cluster. Empty if there is no such one."""
        ...

    def ready(self, k: int, now: datetime) -> list[str]:
        """Clusters that k devices reached, not muted and without an open proposal."""
        ...

    def add_proposal(self, proposal: Proposal) -> bool:
        """False if its cluster has an open one."""
        ...

    def reject(
        self, proposal_id: uuid.UUID, reason: str, *, muted_until: datetime, at: datetime
    ) -> bool:
        """Close a proposal and mute its cluster. False if there is no such proposal; one that
        was rejected before stays as it is."""
        ...

    def purge_before(self, cutoff: datetime) -> int:
        """Drop old skeletons, and clusters that nothing refers to. Returns the skeletons."""
        ...


@dataclass(slots=True)
class _Cluster:
    created_at: datetime
    skeletons: dict[tuple[str, str], Skeleton]
    muted_until: datetime | None = None


@dataclass(slots=True)
class _Kept:
    proposal: Proposal
    open: bool = True


class InMemorySkeletonStore:
    """For tests and local runs. ``storage.skeletons`` has the one for production."""

    def __init__(self) -> None:
        self._clusters: dict[str, _Cluster] = {}
        self._proposals: dict[uuid.UUID, _Kept] = {}
        self._lock = threading.Lock()

    def submit(self, skeletons: Sequence[Skeleton]) -> int:
        new = 0
        with self._lock:
            for skeleton in skeletons:
                cluster = self._clusters.setdefault(skeleton.cluster_id, _Cluster(skeleton.at, {}))
                key = (skeleton.contributor, skeleton.text_hash)
                if key not in cluster.skeletons:
                    cluster.skeletons[key] = skeleton
                    new += 1
        return new

    def members(self, cluster: str) -> list[Member]:
        with self._lock:
            found = self._clusters.get(cluster)
            newest = (
                sorted(found.skeletons.values(), key=lambda s: s.at, reverse=True) if found else []
            )
        places: dict[str, int] = {}
        ranked = []
        for skeleton in newest:
            place = places[skeleton.contributor] = places.get(skeleton.contributor, 0) + 1
            if place <= MAX_PER_DEVICE:
                ranked.append((place, skeleton))
        ranked.sort(key=lambda entry: entry[0])
        return [Member(s.text, s.contributor) for _, s in ranked[:MAX_MEMBERS]]

    def ready(self, k: int, now: datetime) -> list[str]:
        with self._lock:
            return sorted(
                name
                for name, cluster in self._clusters.items()
                if len({s.contributor for s in cluster.skeletons.values()}) >= k
                and (cluster.muted_until is None or cluster.muted_until <= now)
                and not self._has_open_proposal(name)
            )

    def add_proposal(self, proposal: Proposal) -> bool:
        with self._lock:
            if self._has_open_proposal(proposal.cluster_id):
                return False
            self._proposals[proposal.proposal_id] = _Kept(proposal)
            return True

    def reject(
        self, proposal_id: uuid.UUID, reason: str, *, muted_until: datetime, at: datetime
    ) -> bool:
        with self._lock:
            kept = self._proposals.get(proposal_id)
            if kept is None:
                return False
            if kept.open:
                kept.open = False
                self._clusters[kept.proposal.cluster_id].muted_until = muted_until
            return True

    def purge_before(self, cutoff: datetime) -> int:
        purged = 0
        with self._lock:
            for name, cluster in list(self._clusters.items()):
                old = [key for key, s in cluster.skeletons.items() if s.at < cutoff]
                for key in old:
                    del cluster.skeletons[key]
                purged += len(old)
                muted = cluster.muted_until is not None and cluster.muted_until >= cutoff
                if not (cluster.skeletons or muted or self._has_open_proposal(name)):
                    del self._clusters[name]
                    self._proposals = {
                        key: kept
                        for key, kept in self._proposals.items()
                        if kept.proposal.cluster_id != name
                    }
        return purged

    def _has_open_proposal(self, cluster: str) -> bool:
        return any(
            kept.open and kept.proposal.cluster_id == cluster for kept in self._proposals.values()
        )

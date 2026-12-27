"""Feedback aggregation and promotion into the global dictionary (architecture §7.4).

A correction reaches this module only when the user consented to improve the model,
and only as a merchant text, a category, and a pseudonymous contributor (an HMAC of
the user id computed by core). The merchant text goes through the PII gate again and
is reduced to its merchant key; the key and the vote are all that is stored.

Rules:

- One contributor holds one vote per merchant key; voting again replaces it. A single
  user cannot outvote anyone.
- A category is promoted when at least ``k`` distinct contributors chose it and they
  are at least ``min_agreement`` of everyone who voted on that merchant.
- Curated entries are never overwritten by votes. Disagreement with one goes to the
  admin queue, and so does a merchant with enough votes but no clear winner.
- A promoted entry follows the votes: a new winner replaces it, and it is removed
  when fewer than half of the current voters still support it.
- Every change is logged and reversible with ``revert``. Reverting also discards the
  merchant's votes, so promoting it again takes ``k`` new contributors.
- An admin decides a queued merchant with ``resolve_conflict``: a category becomes a curated
  entry, or the merchant is dismissed. Its votes are discarded here too, or the same votes
  would queue it again at once.
- The queue shows only merchants that at least ``k`` contributors vote on right now, with
  their current counts. Erasing users or ageing out votes can take a merchant below that;
  then an admin no longer sees it, and the retention purge removes it (INV-9).
- Deleting a user erases their votes. Entries they helped promote stay: a promoted
  entry is an aggregate of at least ``k`` people and identifies none of them.
"""

import logging
import re
from collections import Counter
from collections.abc import Callable, Mapping, Sequence
from dataclasses import dataclass, field, replace
from datetime import UTC, datetime
from enum import StrEnum
from typing import Protocol

from smartfinance_ai.knowledge.dictionary import DictionaryEntry, DictionaryStore, EntrySource
from smartfinance_ai.knowledge.taxonomy import FALLBACK_ID, TaxonomyError
from smartfinance_ai.normalization import MerchantKey, merchant_key
from smartfinance_ai.observability.metrics import FEEDBACK_OUTCOMES, PII_GATE_HITS
from smartfinance_ai.pipeline.cascade import MAX_MERCHANT_CHARS
from smartfinance_ai.privacy import redact, strip_placeholders
from smartfinance_ai.retrieval.embedding import embedding_text

logger = logging.getLogger(__name__)

# Rejects anything that is plainly not an HMAC (a phone number, a user id), so a core
# bug cannot put an identifier into this schema.
_CONTRIBUTOR = re.compile(r"^[0-9a-fA-F]{32,128}$")
_NO_KEY = MerchantKey("")
_REVERTED = "reverted"


def _now() -> datetime:
    return datetime.now(UTC)


@dataclass(frozen=True, slots=True)
class Feedback:
    merchant_text: str
    to_category: str
    contributor: str
    at: datetime = field(default_factory=_now)


class Outcome(StrEnum):
    IGNORED = "ignored"
    RECORDED = "recorded"
    PROMOTED = "promoted"
    DEMOTED = "demoted"
    CONFLICT = "conflict"


@dataclass(frozen=True, slots=True)
class DictionaryChange:
    """A change other components must follow, e.g. the retrieval index."""

    entry: DictionaryEntry
    # Embedding text of the merchant; empty for removals.
    text: str = ""


@dataclass(frozen=True, slots=True)
class SubmitResult:
    outcome: Outcome
    merchant_key: MerchantKey = _NO_KEY
    change: DictionaryChange | None = None


@dataclass(frozen=True, slots=True)
class Conflict:
    merchant_key: MerchantKey
    tally: Mapping[str, int]
    current_category: str | None
    at: datetime


@dataclass(frozen=True, slots=True)
class ConflictQueue:
    conflicts: tuple[Conflict, ...]
    has_more: bool


@dataclass(frozen=True, slots=True)
class Resolution:
    resolved: bool
    change: DictionaryChange | None = None


@dataclass(frozen=True, slots=True)
class PromotionRecord:
    merchant_key: MerchantKey
    previous_category: str | None
    new_category: str | None
    version: int
    at: datetime
    reason: str


class LearningStore(Protocol):
    def record_vote(self, key: MerchantKey, contributor: str, category: str, at: datetime) -> bool:
        """Returns False, and records nothing, for a contributor that was erased."""
        ...

    def tally(self, key: MerchantKey) -> Mapping[str, int]: ...

    def clear_votes(self, key: MerchantKey) -> None: ...

    def erase_contributor(self, contributor: str) -> int:
        """Delete a contributor's votes, and refuse the ones still on their way: feedback
        and deletions wait in different queues. Returns how many were deleted."""
        ...

    def purge_votes_before(self, cutoff: datetime) -> int: ...

    def add_conflict(self, conflict: Conflict) -> None:
        """Queue for admin review; one open conflict per merchant, latest tally wins."""
        ...

    def resolve_conflict(self, key: MerchantKey) -> None: ...

    def open_conflicts(self) -> Sequence[Conflict]: ...

    def log_promotion(self, record: PromotionRecord) -> None: ...

    def last_promotion(self, key: MerchantKey) -> PromotionRecord | None: ...


class InMemoryLearningStore:
    """For tests and local runs. ``storage.PostgresLearningStore`` is the production one."""

    def __init__(self) -> None:
        self._votes: dict[MerchantKey, dict[str, tuple[str, datetime]]] = {}
        self._erased: set[str] = set()
        self._conflicts: dict[MerchantKey, Conflict] = {}
        self._log: list[PromotionRecord] = []

    def record_vote(self, key: MerchantKey, contributor: str, category: str, at: datetime) -> bool:
        if contributor in self._erased:
            return False
        self._votes.setdefault(key, {})[contributor] = (category, at)
        return True

    def tally(self, key: MerchantKey) -> Mapping[str, int]:
        return Counter(category for category, _ in self._votes.get(key, {}).values())

    def clear_votes(self, key: MerchantKey) -> None:
        self._votes.pop(key, None)

    def erase_contributor(self, contributor: str) -> int:
        self._erased.add(contributor)
        erased = 0
        for votes in self._votes.values():
            if votes.pop(contributor, None) is not None:
                erased += 1
        return erased

    def purge_votes_before(self, cutoff: datetime) -> int:
        purged = 0
        for votes in self._votes.values():
            for contributor in [c for c, (_, at) in votes.items() if at < cutoff]:
                del votes[contributor]
                purged += 1
        return purged

    def add_conflict(self, conflict: Conflict) -> None:
        self._conflicts[conflict.merchant_key] = conflict

    def resolve_conflict(self, key: MerchantKey) -> None:
        self._conflicts.pop(key, None)

    def open_conflicts(self) -> Sequence[Conflict]:
        return list(self._conflicts.values())

    def log_promotion(self, record: PromotionRecord) -> None:
        self._log.append(record)

    def last_promotion(self, key: MerchantKey) -> PromotionRecord | None:
        return next((r for r in reversed(self._log) if r.merchant_key == key), None)


Listener = Callable[[DictionaryChange], None]


class FeedbackAggregator:
    def __init__(
        self,
        store: LearningStore,
        dictionary: DictionaryStore,
        *,
        k: int = 5,
        min_agreement: float = 0.8,
        listeners: Sequence[Listener] = (),
    ) -> None:
        if k < 1:
            raise ValueError("k must be at least 1")
        if not 0.5 < min_agreement <= 1.0:
            raise ValueError("min_agreement must be a majority")
        self._store = store
        self._dictionary = dictionary
        self._k = k
        self._min_agreement = min_agreement
        self._listeners = list(listeners)

    def submit(self, feedback: Feedback) -> SubmitResult:
        result = self._submit(feedback)
        FEEDBACK_OUTCOMES.labels(result.outcome).inc()
        return result

    def _submit(self, feedback: Feedback) -> SubmitResult:
        taxonomy = self._dictionary.taxonomy
        category = taxonomy.resolve(feedback.to_category)
        if category is None:
            logger.warning("feedback for unknown category", extra={"to": feedback.to_category})
            return SubmitResult(Outcome.IGNORED)
        if not _CONTRIBUTOR.fullmatch(feedback.contributor):
            logger.warning("feedback with a malformed contributor id")
            return SubmitResult(Outcome.IGNORED)

        redacted = redact(feedback.merchant_text[:MAX_MERCHANT_CHARS])
        if not redacted.clean:
            for kind, count in redacted.counts().items():
                PII_GATE_HITS.labels(kind).inc(count)
            # Counts only; the value is never logged (INV-2).
            logger.warning(
                "pii gate redacted feedback", extra={"pii_kinds": sorted(redacted.counts())}
            )
        key = merchant_key(strip_placeholders(redacted.text))
        if not key:
            return SubmitResult(Outcome.IGNORED)

        if not self._store.record_vote(key, feedback.contributor, category, feedback.at):
            return SubmitResult(Outcome.IGNORED)
        return self._evaluate(key, embedding_text(redacted.text), feedback.at)

    def revert(self, key: MerchantKey, *, at: datetime | None = None) -> DictionaryChange | None:
        """Undo the merchant's last promotion and discard its votes.

        Does nothing when there is no promotion to undo. A revert does not undo itself, so
        a repeated call, which an admin double-click or a client retry can produce, is safe.
        """
        at = at or _now()
        record = self._store.last_promotion(key)
        current = self._dictionary.entry(key)
        if (
            record is None
            or record.reason == _REVERTED
            or current is None
            or current.source is not EntrySource.PROMOTED
        ):
            return None
        self._store.clear_votes(key)
        self._store.resolve_conflict(key)
        if record.previous_category is None:
            entry = self._dictionary.remove(key)
        else:
            entry = self._dictionary.upsert(
                key, record.previous_category, source=EntrySource.PROMOTED
            )
        if entry is None:
            return None
        self._log(key, current.category_id, record.previous_category, entry.version, at, _REVERTED)
        return self._notify(DictionaryChange(entry))

    def conflict_queue(self, limit: int) -> ConflictQueue:
        """What an admin may see, oldest first, with the votes as they are now."""
        shown: list[Conflict] = []
        for conflict in self._store.open_conflicts():
            tally = self._store.tally(conflict.merchant_key)
            if sum(tally.values()) < self._k:
                continue
            if len(shown) == limit:
                return ConflictQueue(tuple(shown), has_more=True)
            shown.append(replace(conflict, tally=tally))
        return ConflictQueue(tuple(shown), has_more=False)

    def resolve_conflict(
        self, key: MerchantKey, category_id: str | None, *, at: datetime | None = None
    ) -> Resolution:
        """An admin's decision: ``category_id`` becomes a curated entry, or None dismisses."""
        category = None
        if category_id is not None:
            category = self._dictionary.taxonomy.resolve(category_id)
            if category is None or category == FALLBACK_ID:
                raise TaxonomyError(f"cannot resolve to category {category_id!r}")
        if all(c.merchant_key != key for c in self._store.open_conflicts()):
            return Resolution(resolved=False)

        change = None
        if category is not None:
            current = self._dictionary.entry(key)
            entry = self._dictionary.upsert(key, category, source=EntrySource.CURATED)
            if entry is not None:
                previous = current.category_id if current else None
                self._log(key, previous, category, entry.version, at or _now(), "resolved")
                change = self._notify(DictionaryChange(entry))
        self._store.clear_votes(key)
        # Last: if anything above fails, the merchant is still queued and can be retried.
        self._store.resolve_conflict(key)
        return Resolution(resolved=True, change=change)

    def forget_contributor(self, contributor: str) -> int:
        """``user.deleted``: remove every vote of this contributor."""
        return self._store.erase_contributor(contributor)

    def purge_before(self, cutoff: datetime) -> int:
        """Retention: votes older than ``cutoff`` are deleted (§9.1, 180 days). Queued merchants
        too few contributors still vote on leave the queue with them."""
        purged = self._store.purge_votes_before(cutoff)
        for conflict in self._store.open_conflicts():
            if sum(self._store.tally(conflict.merchant_key).values()) < self._k:
                self._store.resolve_conflict(conflict.merchant_key)
        return purged

    # ------------------------------------------------------------------ rule

    def _evaluate(self, key: MerchantKey, text: str, at: datetime) -> SubmitResult:
        tally = self._store.tally(key)
        total = sum(tally.values())
        winner, votes = max(tally.items(), key=lambda kv: (kv[1], kv[0]))
        current = self._dictionary.entry(key)
        qualifies = (
            votes >= self._k and votes / total >= self._min_agreement and winner != FALLBACK_ID
        )

        if qualifies:
            if current is None:
                return self._promote(key, None, winner, text, at)
            if current.category_id == winner:
                self._store.resolve_conflict(key)
                return SubmitResult(Outcome.RECORDED, key)
            if current.source is EntrySource.CURATED:
                return self._conflict(key, tally, current.category_id, at)
            return self._promote(key, current.category_id, winner, text, at)

        if current is not None and current.source is EntrySource.PROMOTED:
            support = tally.get(current.category_id, 0)
            if total >= self._k and support / total < 0.5:
                return self._demote(key, current, tally, at)
            return SubmitResult(Outcome.RECORDED, key)

        if total >= self._k and current is None:
            return self._conflict(key, tally, None, at)
        return SubmitResult(Outcome.RECORDED, key)

    def _promote(
        self, key: MerchantKey, previous: str | None, category: str, text: str, at: datetime
    ) -> SubmitResult:
        entry = self._dictionary.upsert(key, category, source=EntrySource.PROMOTED)
        if entry is None:  # another writer got there first
            return SubmitResult(Outcome.RECORDED, key)
        self._store.resolve_conflict(key)
        self._log(key, previous, category, entry.version, at, "promoted")
        logger.info("merchant promoted", extra={"version": entry.version, "category": category})
        return SubmitResult(Outcome.PROMOTED, key, self._notify(DictionaryChange(entry, text)))

    def _demote(
        self, key: MerchantKey, current: DictionaryEntry, tally: Mapping[str, int], at: datetime
    ) -> SubmitResult:
        entry = self._dictionary.remove(key)
        if entry is None:
            return SubmitResult(Outcome.RECORDED, key)
        self._store.add_conflict(Conflict(key, dict(tally), None, at))
        self._log(key, current.category_id, None, entry.version, at, "demoted")
        logger.info("merchant demoted", extra={"version": entry.version})
        return SubmitResult(Outcome.DEMOTED, key, self._notify(DictionaryChange(entry)))

    def _conflict(
        self, key: MerchantKey, tally: Mapping[str, int], current: str | None, at: datetime
    ) -> SubmitResult:
        self._store.add_conflict(Conflict(key, dict(tally), current, at))
        return SubmitResult(Outcome.CONFLICT, key)

    def _log(
        self,
        key: MerchantKey,
        previous: str | None,
        new: str | None,
        version: int,
        at: datetime,
        reason: str,
    ) -> None:
        self._store.log_promotion(PromotionRecord(key, previous, new, version, at, reason))

    def _notify(self, change: DictionaryChange) -> DictionaryChange:
        for listener in self._listeners:
            try:
                listener(change)
            except Exception:
                # The dictionary already changed; a listener catches up on restart.
                logger.exception("dictionary listener failed")
        return change

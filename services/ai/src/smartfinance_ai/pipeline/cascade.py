"""Confidence-gated classification cascade (ADR-0005).

For each batch:

1. Validate the request and hold every item to the PII gate. One that fails gets no
   answer and leaves no trace; the rest get their merchant key.
2. Ask each level, cheapest first, about the items still unresolved. A candidate is
   kept only if its category exists in the taxonomy and fits the money direction.
3. An item is resolved as soon as a candidate reaches ``t_auto``, or the cache has the
   answer of an earlier request that went all the way to the LLM. Otherwise the best
   candidate across all levels wins.
4. Map the best confidence to a decision, and let learning levels record the answers
   worth keeping.

A level that fails or times out is skipped, so the cascade degrades instead of
failing (QA-6).
"""

import asyncio
import logging
from collections import Counter
from collections.abc import Mapping, Sequence
from dataclasses import dataclass, replace

from smartfinance_ai.knowledge import CategoryKind, Taxonomy
from smartfinance_ai.normalization import MerchantKey, merchant_key
from smartfinance_ai.observability.metrics import (
    CASCADE_THRESHOLD,
    CLASSIFY_PREDICTIONS,
    LEVEL_DURATION,
    LEVEL_FAILURES,
    PREDICTION_CONFIDENCE,
)
from smartfinance_ai.observability.tracing import mark_failed, span
from smartfinance_ai.pipeline.call_log import CallLog
from smartfinance_ai.pipeline.levels import ClassificationLevel, LearningLevel
from smartfinance_ai.pipeline.types import (
    Alternative,
    Candidate,
    Decision,
    Direction,
    Item,
    Level,
    Prediction,
    PreparedItem,
)
from smartfinance_ai.privacy import Stage, pii_gate, redact, strip_placeholders

logger = logging.getLogger(__name__)

MAX_ALTERNATIVES = 3

# Longest merchant text the pipeline looks at. Real merchant strings are far shorter.
# Cutting before the PII gate is safe: a number split by the cut leaves a fragment
# the gate still finds, or one too short to identify anything.
MAX_MERCHANT_CHARS = 200

ALLOWED_KINDS: dict[Direction, frozenset[CategoryKind]] = {
    Direction.DEBIT: frozenset({CategoryKind.EXPENSE, CategoryKind.TRANSFER, CategoryKind.ANY}),
    Direction.CREDIT: frozenset({CategoryKind.INCOME, CategoryKind.TRANSFER, CategoryKind.ANY}),
    Direction.UNSPECIFIED: frozenset(CategoryKind),
}


class InvalidBatchError(ValueError):
    """The request itself is wrong (maps to gRPC INVALID_ARGUMENT)."""


@dataclass(frozen=True, slots=True)
class Thresholds:
    auto: float
    suggest: float

    def __post_init__(self) -> None:
        if not 0.0 <= self.suggest < self.auto <= 1.0:
            raise ValueError("need 0 <= suggest < auto <= 1")

    def decide(self, confidence: float) -> Decision:
        if confidence >= self.auto:
            return Decision.AUTO_ACCEPT
        if confidence >= self.suggest:
            return Decision.SUGGEST
        return Decision.UNCATEGORIZED


class Cascade:
    def __init__(
        self,
        levels: Sequence[ClassificationLevel],
        taxonomy: Taxonomy,
        thresholds: Thresholds,
        *,
        max_batch_items: int = 50,
        level_timeout_s: float = 6.0,
        call_log: CallLog | None = None,
    ) -> None:
        self._levels = list(levels)
        self._taxonomy = taxonomy
        self.set_thresholds(thresholds)
        self._max_batch_items = max_batch_items
        self._level_timeout_s = level_timeout_s
        self._call_log = call_log

    @property
    def taxonomy(self) -> Taxonomy:
        return self._taxonomy

    @property
    def levels(self) -> Sequence[ClassificationLevel]:
        return tuple(self._levels)

    @property
    def thresholds(self) -> Thresholds:
        return self._thresholds

    def set_thresholds(self, thresholds: Thresholds) -> None:
        """Takes effect from the next batch."""
        self._thresholds = thresholds
        CASCADE_THRESHOLD.labels("auto").set(thresholds.auto)
        CASCADE_THRESHOLD.labels("suggest").set(thresholds.suggest)

    async def classify(self, items: Sequence[Item], *, allow_llm: bool = True) -> list[Prediction]:
        """``allow_llm=False`` stops before the LLM: the caller may not spend its budget."""
        with span("cascade.classify", attributes={"cascade.items": len(items)}) as current:
            predictions = await self._classify(items, allow_llm)
            for level, count in Counter(str(p.level) for p in predictions).items():
                current.set_attribute(f"cascade.answered.{level}", count)
            return predictions

    async def _classify(self, items: Sequence[Item], allow_llm: bool) -> list[Prediction]:
        # One batch decides by one pair of thresholds, even if a reload lands halfway.
        thresholds = self._thresholds
        self._validate(items)
        prepared = [p for p in map(self.prepare, items) if p is not None]
        best: dict[str, Candidate] = {}
        found_by: dict[str, list[Candidate]] = {p.item_id: [] for p in prepared}

        pending = list(prepared)
        for level in self._levels:
            if not pending:
                break
            if level.level is Level.LLM and not allow_llm:
                continue
            candidates = await self._ask(level, pending)
            still_pending: list[PreparedItem] = []
            for item in pending:
                candidate = self._accept(item, candidates.get(item.item_id))
                if candidate is not None:
                    found_by[item.item_id].append(candidate)
                    if candidate.confidence > best.get(item.item_id, _ZERO).confidence:
                        best[item.item_id] = candidate
                sure = best.get(item.item_id, _ZERO).confidence >= thresholds.auto
                if not sure and not (candidate is not None and candidate.final):
                    still_pending.append(item)
            pending = still_pending

        await self._teach(prepared, found_by, thresholds)
        answers = [
            self._predict(p, best.get(p.item_id), found_by[p.item_id], thresholds) for p in prepared
        ]
        if self._call_log is not None:
            self._call_log.record(prepared, answers)
        answered = {answer.item_id: answer for answer in answers}
        predictions = [answered.get(item.item_id) or _blocked(item) for item in items]
        for prediction in predictions:
            CLASSIFY_PREDICTIONS.labels(prediction.level, prediction.decision).inc()
            PREDICTION_CONFIDENCE.labels(prediction.level).observe(prediction.confidence)
        return predictions

    # ------------------------------------------------------------------ steps

    def _validate(self, items: Sequence[Item]) -> None:
        if len(items) > self._max_batch_items:
            raise InvalidBatchError(f"at most {self._max_batch_items} items per request")
        ids = [item.item_id for item in items]
        if any(not i for i in ids):
            raise InvalidBatchError("item_id must not be empty")
        if len(set(ids)) != len(ids):
            raise InvalidBatchError("item_id must be unique within a request")

    def prepare(self, item: Item) -> PreparedItem | None:
        """What every level receives, or None when the PII gate blocks the item."""
        text = item.merchant_text[:MAX_MERCHANT_CHARS]
        if not pii_gate.passes(text, Stage.CLASSIFY):
            return None
        text = redact(text).text
        key = merchant_key(strip_placeholders(text))
        if not key and item.merchant_key:
            # As if it were the text. A level that read one and an answer kept under the other
            # would let any caller file its own answer under a merchant everybody shares.
            return self.prepare(replace(item, merchant_text=item.merchant_key, merchant_key=""))
        return PreparedItem(item, text, key)

    async def _ask(
        self, level: ClassificationLevel, items: Sequence[PreparedItem]
    ) -> Mapping[str, Candidate]:
        with (
            span(
                "cascade.level",
                attributes={"cascade.level": str(level.level), "cascade.items": len(items)},
            ) as current,
            LEVEL_DURATION.labels(level.level).time(),
        ):
            try:
                answers = await asyncio.wait_for(level.classify(items), self._level_timeout_s)
            except TimeoutError:
                mark_failed(current, "timeout")
                LEVEL_FAILURES.labels(level.level, "timeout").inc()
                logger.warning("cascade level timed out", extra={"cascade_level": level.level})
            except Exception as exc:
                mark_failed(current, type(exc).__name__)
                LEVEL_FAILURES.labels(level.level, "error").inc()
                logger.exception("cascade level failed", extra={"cascade_level": level.level})
            else:
                current.set_attribute("cascade.answered", len(answers))
                return answers
        return {}

    def _accept(self, item: PreparedItem, candidate: Candidate | None) -> Candidate | None:
        """Keep a candidate only if it is a live taxonomy id that fits the direction."""
        if candidate is None:
            return None
        resolved = self._taxonomy.resolve(candidate.category_id)
        if resolved is None:
            logger.warning(
                "level returned unknown category",
                extra={"cascade_level": candidate.level, "category_id": candidate.category_id},
            )
            return None
        kind = self._taxonomy.get(resolved).kind
        if kind not in ALLOWED_KINDS[item.item.direction]:
            logger.info(
                "candidate contradicts direction",
                extra={"cascade_level": candidate.level, "category_id": resolved},
            )
            return None
        if resolved != candidate.category_id:
            candidate = _replace_category(candidate, resolved)
        return candidate

    async def _teach(
        self,
        prepared: Sequence[PreparedItem],
        found_by: Mapping[str, Sequence[Candidate]],
        thresholds: Thresholds,
    ) -> None:
        for position, level in enumerate(self._levels):
            if not isinstance(level, LearningLevel):
                continue
            # Only what the levels after it said. Those before it are asked every time anyway,
            # so that a change in the dictionary shows at once.
            later = {lv.level for lv in self._levels[position + 1 :]}
            lessons: list[tuple[PreparedItem, Candidate]] = []
            for item in prepared:
                said = [c for c in found_by[item.item_id] if c.level in later]
                answer = max(said, key=lambda c: c.confidence, default=_ZERO)
                final = any(c.level is Level.LLM for c in said)
                if final or answer.confidence >= thresholds.auto:
                    others = _alternatives(answer, said)
                    lessons.append((item, replace(answer, alternatives=others, final=final)))
            if not lessons:
                continue
            try:
                await level.learn(lessons)
            except Exception:
                logger.exception(
                    "cascade level failed to learn", extra={"cascade_level": level.level}
                )

    def _predict(
        self,
        item: PreparedItem,
        best: Candidate | None,
        found: Sequence[Candidate],
        thresholds: Thresholds,
    ) -> Prediction:
        if best is None:
            return Prediction(item.item_id, item.merchant_key, Decision.UNCATEGORIZED, Level.NONE)

        decision = thresholds.decide(best.confidence)
        alternatives = _alternatives(best, found)
        if decision is Decision.UNCATEGORIZED:
            # Too weak to suggest; still expose the guess as an alternative.
            guess = (Alternative(best.category_id, best.confidence),)
            return Prediction(
                item.item_id,
                item.merchant_key,
                decision,
                Level.NONE,
                alternatives=(guess + alternatives)[:MAX_ALTERNATIVES],
            )
        return Prediction(
            item_id=item.item_id,
            merchant_key=item.merchant_key,
            decision=decision,
            level=best.level,
            category_id=best.category_id,
            confidence=best.confidence,
            model_id=best.model_id,
            prompt_version=best.prompt_version,
            alternatives=alternatives,
        )


_ZERO = Candidate(category_id="", confidence=0.0, level=Level.NONE)


def _blocked(item: Item) -> Prediction:
    return Prediction(
        item.item_id,
        MerchantKey(""),
        Decision.UNCATEGORIZED,
        Level.NONE,
        pii_gate_blocked=True,
    )


def _replace_category(candidate: Candidate, category_id: str) -> Candidate:
    return replace(candidate, category_id=category_id)


def _alternatives(best: Candidate, found: Sequence[Candidate]) -> tuple[Alternative, ...]:
    """Other categories proposed by any level, best first, without the winner."""
    scores: dict[str, float] = {}
    pool = [Alternative(c.category_id, c.confidence) for c in found]
    pool += list(best.alternatives)
    for alt in pool:
        if alt.category_id != best.category_id:
            scores[alt.category_id] = max(scores.get(alt.category_id, 0.0), alt.confidence)
    ranked = sorted(scores.items(), key=lambda kv: kv[1], reverse=True)
    return tuple(Alternative(cid, conf) for cid, conf in ranked[:MAX_ALTERNATIVES])

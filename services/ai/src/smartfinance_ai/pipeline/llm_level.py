"""Cascade level L5: LLM classification (architecture §8.3).

Items are sent in small batches so the taxonomy, which dominates the prompt, is
paid for once per batch instead of once per item. Inside a batch, identical
merchants with the same direction are sent once. Batches run concurrently: a full
request takes about one call, not one call per batch. Batches still running at
``deadline_s`` are dropped and the finished ones kept, so one slow call does not
cost the whole request its answers.

When an ``ExampleSource`` is given, each merchant goes out with its closest labeled
merchants as evidence (the RAG step of architecture §8.3). The catalog is public
knowledge, nothing from another user's transactions. A failing source only costs
the examples, never the classification.

Safety properties:
- The output schema restricts ``category_id`` to an enum of taxonomy ids, so the
  model cannot invent a category. Answers are still re-validated.
- Merchant text is JSON-encoded inside the user message and declared as data
  (prompt-injection posture, architecture §11.1). The model has no tools; the worst
  outcome of an injection is one wrong category, which calibration and the review
  queue absorb.
- Item ids are replaced by batch-local references; nothing request-specific leaves.
"""

import asyncio
import json
import logging
from collections.abc import Mapping, Sequence
from typing import Any, Protocol

from smartfinance_ai.knowledge import Taxonomy
from smartfinance_ai.llm import CompletionRequest, LlmGateway, LlmUnavailableError, Message
from smartfinance_ai.pipeline.calibration import LLM_PRIOR, Calibrator
from smartfinance_ai.pipeline.types import Candidate, Example, Level, PreparedItem
from smartfinance_ai.prompts import Prompt, load_prompt

logger = logging.getLogger(__name__)


class ExampleSource(Protocol):
    async def examples(
        self, items: Sequence[PreparedItem], limit: int
    ) -> Mapping[str, Sequence[Example]]:
        """Labeled merchants similar to each item, keyed by ``item_id``, closest first."""
        ...


def _output_schema(category_ids: Sequence[str]) -> dict[str, Any]:
    return {
        "type": "object",
        "properties": {
            "results": {
                "type": "array",
                "items": {
                    "type": "object",
                    "properties": {
                        "ref": {"type": "string"},
                        "category_id": {"type": "string", "enum": list(category_ids)},
                        "confidence": {"type": "number"},
                    },
                    "required": ["ref", "category_id", "confidence"],
                    "additionalProperties": False,
                },
            }
        },
        "required": ["results"],
        "additionalProperties": False,
    }


class LlmLevel:
    def __init__(
        self,
        gateway: LlmGateway,
        taxonomy: Taxonomy,
        *,
        batch_size: int = 10,
        calibrator: Calibrator = LLM_PRIOR,
        prompt: Prompt | None = None,
        deadline_s: float | None = None,
        examples: ExampleSource | None = None,
        few_shot_k: int = 3,
    ) -> None:
        self._gateway = gateway
        self._taxonomy = taxonomy
        self._batch_size = batch_size
        self._deadline_s = deadline_s
        self._examples = examples
        self._few_shot_k = few_shot_k
        self._calibrate = calibrator
        self._prompt = prompt or load_prompt("classify")
        ids = sorted(taxonomy.ids())
        self._schema = _output_schema(ids)
        self._categories_text = "\n".join(
            f"- {c.id}: {c.label_en} / {c.label_fa}" for c in sorted(taxonomy, key=lambda c: c.id)
        )

    @property
    def level(self) -> Level:
        return Level.LLM

    async def classify(self, items: Sequence[PreparedItem]) -> Mapping[str, Candidate]:
        if not self._gateway.enabled:
            return {}

        # One representative per (merchant text, direction); the others share its answer.
        groups: dict[tuple[str, str], list[PreparedItem]] = {}
        for item in items:
            if item.merchant_key:  # no key: nothing but PII placeholders to classify
                groups.setdefault((item.merchant_text, item.item.direction), []).append(item)
        unique = list(groups.values())
        batches = [
            unique[start : start + self._batch_size]
            for start in range(0, len(unique), self._batch_size)
        ]
        if not batches:
            return {}

        examples = await self._find_examples([members[0] for members in unique])
        tasks = [asyncio.create_task(self._classify_batch(batch, examples)) for batch in batches]
        try:
            await asyncio.wait(tasks, timeout=self._deadline_s)
        finally:
            for task in tasks:
                task.cancel()

        answers: dict[str, Candidate] = {}
        for batch, task in zip(batches, tasks, strict=True):
            if not task.done() or task.cancelled():
                logger.warning("llm batch dropped at deadline", extra={"items": len(batch)})
                continue
            if task.exception() is not None:
                logger.error("llm batch failed", exc_info=task.exception())
                continue
            for members, candidate in zip(batch, task.result(), strict=True):
                if candidate is not None:
                    for item in members:
                        answers[item.item_id] = candidate
        return answers

    async def _find_examples(
        self, items: Sequence[PreparedItem]
    ) -> Mapping[str, Sequence[Example]]:
        if self._examples is None or self._few_shot_k <= 0:
            return {}
        try:
            return await self._examples.examples(items, self._few_shot_k)
        except Exception:
            logger.exception("few-shot examples unavailable")
            return {}

    def build_request(
        self,
        batch: Sequence[Sequence[PreparedItem]],
        examples: Mapping[str, Sequence[Example]] | None = None,
    ) -> CompletionRequest:
        payload: list[dict[str, Any]] = []
        for index, members in enumerate(batch):
            entry: dict[str, Any] = {
                "ref": str(index),
                "merchant": members[0].merchant_text,
                "direction": str(members[0].item.direction),
                "type": str(members[0].item.transaction_type),
                "magnitude": members[0].item.amount_bucket,
            }
            similar = (examples or {}).get(members[0].item_id)
            if similar:
                entry["similar"] = [
                    {"merchant": e.merchant, "category_id": e.category_id} for e in similar
                ]
            payload.append(entry)
        items_json = json.dumps(payload, ensure_ascii=False, indent=1)
        return CompletionRequest(
            messages=(
                Message(
                    "system", self._prompt.system.replace("{categories}", self._categories_text)
                ),
                Message("user", self._prompt.user.replace("{items}", items_json)),
            ),
            json_schema=self._schema,
            schema_name="transaction_categories",
            max_output_tokens=40 * len(batch) + 20,
        )

    async def _classify_batch(
        self,
        batch: Sequence[Sequence[PreparedItem]],
        examples: Mapping[str, Sequence[Example]] | None = None,
    ) -> list[Candidate | None]:
        try:
            result = await self._gateway.complete(self.build_request(batch, examples))
        except LlmUnavailableError as exc:
            logger.info("llm level skipped", extra={"reason": str(exc), "items": len(batch)})
            return [None] * len(batch)

        out: list[Candidate | None] = [None] * len(batch)
        for row in result.data.get("results", []):
            parsed = self._parse_row(row, len(batch))
            if parsed is not None:
                index, category_id, raw = parsed
                out[index] = Candidate(
                    category_id=category_id,
                    confidence=self._calibrate(raw),
                    level=Level.LLM,
                    model_id=result.model_id,
                    prompt_version=self._prompt.ref,
                    raw_score=raw,
                )
        missing = sum(c is None for c in out)
        if missing:
            logger.warning("llm answer incomplete", extra={"missing": missing, "batch": len(batch)})
        return out

    def _parse_row(self, row: Any, batch_len: int) -> tuple[int, str, float] | None:
        try:
            index = int(row["ref"])
            category_id = str(row["category_id"])
            raw = float(row["confidence"])
        except (KeyError, TypeError, ValueError):
            return None
        if not 0 <= index < batch_len or category_id not in self._taxonomy:
            return None
        return index, category_id, raw

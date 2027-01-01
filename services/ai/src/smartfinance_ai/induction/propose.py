"""Proposes a template for every format that enough phones sent (018 T020, research R7).

::

    claim a format ──> what is open? ──> LLM ──> pattern ──> draft ──> proposal + event
                            │             │         │          │
                            └──────────── refused ─┴──────────┘ until twice as many phones sent it

The LLM never sees a word that fewer than k devices sent, and never writes one: see
``pattern``. Nothing here publishes either. Core keeps the proposal for an admin, who tests,
edits and signs it.

The proposal, the event about it, and the note that the format was tried are one transaction.
"""

import asyncio
import json
import logging
from collections.abc import Callable, Mapping, Sequence
from contextlib import AbstractContextManager, nullcontext
from datetime import UTC, datetime, timedelta
from typing import Any

from smartfinance.ai.v1 import admin_pb2, types_pb2
from smartfinance_ai.induction.cluster import Member, parts, representative
from smartfinance_ai.induction.draft import draft
from smartfinance_ai.induction.pattern import (
    TYPES,
    Meaning,
    NoTemplateError,
    Reading,
    build,
    confidence,
    open_places,
)
from smartfinance_ai.induction.placeholders import NUM, TEXT
from smartfinance_ai.induction.rows import agreeing, rows_of
from smartfinance_ai.induction.store import Claim, Proposal, SkeletonStore
from smartfinance_ai.llm import (
    CompletionRequest,
    CompletionResult,
    LlmGateway,
    LlmUnavailableError,
    Message,
)
from smartfinance_ai.observability.metrics import TEMPLATE_PROPOSALS
from smartfinance_ai.observability.tracing import span
from smartfinance_ai.prompts import Prompt, load_prompt
from smartfinance_ai.workers.events import TEMPLATE_PROPOSED, CloudEvent, new_event, uuid7
from smartfinance_ai.workers.outbox_relay import Outbox

logger = logging.getLogger(__name__)

# How long a format belongs to one worker. Also how long one waits that the LLM had no answer
# for: others get their turn first, in case it is the format that no provider takes.
LEASE = timedelta(minutes=10)
MAX_SAMPLES = 5
# More open parts than any bank message has. Each costs tokens.
MAX_OPEN_PARTS = 12

_CHOICES: Mapping[str, tuple[Meaning, ...]] = {
    TEXT: (Meaning.WORDING, Meaning.MERCHANT, Meaning.PERSON, Meaning.OTHER),
    NUM: (Meaning.ACCOUNT, Meaning.REFERENCE, Meaning.OTHER),
}


class Question:
    """What to ask the LLM about a format, and what its answer means."""

    def __init__(self, members: Sequence[Member], k: int) -> None:
        self.rows = rows_of(members)
        places = open_places(self.rows)
        if len(places) > MAX_OPEN_PARTS:
            raise NoTemplateError("too many open parts")
        self._keys = [cell.key for cell in agreeing(self.rows)[0].cells]
        self._numbers = {place: str(n) for n, place in enumerate(places, 1)}
        shown = (self._show(sample.text) for sample in representative(members, k, MAX_SAMPLES))
        self._samples = [text for text in shown if text]
        if not self._samples:
            raise NoTemplateError("no sample that may be shown")

    def request(self, prompt: Prompt) -> CompletionRequest:
        samples = json.dumps(self._samples, ensure_ascii=False, indent=1)
        return CompletionRequest(
            messages=(
                Message("system", prompt.system),
                Message("user", prompt.user.replace("{samples}", samples)),
            ),
            json_schema=self._schema(),
            schema_name="bank_message_format",
            max_output_tokens=300,
        )

    def reading(self, answer: Mapping[str, Any]) -> Reading:
        """Takes nothing on trust, since not every provider keeps to the schema."""
        if answer.get("is_transaction") is not True:
            raise NoTemplateError("not a transaction")
        kind, said = answer.get("type"), answer.get("parts")
        meanings = {}
        for place, number in self._numbers.items():
            meaning = said.get(number) if isinstance(said, dict) else None
            possible = [choice for choice in _CHOICES[self._keys[place]] if choice == meaning]
            meanings[place] = possible[0] if possible else Meaning.OTHER
        return Reading(
            kind if isinstance(kind, str) and kind in TYPES else "other",
            str(answer.get("direction")),
            meanings,
        )

    def _show(self, text: str) -> str:
        """A sample with its open parts numbered, if it has the same parts as the others."""
        *found, end = parts(text)
        if [part.key for part in found] != self._keys:
            return ""
        shown = ""
        for place, part in enumerate(found):
            number = self._numbers.get(place)
            shown += part.before + (f"[{number}: {part.text}]" if number else part.text)
        return shown + end.before

    def _schema(self) -> dict[str, Any]:
        properties: dict[str, Any] = {
            "is_transaction": {"type": "boolean"},
            "type": {"type": "string", "enum": list(TYPES)},
            "direction": {"type": "string", "enum": ["debit", "credit", "unclear"]},
        }
        if self._numbers:
            properties["parts"] = _object(
                {
                    number: {"type": "string", "enum": [*map(str, _CHOICES[self._keys[place]])]}
                    for place, number in self._numbers.items()
                }
            )
        return _object(properties)


class TemplateProposer:
    """``k`` is how many devices have to send a format before anybody looks at it."""

    def __init__(
        self,
        store: SkeletonStore,
        outbox: Outbox,
        gateway: LlmGateway,
        *,
        k: int,
        transaction: Callable[[], AbstractContextManager[None]] = nullcontext,
        prompt: Prompt | None = None,
    ) -> None:
        self._store = store
        self._outbox = outbox
        self._gateway = gateway
        self._k = k
        self._transaction = transaction
        self._prompt = prompt or load_prompt("template_induction")

    async def run_once(self, now: datetime | None = None) -> int:
        """Try every format that is due. Returns how many proposals came of it."""
        made = 0
        while self._gateway.enabled:
            at = now or datetime.now(UTC)
            claim = await asyncio.to_thread(self._store.claim, self._k, now=at, until=at + LEASE)
            if claim is None:
                break
            try:
                outcome = await self._try(claim, at)
            except LlmUnavailableError as exc:
                logger.warning("template induction waits for the LLM", extra={"reason": str(exc)})
                outcome = "unavailable"
            TEMPLATE_PROPOSALS.labels(outcome).inc()
            made += outcome == "proposed"
            if outcome == "unavailable":
                break  # the next format would not get an answer either
        return made

    async def _try(self, claim: Claim, at: datetime) -> str:
        """Returns what came of it."""
        about = {"cluster": claim.cluster_id, "devices": claim.devices}
        with span("induction.propose", attributes={"induction.devices": claim.devices}) as current:
            try:
                question = await asyncio.to_thread(self._question, claim)
                answer = await self._gateway.complete(question.request(self._prompt))
                proposed = await asyncio.to_thread(self._proposal, claim, question, answer, at)
            except NoTemplateError as exc:
                logger.info("no template for a format", extra={**about, "reason": str(exc)})
                tried = await asyncio.to_thread(self._store.attempted, claim)
                outcome = "refused" if tried else "lost"
            else:
                kept = await asyncio.to_thread(self._keep, claim, *proposed)
                outcome = "proposed" if kept else "lost"
                logger.info("template proposal", extra={**about, "outcome": outcome})
            current.set_attribute("induction.outcome", outcome)
            return outcome

    def _question(self, claim: Claim) -> Question:
        return Question(self._store.members(claim.cluster_id), self._k)

    def _proposal(
        self, claim: Claim, question: Question, answer: CompletionResult, at: datetime
    ) -> tuple[Proposal, CloudEvent]:
        reading = question.reading(answer.data)
        template = build(question.rows, reading, self._k)
        confidence_bp = round(confidence(question.rows, reading, self._k) * 10_000)
        proposal = Proposal(
            proposal_id=uuid7(),
            cluster_id=claim.cluster_id,
            pattern=template.pattern,
            yaml=draft(template, claim.bank_id, claim.cluster_id),
            provenance={
                "level": "llm",
                "model_id": answer.model_id,
                "prompt_version": self._prompt.ref,
                "calibrated_confidence_bp": confidence_bp,
            },
            at=at,
        )
        payload = admin_pb2.TemplateProposed(
            proposal_id=str(proposal.proposal_id),
            cluster_id=claim.cluster_id,
            bank_id=claim.bank_id,
            proposed_pattern=proposal.pattern,
            proposed_yaml=proposal.yaml,
            cluster_devices=claim.devices,
            provenance=admin_pb2.Provenance(
                level=types_pb2.LEVEL_LLM,
                model_id=answer.model_id,
                prompt_version=self._prompt.ref,
                calibrated_confidence_bp=confidence_bp,
            ),
        )
        payload.created_at.FromDatetime(at)
        return proposal, new_event(TEMPLATE_PROPOSED, payload)

    def _keep(self, claim: Claim, proposal: Proposal, event: CloudEvent) -> bool:
        with self._transaction():
            if not (self._store.attempted(claim) and self._store.add_proposal(proposal)):
                return False
            self._outbox.add([event])
            return True


async def run_proposer(proposer: TemplateProposer, every_s: float) -> None:
    """A failed pass only delays the formats in it."""
    while True:
        await asyncio.sleep(every_s)
        try:
            await proposer.run_once()
        except Exception as exc:
            # The type only: a database error can quote the row it failed on.
            logger.error("template induction failed", extra={"error": type(exc).__name__})


def _object(properties: dict[str, Any]) -> dict[str, Any]:
    """Every property required and no other allowed, as strict providers want it."""
    return {
        "type": "object",
        "properties": properties,
        "required": list(properties),
        "additionalProperties": False,
    }

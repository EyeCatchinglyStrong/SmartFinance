"""Clusters skeletons and proposes a parser template; never publishes on its own.

Per ``sample.received``:

1. Refuse a skeleton that still contains digits, an e-mail, or anything else the PII
   gate catches. A proper skeleton has none, so this is a device bug or a leak, and
   the sample is dropped rather than stored (INV-1).
2. Store it and re-cluster that sender's samples.
3. When its cluster is large enough, build the pattern from the cluster's aligned tokens
   and ask the LLM only what the structure cannot say: whether these messages are
   transactions at all, of what type, and in which direction. A cluster that failed is
   asked again only after it has doubled, so one hard format does not spend the token
   budget on every new sample.
4. Accept the result only if the pattern passes the lint and extracts the right values
   from synthetic instantiations of the cluster. Those instantiations become the
   proposal's fixtures (§9.4). A person reviews and signs anything that ships.

§8.3 has the LLM write the regex. This builds it instead: every placeholder and fixed
word is already known, and a local llama3.1 asked to write it misspelled "ملت" as "ملط"
in all of its answers, so validation rejected them all. A pattern built from the tokens
cannot do that, and the call gets cheaper.
"""

import hashlib
import json
import logging
import re
from collections.abc import Mapping, Sequence
from dataclasses import dataclass, field
from datetime import UTC, datetime
from typing import Any, Protocol

from smartfinance_ai.induction.lint import PatternRejectedError, lint_pattern
from smartfinance_ai.induction.skeleton import (
    SYNTHETIC_VALUES,
    build_pattern,
    cluster,
    has_values,
    instantiate,
)
from smartfinance_ai.llm import CompletionRequest, LlmGateway, LlmUnavailableError, Message
from smartfinance_ai.pipeline.types import TransactionType
from smartfinance_ai.privacy import redact
from smartfinance_ai.prompts import Prompt, load_prompt

logger = logging.getLogger(__name__)

MAX_SKELETON_CHARS = 1000
MAX_SAMPLES_PER_SENDER = 500
MAX_SAMPLES_IN_PROMPT = 8

# Capture groups that must hold exactly this value on every synthetic instantiation
# whose skeleton has the placeholder.
_GROUP_VALUES = {
    "amount": SYNTHETIC_VALUES["<AMOUNT>"],
    "balance": SYNTHETIC_VALUES["<BALANCE>"],
    "card_last4": SYNTHETIC_VALUES["<CARD4>"],
    "merchant": SYNTHETIC_VALUES["<MERCHANT>"],
    "date": SYNTHETIC_VALUES["<DATE>"],
    "time": SYNTHETIC_VALUES["<TIME>"],
}
_GROUP_PLACEHOLDERS = {
    "amount": "<AMOUNT>",
    "balance": "<BALANCE>",
    "card_last4": "<CARD4>",
    "merchant": "<MERCHANT>",
    "date": "<DATE>",
    "time": "<TIME>",
}


class SkeletonStore(Protocol):
    def add(self, sender_id: str, skeleton: str, at: datetime) -> None: ...

    def samples(self, sender_id: str, limit: int) -> Sequence[str]:
        """Oldest first, so cluster leaders stay stable."""
        ...

    def attempted_size(self, signature: str) -> int:
        """Cluster size at the last LLM attempt; 0 if never attempted."""
        ...

    def record_attempt(self, signature: str, size: int, *, proposed: bool) -> None: ...

    def was_proposed(self, signature: str) -> bool: ...

    def purge_before(self, cutoff: datetime) -> int: ...


class InMemorySkeletonStore:
    """For tests and local runs. Postgres implements the same protocol in production."""

    def __init__(self) -> None:
        self._samples: dict[str, list[tuple[str, datetime]]] = {}
        self._attempts: dict[str, int] = {}
        self._proposed: set[str] = set()

    def add(self, sender_id: str, skeleton: str, at: datetime) -> None:
        self._samples.setdefault(sender_id, []).append((skeleton, at))

    def samples(self, sender_id: str, limit: int) -> Sequence[str]:
        return [s for s, _ in self._samples.get(sender_id, [])[:limit]]

    def attempted_size(self, signature: str) -> int:
        return self._attempts.get(signature, 0)

    def record_attempt(self, signature: str, size: int, *, proposed: bool) -> None:
        self._attempts[signature] = size
        if proposed:
            self._proposed.add(signature)

    def was_proposed(self, signature: str) -> bool:
        return signature in self._proposed

    def purge_before(self, cutoff: datetime) -> int:
        purged = 0
        for sender, rows in self._samples.items():
            kept = [(s, at) for s, at in rows if at >= cutoff]
            purged += len(rows) - len(kept)
            self._samples[sender] = kept
        return purged


@dataclass(frozen=True, slots=True)
class Fixture:
    input: str
    expect: Mapping[str, str]


@dataclass(frozen=True, slots=True)
class TemplateProposal:
    proposal_id: str
    sender_id: str
    bundle_version: int
    pattern: str
    transaction_type: str
    # "debit", "credit", or "from_group": then direction_map reads the direction group.
    direction: str
    cluster_size: int
    match_rate: float
    model_id: str
    prompt_version: str
    fixtures: tuple[Fixture, ...] = field(default=())
    direction_map: Mapping[str, str] = field(default_factory=dict)


def _output_schema() -> dict[str, Any]:
    return {
        "type": "object",
        "properties": {
            "is_transaction": {"type": "boolean"},
            "transaction_type": {"type": "string", "enum": [str(t) for t in TransactionType]},
            "direction": {"type": "string", "enum": ["debit", "credit"]},
        },
        "required": ["is_transaction", "transaction_type", "direction"],
        "additionalProperties": False,
    }


class TemplateInducer:
    def __init__(
        self,
        store: SkeletonStore,
        gateway: LlmGateway,
        *,
        min_cluster: int = 5,
        min_match_rate: float = 0.9,
        prompt: Prompt | None = None,
    ) -> None:
        self._store = store
        self._gateway = gateway
        self._min_cluster = min_cluster
        self._min_match_rate = min_match_rate
        self._prompt = prompt or load_prompt("induce_template")

    def accept(self, sender_id: str, skeleton: str, at: datetime | None = None) -> str | None:
        """Validate and store a sample. Returns the stored skeleton, or None if refused."""
        if not skeleton.strip() or len(skeleton) > MAX_SKELETON_CHARS:
            logger.warning("skeleton refused: empty or too long")
            return None
        if has_values(skeleton) or not redact(skeleton).clean:
            # The value is never logged, not even its kind beyond this message (INV-1).
            logger.warning("skeleton refused: it still contains values")
            return None
        self._store.add(sender_id, skeleton, at or datetime.now(UTC))
        return skeleton

    async def on_sample(
        self, sender_id: str, skeleton: str, bundle_version: int, at: datetime | None = None
    ) -> TemplateProposal | None:
        stored = self.accept(sender_id, skeleton, at)
        if stored is None:
            return None

        samples = self._store.samples(sender_id, MAX_SAMPLES_PER_SENDER)
        members = next((c for c in cluster(samples) if stored in c), [])
        if len(members) < self._min_cluster:
            return None

        signature = _signature(sender_id, members[0])
        if self._store.was_proposed(signature):
            return None
        if len(members) < 2 * self._store.attempted_size(signature):
            return None

        proposal = await self._induce(sender_id, members, bundle_version)
        self._store.record_attempt(signature, len(members), proposed=proposal is not None)
        return proposal

    def purge_before(self, cutoff: datetime) -> int:
        """Retention: masked skeletons older than ``cutoff`` are deleted (§9.1, 90 days)."""
        return self._store.purge_before(cutoff)

    async def _induce(
        self, sender_id: str, members: Sequence[str], bundle_version: int
    ) -> TemplateProposal | None:
        if not any("<AMOUNT>" in member for member in members):
            return None  # e.g. one-time passwords: not a transaction, no call needed
        built = build_pattern(members)
        if built is None:
            return None
        try:
            lint_pattern(built.pattern)
            compiled = re.compile(built.pattern)
            fixtures, match_rate = self._validate(compiled, members)
        except PatternRejectedError as exc:
            logger.info("template proposal rejected", extra={"reason": str(exc)})
            return None

        try:
            result = await self._gateway.complete(self._build_request(members))
        except LlmUnavailableError as exc:
            logger.info("template induction skipped", extra={"reason": str(exc)})
            return None
        if not result.data.get("is_transaction"):
            logger.info("template proposal rejected", extra={"reason": "not a transaction"})
            return None

        pattern = built.pattern
        return TemplateProposal(
            proposal_id=hashlib.sha256(f"{sender_id}\n{pattern}".encode()).hexdigest()[:32],
            sender_id=sender_id,
            bundle_version=bundle_version,
            pattern=pattern,
            transaction_type=str(result.data.get("transaction_type", "other")),
            direction="from_group" if built.direction_map else str(result.data.get("direction")),
            cluster_size=len(members),
            match_rate=match_rate,
            model_id=result.model_id,
            prompt_version=self._prompt.ref,
            fixtures=tuple(fixtures[:MAX_SAMPLES_IN_PROMPT]),
            direction_map=built.direction_map,
        )

    def _validate(
        self, compiled: re.Pattern[str], members: Sequence[str]
    ) -> tuple[list[Fixture], float]:
        if "amount" not in compiled.groupindex:
            raise PatternRejectedError("pattern has no amount group")

        fixtures: list[Fixture] = []
        for skeleton in members:
            text = instantiate(skeleton)
            match = compiled.search(text)
            if match is None:
                continue
            expect = _expected_groups(skeleton, compiled)
            if all(match.group(group) == value for group, value in expect.items()):
                fixtures.append(Fixture(text, expect))

        match_rate = len(fixtures) / len(members)
        if match_rate < self._min_match_rate:
            raise PatternRejectedError(f"extracts correctly from only {match_rate:.0%} of cluster")
        return fixtures, match_rate

    def _build_request(self, members: Sequence[str]) -> CompletionRequest:
        samples = json.dumps(list(members[:MAX_SAMPLES_IN_PROMPT]), ensure_ascii=False, indent=1)
        return CompletionRequest(
            messages=(
                Message("system", self._prompt.system),
                Message("user", self._prompt.user.replace("{samples}", samples)),
            ),
            json_schema=_output_schema(),
            schema_name="sms_template",
            max_output_tokens=60,
        )


def _expected_groups(skeleton: str, compiled: re.Pattern[str]) -> dict[str, str]:
    """Groups the pattern declares whose placeholder occurs in this skeleton."""
    return {
        group: value
        for group, value in _GROUP_VALUES.items()
        if group in compiled.groupindex and _GROUP_PLACEHOLDERS[group] in skeleton
    }


def _signature(sender_id: str, leader: str) -> str:
    return hashlib.sha256(f"{sender_id}\n{leader}".encode()).hexdigest()

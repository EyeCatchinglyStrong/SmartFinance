"""Provider-neutral request and result types for structured LLM completions."""

import hashlib
import json
from dataclasses import dataclass, field
from typing import Any, Literal

Role = Literal["system", "user", "assistant"]


@dataclass(frozen=True, slots=True)
class Message:
    role: Role
    content: str


@dataclass(frozen=True, slots=True)
class CompletionRequest:
    """A request whose answer must be JSON matching ``json_schema``.

    Temperature defaults to 0: classification must be reproducible.
    """

    messages: tuple[Message, ...]
    json_schema: dict[str, Any]
    schema_name: str
    max_output_tokens: int = 256
    temperature: float = 0.0

    def fingerprint(self) -> str:
        """Stable identity of the request, used to coalesce identical in-flight calls."""
        payload = {
            "messages": [(m.role, m.content) for m in self.messages],
            "schema": self.json_schema,
            "name": self.schema_name,
            "max": self.max_output_tokens,
            "t": self.temperature,
        }
        raw = json.dumps(payload, sort_keys=True, ensure_ascii=False).encode()
        return hashlib.sha256(raw).hexdigest()

    def estimated_tokens(self) -> int:
        """Cheap upper-bound estimate (≈ 3 chars per token for mixed Persian/English)."""
        chars = sum(len(m.content) for m in self.messages) + len(json.dumps(self.json_schema))
        return chars // 3 + self.max_output_tokens


@dataclass(frozen=True, slots=True)
class CompletionResult:
    data: dict[str, Any]
    provider: str
    model_id: str
    input_tokens: int
    output_tokens: int
    latency_s: float = field(default=0.0, compare=False)

    @property
    def total_tokens(self) -> int:
        return self.input_tokens + self.output_tokens


class ProviderError(Exception):
    """A provider call failed. ``retryable`` is true for timeouts, 429 and 5xx."""

    def __init__(self, message: str, *, retryable: bool) -> None:
        super().__init__(message)
        self.retryable = retryable


class LlmUnavailableError(Exception):
    """No provider could answer: all failed, circuits open, or the budget is spent.

    Callers treat this as "no opinion" and degrade (QA-6), never as a request error.
    """

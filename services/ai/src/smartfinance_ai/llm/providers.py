"""LLM provider adapters.

``OpenAICompatibleProvider`` speaks the ``/chat/completions`` API with JSON-schema
structured output. That one adapter covers most hosted providers and self-hosted
servers (vLLM, Ollama), which is what makes the sanctions/outage fallback a config
change (ADR-0010).
"""

import json
import time
from collections import deque
from collections.abc import Iterable
from typing import Any, Protocol

import httpx

from smartfinance_ai.llm.types import CompletionRequest, CompletionResult, ProviderError


class LlmProvider(Protocol):
    @property
    def name(self) -> str: ...

    @property
    def model_id(self) -> str: ...

    async def complete(self, request: CompletionRequest) -> CompletionResult: ...


# The TLS handshake with a hosted provider takes about a quarter of a second, and httpx drops an
# idle connection after 5 s by default. Bank messages come further apart than that, so nearly
# every call would pay. Gateways close idle connections themselves, after 60 s or more.
CONNECTION_LIMITS = httpx.Limits(
    max_connections=100, max_keepalive_connections=100, keepalive_expiry=55.0
)


class OpenAICompatibleProvider:
    def __init__(
        self,
        *,
        name: str,
        base_url: str,
        model: str,
        api_key: str | None,
        timeout_s: float,
        client: httpx.AsyncClient | None = None,
    ) -> None:
        if not model:
            raise ValueError(f"provider {name!r} needs a model name")
        self._name = name
        self._model = model
        headers = {"Authorization": f"Bearer {api_key}"} if api_key else {}
        self._client = client or httpx.AsyncClient(
            base_url=base_url.rstrip("/"),
            headers=headers,
            timeout=timeout_s,
            limits=CONNECTION_LIMITS,
        )
        if client is not None:
            self._client.headers.update(headers)

    @property
    def name(self) -> str:
        return self._name

    @property
    def model_id(self) -> str:
        return self._model

    async def aclose(self) -> None:
        await self._client.aclose()

    async def complete(self, request: CompletionRequest) -> CompletionResult:
        body = {
            "model": self._model,
            "messages": [{"role": m.role, "content": m.content} for m in request.messages],
            "temperature": request.temperature,
            "max_tokens": request.max_output_tokens,
            "response_format": {
                "type": "json_schema",
                "json_schema": {
                    "name": request.schema_name,
                    "schema": request.json_schema,
                    "strict": True,
                },
            },
        }
        started = time.monotonic()
        try:
            response = await self._client.post("/chat/completions", json=body)
        except httpx.TimeoutException as exc:
            raise ProviderError(f"{self._name}: timeout", retryable=True) from exc
        except httpx.TransportError as exc:
            raise ProviderError(f"{self._name}: transport error", retryable=True) from exc

        if response.status_code == 429 or response.status_code >= 500:
            raise ProviderError(f"{self._name}: HTTP {response.status_code}", retryable=True)
        if response.status_code >= 400:
            raise ProviderError(f"{self._name}: HTTP {response.status_code}", retryable=False)

        try:
            payload = response.json()
        except ValueError as exc:
            raise ProviderError(f"{self._name}: malformed response", retryable=False) from exc
        return self._parse(payload, time.monotonic() - started)

    def _parse(self, payload: Any, latency_s: float) -> CompletionResult:
        try:
            content = payload["choices"][0]["message"]["content"]
            data = json.loads(content)
        except (KeyError, IndexError, TypeError, json.JSONDecodeError) as exc:
            # A malformed answer is not worth retrying on the same provider.
            raise ProviderError(f"{self._name}: malformed response", retryable=False) from exc
        if not isinstance(data, dict):
            raise ProviderError(f"{self._name}: response is not a JSON object", retryable=False)
        usage = payload.get("usage")
        if not isinstance(usage, dict):
            usage = {}
        return CompletionResult(
            data=data,
            provider=self._name,
            model_id=str(payload.get("model") or self._model),
            input_tokens=int(usage.get("prompt_tokens") or 0),
            output_tokens=int(usage.get("completion_tokens") or 0),
            latency_s=latency_s,
        )


class ScriptedProvider:
    """Deterministic provider for tests, local development, and offline evals.

    Each call pops the next scripted outcome: a dict answer, or an exception to raise.
    """

    def __init__(
        self,
        outcomes: Iterable[dict[str, Any] | Exception],
        *,
        name: str = "scripted",
        model_id: str = "scripted-1",
    ) -> None:
        self._outcomes = deque(outcomes)
        self._name = name
        self._model_id = model_id
        self.requests: list[CompletionRequest] = []

    @property
    def name(self) -> str:
        return self._name

    @property
    def model_id(self) -> str:
        return self._model_id

    async def complete(self, request: CompletionRequest) -> CompletionResult:
        self.requests.append(request)
        if not self._outcomes:
            raise ProviderError(f"{self._name}: script exhausted", retryable=False)
        outcome = self._outcomes.popleft()
        if isinstance(outcome, Exception):
            raise outcome
        return CompletionResult(outcome, self._name, self._model_id, 100, 10)

"""Single entry point for every LLM call (ADR-0010).

Per call, in order:

1. Coalesce: identical requests already in flight share one provider call.
2. Budget: reserve the estimated tokens against the daily cap, or give up.
3. Route: try providers in priority order, skipping ones whose circuit is open.
   Retryable failures get ``max_retries`` more attempts on the same provider with
   jittered backoff before moving to the next provider.
4. Settle the budget with real usage and update stats.

Any failure to get an answer raises ``LlmUnavailableError``, which callers turn into
"no opinion". The gateway never raises provider-specific errors to callers.
"""

import asyncio
import logging
import random
from collections.abc import Sequence
from dataclasses import dataclass, field

from smartfinance_ai.llm.providers import LlmProvider
from smartfinance_ai.llm.resilience import CircuitBreaker, TokenBudget
from smartfinance_ai.llm.types import (
    CompletionRequest,
    CompletionResult,
    LlmUnavailableError,
    ProviderError,
)

logger = logging.getLogger(__name__)


@dataclass
class ProviderStats:
    calls: int = 0
    failures: int = 0
    input_tokens: int = 0
    output_tokens: int = 0


@dataclass
class GatewayStats:
    """In-process counters; exported as Prometheus metrics by the server."""

    coalesced: int = 0
    budget_rejections: int = 0
    unavailable: int = 0
    providers: dict[str, ProviderStats] = field(default_factory=dict)


class LlmGateway:
    def __init__(
        self,
        providers: Sequence[LlmProvider],
        budget: TokenBudget,
        *,
        breaker_failures: int = 5,
        breaker_open_s: float = 30.0,
        max_retries: int = 1,
        backoff_s: float = 0.2,
    ) -> None:
        self._providers = list(providers)
        self._breakers = {
            p.name: CircuitBreaker(breaker_failures, breaker_open_s) for p in self._providers
        }
        self._budget = budget
        self._max_retries = max_retries
        self._backoff_s = backoff_s
        self._in_flight: dict[str, asyncio.Future[CompletionResult]] = {}
        self.stats = GatewayStats(providers={p.name: ProviderStats() for p in self._providers})

    @property
    def enabled(self) -> bool:
        return bool(self._providers)

    @property
    def model_ids(self) -> tuple[str, ...]:
        return tuple(p.model_id for p in self._providers)

    def breaker(self, provider_name: str) -> CircuitBreaker:
        return self._breakers[provider_name]

    async def complete(self, request: CompletionRequest) -> CompletionResult:
        key = request.fingerprint()
        existing = self._in_flight.get(key)
        if existing is not None:
            self.stats.coalesced += 1
            return await asyncio.shield(existing)

        future: asyncio.Future[CompletionResult] = asyncio.get_running_loop().create_future()
        self._in_flight[key] = future
        try:
            result = await self._complete_once(request)
        except asyncio.CancelledError:
            # This caller gave up (a level timeout); the ones coalesced onto it did not.
            # They degrade normally instead of receiving a cancellation that isn't theirs.
            future.set_exception(LlmUnavailableError("coalesced call was cancelled"))
            future.exception()
            raise
        except BaseException as exc:
            future.set_exception(exc)
            # Mark retrieved so a failure nobody else awaited is not logged as unhandled.
            future.exception()
            raise
        else:
            future.set_result(result)
            return result
        finally:
            del self._in_flight[key]

    async def _complete_once(self, request: CompletionRequest) -> CompletionResult:
        if not self._providers:
            raise LlmUnavailableError("no LLM provider configured")

        estimate = request.estimated_tokens()
        if not self._budget.try_reserve(estimate):
            self.stats.budget_rejections += 1
            raise LlmUnavailableError("daily LLM token budget exhausted")

        try:
            result = await self._route(request)
        except BaseException:
            self._budget.settle(estimate, 0)
            raise
        # A provider that reports no usage still spent tokens; keep the estimate.
        self._budget.settle(estimate, result.total_tokens or estimate)
        return result

    async def _route(self, request: CompletionRequest) -> CompletionResult:
        for provider in self._providers:
            breaker = self._breakers[provider.name]
            if not breaker.allow():
                continue
            stats = self.stats.providers[provider.name]
            for attempt in range(self._max_retries + 1):
                stats.calls += 1
                try:
                    result = await provider.complete(request)
                except ProviderError as exc:
                    stats.failures += 1
                    breaker.record_failure()
                    logger.warning(
                        "llm provider call failed",
                        extra={"provider": provider.name, "attempt": attempt, "error": str(exc)},
                    )
                    if not exc.retryable or attempt == self._max_retries or not breaker.allow():
                        break
                    await asyncio.sleep(self._backoff_s * (2**attempt) * random.uniform(0.5, 1.5))  # noqa: S311
                    continue
                breaker.record_success()
                stats.input_tokens += result.input_tokens
                stats.output_tokens += result.output_tokens
                return result

        self.stats.unavailable += 1
        raise LlmUnavailableError("all LLM providers failed or are open")

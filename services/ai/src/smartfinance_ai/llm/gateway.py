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
from collections import defaultdict
from collections.abc import Callable, Mapping, Sequence
from dataclasses import dataclass, field
from decimal import ROUND_HALF_UP, Decimal

from opentelemetry.trace import Span, SpanKind

from smartfinance_ai.llm.providers import LlmProvider
from smartfinance_ai.llm.resilience import CircuitBreaker, TokenBudget
from smartfinance_ai.llm.types import (
    CompletionRequest,
    CompletionResult,
    LlmUnavailableError,
    ProviderError,
)
from smartfinance_ai.observability.metrics import (
    LLM_BUDGET_REMAINING,
    LLM_CALLS,
    LLM_COST,
    LLM_TOKENS,
)
from smartfinance_ai.observability.tracing import mark_failed, span

logger = logging.getLogger(__name__)

# Money is whole millionths of a US cent. One call costs less than a cent, and money is
# never a float.
MICRO_CENTS = 1_000_000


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


@dataclass(frozen=True, slots=True)
class Price:
    """Of 1000 tokens, in millionths of a cent. A self-hosted provider costs 0 here."""

    input_per_1k: int = 0
    output_per_1k: int = 0

    @classmethod
    def from_usd(cls, input_per_1k: Decimal, output_per_1k: Decimal) -> "Price":
        return cls(*(_micro_cents(usd) for usd in (input_per_1k, output_per_1k)))

    def of(self, result: CompletionResult) -> int:
        """What one answer cost, in millionths of a cent."""
        thousandfold = (
            result.input_tokens * self.input_per_1k + result.output_tokens * self.output_per_1k
        )
        return (thousandfold + 500) // 1000


def _micro_cents(usd: Decimal) -> int:
    return int((usd * 100 * MICRO_CENTS).to_integral_value(ROUND_HALF_UP))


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
        prices: Mapping[str, Price] | None = None,
    ) -> None:
        self._providers = list(providers)
        self._breaker_failures = breaker_failures
        self._breaker_open_s = breaker_open_s
        self._breakers = {p.name: self._new_breaker() for p in self._providers}
        self._budget = budget
        self._max_retries = max_retries
        self._backoff_s = backoff_s
        self._prices = dict(prices or {})
        # Told of every answer: the schema it filled, the answer, and its cost in micro-cents.
        self.on_answer: Callable[[str, CompletionResult, int], None] | None = None
        # By provider: what was spent since the last whole cent. Always less than one.
        self._uncounted: defaultdict[str, int] = defaultdict(int)
        self._in_flight: dict[str, asyncio.Future[CompletionResult]] = {}
        self.stats = GatewayStats(providers={p.name: ProviderStats() for p in self._providers})

    @property
    def enabled(self) -> bool:
        return bool(self._providers)

    @property
    def model_ids(self) -> tuple[str, ...]:
        return tuple(p.model_id for p in self._providers)

    @property
    def providers(self) -> tuple[LlmProvider, ...]:
        return tuple(self._providers)

    def breaker(self, provider_name: str) -> CircuitBreaker:
        return self._breakers[provider_name]

    def reroute(
        self,
        providers: Sequence[LlmProvider],
        *,
        max_retries: int,
        prices: Mapping[str, Price],
    ) -> None:
        """Replace the route. A call in flight finishes on the route it started with.

        A provider object that stays keeps its breaker, since its failures still say
        something. A new object starts closed: it may be another host or model.
        """
        current = {p.name: p for p in self._providers}
        self._breakers = {
            p.name: self._breakers[p.name] if current.get(p.name) is p else self._new_breaker()
            for p in providers
        }
        self._providers = list(providers)
        self._max_retries = max_retries
        self._prices = dict(prices)
        for provider in providers:
            self.stats.providers.setdefault(provider.name, ProviderStats())

    def _new_breaker(self) -> CircuitBreaker:
        return CircuitBreaker(self._breaker_failures, self._breaker_open_s)

    async def complete(self, request: CompletionRequest) -> CompletionResult:
        with span(
            "llm.complete",
            attributes={
                "gen_ai.operation.name": "chat",
                "llm.schema": request.schema_name,
                "llm.estimated_tokens": request.estimated_tokens(),
            },
        ) as current:
            result = await self._complete(request, current)
            current.set_attributes(
                {
                    "llm.provider": result.provider,
                    "gen_ai.response.model": result.model_id,
                    "gen_ai.usage.input_tokens": result.input_tokens,
                    "gen_ai.usage.output_tokens": result.output_tokens,
                }
            )
            return result

    async def _complete(self, request: CompletionRequest, current: Span) -> CompletionResult:
        key = request.fingerprint()
        existing = self._in_flight.get(key)
        if existing is not None:
            self.stats.coalesced += 1
            current.set_attribute("llm.coalesced", True)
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
            LLM_CALLS.labels("-", "budget_exhausted").inc()
            raise LlmUnavailableError("daily LLM token budget exhausted")

        try:
            result = await self._route(request)
        except BaseException:
            self._budget.settle(estimate, 0)
            raise
        # A provider that reports no usage still spent tokens; keep the estimate.
        self._budget.settle(estimate, result.total_tokens or estimate)
        LLM_BUDGET_REMAINING.set(self._budget.remaining)
        self._account(request.schema_name, result)
        return result

    def _account(self, purpose: str, result: CompletionResult) -> None:
        LLM_TOKENS.labels(result.provider, "input").inc(result.input_tokens)
        LLM_TOKENS.labels(result.provider, "output").inc(result.output_tokens)
        cost = self._prices.get(result.provider, Price()).of(result)
        spent = self._uncounted[result.provider] + cost
        cents, self._uncounted[result.provider] = divmod(spent, MICRO_CENTS)
        LLM_COST.labels(result.provider).inc(cents)
        if self.on_answer is not None:
            self.on_answer(purpose, result, cost)

    async def _route(self, request: CompletionRequest) -> CompletionResult:
        providers, breakers, max_retries = self._providers, self._breakers, self._max_retries
        for provider in providers:
            breaker = breakers[provider.name]
            if not breaker.allow():
                continue
            stats = self.stats.providers[provider.name]
            for attempt in range(max_retries + 1):
                stats.calls += 1
                try:
                    result = await self._call(provider, request, attempt)
                except ProviderError as exc:
                    stats.failures += 1
                    LLM_CALLS.labels(provider.name, "failure").inc()
                    breaker.record_failure()
                    logger.warning(
                        "llm provider call failed",
                        extra={"provider": provider.name, "attempt": attempt, "error": str(exc)},
                    )
                    if not exc.retryable or attempt == max_retries or not breaker.allow():
                        break
                    await asyncio.sleep(self._backoff_s * (2**attempt) * random.uniform(0.5, 1.5))  # noqa: S311
                    continue
                breaker.record_success()
                LLM_CALLS.labels(provider.name, "success").inc()
                stats.input_tokens += result.input_tokens
                stats.output_tokens += result.output_tokens
                return result

        self.stats.unavailable += 1
        raise LlmUnavailableError("all LLM providers failed or are open")

    async def _call(
        self, provider: LlmProvider, request: CompletionRequest, attempt: int
    ) -> CompletionResult:
        with span(
            "llm.provider.call",
            kind=SpanKind.CLIENT,
            attributes={
                "gen_ai.provider.name": provider.name,
                "gen_ai.request.model": provider.model_id,
                "llm.attempt": attempt,
            },
        ) as current:
            try:
                return await provider.complete(request)
            except ProviderError as exc:
                current.set_attribute("llm.retryable", exc.retryable)
                mark_failed(current, type(exc).__name__)
                raise

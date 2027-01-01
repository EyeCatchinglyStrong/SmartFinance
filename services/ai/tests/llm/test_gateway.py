import asyncio
from datetime import date
from decimal import Decimal

import pytest

from smartfinance_ai.config import Settings
from smartfinance_ai.llm import (
    CircuitBreaker,
    CompletionRequest,
    CompletionResult,
    LlmGateway,
    LlmUnavailableError,
    Message,
    Price,
    ProviderError,
    ScriptedProvider,
    TokenBudget,
    build_gateway,
    gateway_prices,
)
from smartfinance_ai.llm.resilience import BreakerState


def _request(text: str = "اسنپ") -> CompletionRequest:
    return CompletionRequest(
        messages=(Message("user", text),), json_schema={"type": "object"}, schema_name="c"
    )


def _gateway(*providers: ScriptedProvider, budget: int = 1_000_000, **kw: float) -> LlmGateway:
    return LlmGateway(providers, TokenBudget(budget), backoff_s=0, **kw)  # type: ignore[arg-type]


RETRYABLE = ProviderError("503", retryable=True)
FATAL = ProviderError("400", retryable=False)


class TestRouting:
    async def test_primary_answers(self) -> None:
        primary = ScriptedProvider([{"ok": 1}], name="primary")

        result = await _gateway(primary).complete(_request())

        assert result.data == {"ok": 1}
        assert result.provider == "primary"

    async def test_retries_retryable_errors_on_same_provider(self) -> None:
        primary = ScriptedProvider([RETRYABLE, {"ok": 1}], name="primary")

        result = await _gateway(primary, max_retries=1).complete(_request())

        assert result.data == {"ok": 1}
        assert len(primary.requests) == 2

    async def test_fatal_error_moves_to_fallback_without_retry(self) -> None:
        primary = ScriptedProvider([FATAL, {"never": 1}], name="primary")
        fallback = ScriptedProvider([{"ok": 2}], name="fallback")

        result = await _gateway(primary, fallback).complete(_request())

        assert result.provider == "fallback"
        assert len(primary.requests) == 1

    async def test_all_failing_raises_unavailable(self) -> None:
        gateway = _gateway(
            ScriptedProvider([RETRYABLE, RETRYABLE], name="a"),
            ScriptedProvider([FATAL], name="b"),
            max_retries=1,
        )

        with pytest.raises(LlmUnavailableError):
            await gateway.complete(_request())
        assert gateway.stats.unavailable == 1
        assert gateway.stats.providers["a"].failures == 2

    async def test_no_providers_means_disabled(self) -> None:
        gateway = _gateway()

        assert not gateway.enabled
        with pytest.raises(LlmUnavailableError, match="no LLM provider"):
            await gateway.complete(_request())


class TestBreaker:
    async def test_open_breaker_skips_provider(self) -> None:
        primary = ScriptedProvider([FATAL, FATAL, {"never": 1}], name="primary")
        fallback = ScriptedProvider([{"ok": 1}] * 3, name="fallback")
        gateway = _gateway(primary, fallback, breaker_failures=2)

        for _ in range(3):
            await gateway.complete(_request(str(_)))

        assert len(primary.requests) == 2
        assert gateway.breaker("primary").state is BreakerState.OPEN

    def test_half_open_allows_one_trial_then_recloses_on_success(self) -> None:
        now = [0.0]
        breaker = CircuitBreaker(failure_threshold=1, open_s=10, clock=lambda: now[0])

        breaker.record_failure()
        assert not breaker.allow()
        now[0] = 10
        assert breaker.state is BreakerState.HALF_OPEN
        assert breaker.allow()
        assert not breaker.allow()  # only one trial at a time
        breaker.record_success()
        state_after: BreakerState = breaker.state
        assert state_after is BreakerState.CLOSED

    def test_failed_trial_reopens(self) -> None:
        now = [0.0]
        breaker = CircuitBreaker(failure_threshold=1, open_s=10, clock=lambda: now[0])
        breaker.record_failure()
        now[0] = 10
        breaker.allow()

        breaker.record_failure()

        assert breaker.state is BreakerState.OPEN
        now[0] = 19
        assert not breaker.allow()


class TestBudget:
    async def test_rejects_when_estimate_exceeds_budget(self) -> None:
        provider = ScriptedProvider([{"ok": 1}])
        gateway = _gateway(provider, budget=10)

        with pytest.raises(LlmUnavailableError, match="budget"):
            await gateway.complete(_request())
        assert provider.requests == []
        assert gateway.stats.budget_rejections == 1

    async def test_settles_with_actual_usage_and_releases_on_failure(self) -> None:
        budget = TokenBudget(1_000_000)
        ok = LlmGateway([ScriptedProvider([{"ok": 1}])], budget)
        await ok.complete(_request())
        assert budget.used == 110  # ScriptedProvider reports 100 in + 10 out

        failing = LlmGateway([ScriptedProvider([FATAL])], budget)
        with pytest.raises(LlmUnavailableError):
            await failing.complete(_request())
        assert budget.used == 110

    def test_resets_each_utc_day(self) -> None:
        day = [date(2026, 10, 18)]
        budget = TokenBudget(100, today=lambda: day[0])

        assert budget.try_reserve(100)
        assert not budget.try_reserve(1)
        day[0] = date(2026, 10, 19)
        assert budget.try_reserve(100)


class SlowProvider(ScriptedProvider):
    async def complete(self, request: CompletionRequest) -> CompletionResult:
        await asyncio.sleep(0.05)
        return await super().complete(request)


async def test_identical_concurrent_requests_share_one_call() -> None:
    provider = SlowProvider([{"ok": 1}])
    gateway = _gateway(provider)

    results = await asyncio.gather(*(gateway.complete(_request()) for _ in range(5)))

    assert {r.data["ok"] for r in results} == {1}
    assert len(provider.requests) == 1
    assert gateway.stats.coalesced == 4


async def test_coalesced_callers_share_the_failure() -> None:
    gateway = _gateway(SlowProvider([FATAL]))

    outcomes = await asyncio.gather(
        *(gateway.complete(_request()) for _ in range(3)), return_exceptions=True
    )

    assert all(isinstance(o, LlmUnavailableError) for o in outcomes)


def test_build_gateway_from_settings() -> None:
    disabled = build_gateway(Settings(_env_file=None))
    configured = build_gateway(
        Settings(
            _env_file=None,
            llm_base_url="https://llm.test/v1",
            llm_model="m",
            llm_fallback_base_url="http://ollama:11434/v1",
            llm_fallback_model="small",
        )
    )

    assert not disabled.enabled
    assert configured.enabled
    assert set(configured.stats.providers) == {"primary", "fallback"}


async def test_a_cancelled_leader_degrades_its_followers_instead_of_cancelling_them() -> None:
    gateway = _gateway(SlowProvider([{"ok": 1}]))

    leader = asyncio.create_task(gateway.complete(_request()))
    await asyncio.sleep(0)
    follower = asyncio.create_task(gateway.complete(_request()))
    await asyncio.sleep(0)
    leader.cancel()
    outcomes = await asyncio.gather(leader, follower, return_exceptions=True)

    assert isinstance(outcomes[0], asyncio.CancelledError)
    assert isinstance(outcomes[1], LlmUnavailableError)


async def test_provider_reporting_no_usage_still_spends_the_budget() -> None:
    class NoUsage(ScriptedProvider):
        async def complete(self, request: CompletionRequest) -> CompletionResult:
            answer = await super().complete(request)
            return CompletionResult(answer.data, answer.provider, answer.model_id, 0, 0)

    budget = TokenBudget(1_000_000)
    gateway = LlmGateway([NoUsage([{"ok": 1}])], budget, backoff_s=0)

    request = _request()
    await gateway.complete(request)

    assert budget.used == request.estimated_tokens()


class TestAnswerListener:
    """The call log of the LLM: one entry for each answer somebody has to pay for."""

    async def test_it_hears_of_answers_with_their_cost(self) -> None:
        heard: list[tuple[str, str, int]] = []
        gateway = LlmGateway(
            [
                ScriptedProvider([FATAL, {"ok": 1}], name="primary", model_id="model-a"),
                ScriptedProvider([{"ok": 2}], name="fallback", model_id="model-b"),
            ],
            TokenBudget(1_000_000),
            backoff_s=0,
            prices={"primary": Price(input_per_1k=75_000, output_per_1k=450_000)},
        )
        gateway.on_answer = lambda purpose, answer, cost: heard.append(
            (purpose, answer.model_id, cost)
        )

        await gateway.complete(_request("a"))  # the primary fails, the fallback answers
        await gateway.complete(_request("b"))

        # 100 tokens in and 10 out. The fallback has no price: it is self-hosted.
        assert heard == [("c", "model-b", 0), ("c", "model-a", 12_000)]

    async def test_callers_that_share_an_answer_pay_once(self) -> None:
        heard: list[int] = []
        gateway = _gateway(SlowProvider([{"ok": 1}]))
        gateway.on_answer = lambda *_: heard.append(1)

        await asyncio.gather(*(gateway.complete(_request()) for _ in range(3)))

        assert heard == [1]


class TestPrice:
    """Money is whole millionths of a cent: a call costs less than a cent, and no float."""

    def test_what_a_provider_lists_is_kept_exactly(self) -> None:
        price = Price.from_usd(Decimal("0.00075"), Decimal("0.0045"))

        assert price == Price(input_per_1k=75_000, output_per_1k=450_000)

    @pytest.mark.parametrize(
        ("tokens_in", "tokens_out", "micro_cents"),
        [(0, 0, 0), (1100, 35, 98_250), (1, 0, 75), (1_000_000, 0, 75_000_000)],
    )
    def test_a_call_costs_its_tokens(
        self, tokens_in: int, tokens_out: int, micro_cents: int
    ) -> None:
        price = Price(input_per_1k=75_000, output_per_1k=450_000)

        assert price.of(CompletionResult({}, "p", "m", tokens_in, tokens_out)) == micro_cents

    def test_half_a_millionth_is_rounded_up(self) -> None:
        assert Price(input_per_1k=499).of(CompletionResult({}, "p", "m", 1, 0)) == 0
        assert Price(input_per_1k=500).of(CompletionResult({}, "p", "m", 1, 0)) == 1

    @pytest.mark.parametrize(
        "values",
        [
            {"SF_AI_LLM_INPUT_USD_PER_1K": "0.00075", "SF_AI_LLM_OUTPUT_USD_PER_1K": "0.0045"},
            {"SF_AI_LLM_INPUT_USD_PER_1K": "7.5e-4", "SF_AI_LLM_OUTPUT_USD_PER_1K": "4.5e-3"},
        ],
    )
    def test_it_comes_from_the_environment(
        self, monkeypatch: pytest.MonkeyPatch, values: dict[str, str]
    ) -> None:
        for name, value in values.items():
            monkeypatch.setenv(name, value)

        assert gateway_prices(Settings(_env_file=None)) == {"primary": Price(75_000, 450_000)}

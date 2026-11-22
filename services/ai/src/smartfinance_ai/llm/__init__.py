"""Provider-agnostic LLM access: adapters, routing, budget, circuit breaking."""

from smartfinance_ai.config import Settings
from smartfinance_ai.llm.gateway import GatewayStats, LlmGateway, Price
from smartfinance_ai.llm.providers import LlmProvider, OpenAICompatibleProvider, ScriptedProvider
from smartfinance_ai.llm.resilience import CircuitBreaker, TokenBudget
from smartfinance_ai.llm.types import (
    CompletionRequest,
    CompletionResult,
    LlmUnavailableError,
    Message,
    ProviderError,
)


def build_gateway(settings: Settings) -> LlmGateway:
    """Gateway from configuration. With no base URL configured the LLM is disabled
    and every call raises ``LlmUnavailableError`` (the cascade degrades)."""
    providers: list[LlmProvider] = []
    for name, base_url, key, model in (
        ("primary", settings.llm_base_url, settings.llm_api_key, settings.llm_model),
        (
            "fallback",
            settings.llm_fallback_base_url,
            settings.llm_fallback_api_key,
            settings.llm_fallback_model,
        ),
    ):
        if base_url:
            providers.append(
                OpenAICompatibleProvider(
                    name=name,
                    base_url=base_url,
                    model=model,
                    api_key=key.get_secret_value() if key else None,
                    timeout_s=settings.llm_timeout_s,
                )
            )
    return LlmGateway(
        providers,
        TokenBudget(settings.llm_daily_token_budget),
        breaker_failures=settings.llm_breaker_failures,
        breaker_open_s=settings.llm_breaker_open_s,
        max_retries=settings.llm_max_retries,
        prices={"primary": Price(settings.llm_input_usd_per_1k, settings.llm_output_usd_per_1k)},
    )


__all__ = [
    "CircuitBreaker",
    "CompletionRequest",
    "CompletionResult",
    "GatewayStats",
    "LlmGateway",
    "LlmProvider",
    "LlmUnavailableError",
    "Message",
    "OpenAICompatibleProvider",
    "Price",
    "ProviderError",
    "ScriptedProvider",
    "TokenBudget",
    "build_gateway",
]

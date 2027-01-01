"""Provider-agnostic LLM access: adapters, routing, budget, circuit breaking."""

from dataclasses import dataclass

from pydantic import SecretStr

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


@dataclass(frozen=True, slots=True)
class ProviderSpec:
    """Everything a provider is built from. Equal specs can share one provider."""

    name: str
    base_url: str
    model: str
    api_key: SecretStr | None
    timeout_s: float


def provider_specs(settings: Settings) -> list[ProviderSpec]:
    """Configured providers in routing order. No base URL means not configured."""
    configured = {
        "primary": (settings.llm_base_url, settings.llm_model, settings.llm_api_key),
        "fallback": (
            settings.llm_fallback_base_url,
            settings.llm_fallback_model,
            settings.llm_fallback_api_key,
        ),
    }
    specs = []
    for name in settings.llm_order:
        base_url, model, key = configured[name]
        if base_url:
            specs.append(ProviderSpec(name, base_url, model, key, settings.llm_timeout_s))
    return specs


def configured_model_ids(settings: Settings) -> tuple[str, ...]:
    """Models of every configured provider, routed to or not."""
    return tuple(
        sorted(
            model
            for base_url, model in (
                (settings.llm_base_url, settings.llm_model),
                (settings.llm_fallback_base_url, settings.llm_fallback_model),
            )
            if base_url
        )
    )


def gateway_prices(settings: Settings) -> dict[str, Price]:
    return {
        "primary": Price.from_usd(settings.llm_input_usd_per_1k, settings.llm_output_usd_per_1k)
    }


def build_provider(spec: ProviderSpec) -> OpenAICompatibleProvider:
    return OpenAICompatibleProvider(
        name=spec.name,
        base_url=spec.base_url,
        model=spec.model,
        api_key=spec.api_key.get_secret_value() if spec.api_key else None,
        timeout_s=spec.timeout_s,
    )


def build_gateway(settings: Settings) -> LlmGateway:
    """Gateway from configuration. With no base URL configured the LLM is disabled
    and every call raises ``LlmUnavailableError`` (the cascade degrades)."""
    return LlmGateway(
        [build_provider(spec) for spec in provider_specs(settings)],
        TokenBudget(settings.llm_daily_token_budget),
        breaker_failures=settings.llm_breaker_failures,
        breaker_open_s=settings.llm_breaker_open_s,
        max_retries=settings.llm_max_retries,
        prices=gateway_prices(settings),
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
    "ProviderSpec",
    "ScriptedProvider",
    "TokenBudget",
    "build_gateway",
    "build_provider",
    "configured_model_ids",
    "gateway_prices",
    "provider_specs",
]

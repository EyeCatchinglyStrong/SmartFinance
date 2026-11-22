"""Thresholds and LLM routing that change without a restart (architecture §8.3, §12.2).

``SF_AI_RUNTIME_CONFIG_FILE`` names a TOML file, in production a mounted ConfigMap. Its
keys are the settings in ``HOT_SETTINGS``, spelled like their environment variables without
the prefix. The effective configuration is always the environment overlaid with the file
as it is now, so deleting a key from the file goes back to the environment's value.

The file is polled, and a change applies to work that starts after it. A file that is
missing or invalid changes nothing: the last good configuration stays until the file
is fixed. At startup there is no last good configuration, so a bad file stops the process.

API keys stay in the environment and the file cannot name them. A key belongs to its
provider name, so pointing ``llm_base_url`` at another host sends ``SF_AI_LLM_API_KEY`` there.
"""

import asyncio
import hashlib
import logging
import tomllib
from collections.abc import Sequence

from pydantic import ValidationError

from smartfinance_ai.config import Settings
from smartfinance_ai.llm import (
    LlmGateway,
    LlmProvider,
    OpenAICompatibleProvider,
    ProviderSpec,
    build_provider,
    configured_model_ids,
    gateway_prices,
    provider_specs,
)
from smartfinance_ai.observability.metrics import RUNTIME_CONFIG_RELOADS
from smartfinance_ai.pipeline import Cascade, Thresholds
from smartfinance_ai.pipeline.cache_level import CacheLevel

logger = logging.getLogger(__name__)

HOT_SETTINGS = frozenset(
    {
        "t_auto",
        "t_suggest",
        "llm_order",
        "llm_base_url",
        "llm_model",
        "llm_fallback_base_url",
        "llm_fallback_model",
        "llm_timeout_s",
        "llm_max_retries",
        "llm_input_usd_per_1k",
        "llm_output_usd_per_1k",
    }
)

# On top of the longest a call can take, before a replaced provider's connections close.
_RETIRE_MARGIN_S = 1.0


class RuntimeConfigError(ValueError):
    """The file cannot be used. The message names keys, never their values."""


def overlay(base: Settings, raw: bytes) -> Settings:
    """``base`` with the file's values, validated as settings."""
    try:
        values = tomllib.loads(raw.decode("utf-8"))
    except ValueError as exc:  # bad TOML or bad UTF-8
        raise RuntimeConfigError(f"not a TOML file: {exc}") from exc
    unknown = values.keys() - HOT_SETTINGS
    if unknown:
        raise RuntimeConfigError(f"not hot-reloadable: {', '.join(sorted(unknown))}")
    try:
        return Settings(_env_file=None, **{**base.model_dump(), **values})
    except ValidationError as exc:
        problems = [f"{'.'.join(str(part) for part in e['loc'])}: {e['msg']}" for e in exc.errors()]
        raise RuntimeConfigError("; ".join(problems)) from exc


def read_effective_settings(base: Settings) -> tuple[Settings, bytes | None]:
    """What the process starts with, and the file content it came from."""
    if base.runtime_config_file is None:
        return base, None
    try:
        raw = base.runtime_config_file.read_bytes()
    except OSError as exc:
        raise RuntimeConfigError(f"cannot read: {type(exc).__name__}") from exc
    return overlay(base, raw), raw


def cache_namespace(settings: Settings, producers: tuple[str, ...]) -> str:
    """Cached answers are only valid for the prompt and models that produced them.

    Every configured model counts, in any order: changing the routing order, or draining
    a provider during an outage, must not throw away what the cache already knows.
    """
    return f"{settings.cache_namespace}:{fingerprint(producers, configured_model_ids(settings))}"


def fingerprint(producers: tuple[str, ...], models: Sequence[str]) -> str:
    return hashlib.sha256("\n".join((*producers, *sorted(models))).encode()).hexdigest()[:12]


def _routing(settings: Settings) -> tuple[object, ...]:
    return (provider_specs(settings), settings.llm_max_retries, gateway_prices(settings))


class RuntimeConfig:
    """Follows the file and applies changes to the running components."""

    def __init__(
        self,
        base: Settings,
        effective: Settings,
        raw: bytes | None,
        *,
        cascade: Cascade,
        cache: CacheLevel,
        gateway: LlmGateway,
        producers: tuple[str, ...],
    ) -> None:
        if base.runtime_config_file is None:
            raise ValueError("runtime_config_file is not set")
        self._base = base
        self._path = base.runtime_config_file
        self._current = effective
        self._seen = raw
        self._cascade = cascade
        self._cache = cache
        self._gateway = gateway
        self._producers = producers
        self._live: dict[ProviderSpec, LlmProvider] = dict(
            zip(provider_specs(effective), gateway.providers, strict=False)
        )
        self._closing: set[asyncio.Task[None]] = set()

    @property
    def current(self) -> Settings:
        return self._current

    async def reload(self) -> bool:
        """Apply the file if it changed since the last look. True if it was applied."""
        raw: bytes | None
        try:
            raw = await asyncio.to_thread(self._path.read_bytes)
        except OSError:
            raw = None
        # A bad file is reported once, not on every poll, and retried when it changes.
        if raw == self._seen:
            return False
        self._seen = raw
        try:
            if raw is None:
                raise RuntimeConfigError("cannot read the file")
            self._apply(overlay(self._base, raw))
        except RuntimeConfigError as exc:
            RUNTIME_CONFIG_RELOADS.labels("rejected").inc()
            logger.error(
                "runtime config rejected; keeping the last good", extra={"reason": str(exc)}
            )
            return False
        RUNTIME_CONFIG_RELOADS.labels("applied").inc()
        return True

    def _apply(self, new: Settings) -> None:
        # Everything that can fail comes first, so a bad file changes nothing at all.
        old = self._current
        reroute = _routing(new) != _routing(old)
        specs = provider_specs(new)
        try:
            providers = [self._live.get(spec) or build_provider(spec) for spec in specs]
        except ValueError as exc:  # a provider without a model name
            raise RuntimeConfigError(str(exc)) from exc

        self._cascade.set_thresholds(Thresholds(new.t_auto, new.t_suggest))
        models_changed = configured_model_ids(new) != configured_model_ids(old)
        if models_changed:
            # Cached answers are valid only for the models that produced them. An answer
            # in flight now can still land under the new namespace; it keeps its model id.
            self._cache.set_namespace(cache_namespace(new, self._producers))
        if reroute:
            self._gateway.reroute(
                providers, max_retries=new.llm_max_retries, prices=gateway_prices(new)
            )
            live = dict(zip(specs, providers, strict=True))
            self._retire(
                [p for spec, p in self._live.items() if spec not in live],
                (old.llm_timeout_s + _RETIRE_MARGIN_S) * (old.llm_max_retries + 1),
            )
            self._live = live
        self._current = new
        logger.info(
            "runtime config applied",
            extra={
                "t_auto": new.t_auto,
                "t_suggest": new.t_suggest,
                "llm_providers": [spec.name for spec in specs],
                "llm_models": [spec.model for spec in specs],
                "cache_invalidated": models_changed,
            },
        )

    def _retire(self, providers: list[LlmProvider], grace_s: float) -> None:
        """Calls in flight keep the provider they started on, so close it only after them."""
        for provider in providers:
            if isinstance(provider, OpenAICompatibleProvider):
                task = asyncio.create_task(self._close_later(provider, grace_s))
                self._closing.add(task)
                task.add_done_callback(self._closing.discard)

    @staticmethod
    async def _close_later(provider: OpenAICompatibleProvider, grace_s: float) -> None:
        await asyncio.sleep(grace_s)
        await provider.aclose()


async def follow_runtime_config(runtime: RuntimeConfig, every_s: float) -> None:
    """Poll the file. A failed check only delays the next change."""
    while True:
        await asyncio.sleep(every_s)
        try:
            await runtime.reload()
        except Exception:
            logger.exception("runtime config check failed")

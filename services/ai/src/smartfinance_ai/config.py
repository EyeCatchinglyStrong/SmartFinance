"""Service configuration.

All settings come from environment variables prefixed with ``SF_AI_`` (12-factor).
Each feature adds its own settings here as it lands, so this stays the single
place to see what the service can be configured with.
"""

from decimal import Decimal
from functools import lru_cache
from pathlib import Path
from typing import Literal

from pydantic import AliasChoices, Field, SecretStr, field_validator, model_validator
from pydantic_settings import BaseSettings, SettingsConfigDict

Environment = Literal["local", "ci", "staging", "production"]
LogFormat = Literal["json", "console"]
LogLevel = Literal["DEBUG", "INFO", "WARNING", "ERROR", "CRITICAL"]
ProviderName = Literal["primary", "fallback"]


class Settings(BaseSettings):
    model_config = SettingsConfigDict(
        env_prefix="SF_AI_",
        env_file=".env",
        env_file_encoding="utf-8",
        extra="ignore",
        frozen=True,
        populate_by_name=True,
    )

    service_name: str = "smartfinance-ai"
    environment: Environment = "local"

    log_level: LogLevel = "INFO"
    log_format: LogFormat = "json"

    grpc_host: str = "0.0.0.0"  # noqa: S104 - container listens on all interfaces
    grpc_port: int = Field(default=50051, ge=1, le=65535)
    # Prometheus /metrics. 0 turns it off.
    metrics_port: int = Field(default=9100, ge=0, le=65535)
    # /healthz and /readyz of `serve`. Internal, like the metrics port. 0 turns it off.
    health_port: int = Field(default=8081, ge=0, le=65535)
    # Error tracker. Unset reports nothing. One name for all services (001 contracts §3).
    sentry_dsn: SecretStr | None = Field(
        default=None, validation_alias=AliasChoices("SF_AI_SENTRY_DSN", "SENTRY_DSN")
    )
    # OTLP/gRPC collector, e.g. http://otel-collector:4317. Unset exports no traces.
    otlp_endpoint: str | None = None
    # Share of new traces kept. A trace started upstream keeps the upstream decision.
    trace_sample_ratio: float = Field(default=1.0, ge=0.0, le=1.0)

    # Classification cascade (ADR-0005). Confidences are calibrated, so a threshold
    # means the same precision at every level.
    t_auto: float = Field(default=0.90, gt=0.0, le=1.0)
    t_suggest: float = Field(default=0.55, ge=0.0, lt=1.0)
    max_batch_items: int = Field(default=50, ge=1, le=500)
    # Below core-api's CLASSIFY_TIMEOUT (8 s), or core gives up on an answer still coming.
    level_timeout_s: float = Field(default=6.0, gt=0.0)

    # Durable stores. Unset means in-memory: fine locally, but nothing survives a
    # restart and replicas do not share what they learn.
    postgres_dsn: SecretStr | None = None
    # Owner login (role sf_ai) for `migrate` only. The service itself runs on
    # postgres_dsn, the DML-only role sf_ai_app (FR-040, data-model §1).
    migrate_postgres_dsn: SecretStr | None = None
    # Refuse to start when postgres_dsn could change the schema. Turn off only for a
    # throwaway database that has a single login.
    require_dml_only_role: bool = True
    redis_url: SecretStr | None = None
    # How often ai-api picks up dictionary changes made by the worker.
    dictionary_refresh_s: float = Field(default=5.0, gt=0.0)

    # ai-worker (architecture §10.3). Unset URL: the worker refuses to start.
    rabbitmq_url: SecretStr | None = None
    worker_prefetch: int = Field(default=8, ge=1, le=256)
    # A backfill has no client waiting, so a level may take far longer than on a request.
    worker_timeout_s: float = Field(default=60.0, gt=0.0)
    skeleton_retention_days: int = Field(default=90, ge=1)
    # Devices that have to send a message format before an admin may see samples of it or the
    # LLM is asked for a template. Three is the contract's k: fewer could point at a person.
    induction_min_devices: int = Field(default=3, ge=3)
    # How often the worker looks for formats to propose a template for. The admin portal
    # promises a proposal within an hour (018). Without an LLM nothing is proposed.
    induction_interval_s: float = Field(default=300.0, gt=0.0)

    # Log of classification calls (§9.1). Needs Postgres. Turning it off stops writing;
    # what was written is still purged by the worker.
    call_log_enabled: bool = True
    call_log_retention_days: int = Field(default=30, ge=1)
    call_log_flush_s: float = Field(default=5.0, gt=0.0)
    # Entries waiting for a write, per process. Beyond this they are dropped and counted.
    call_log_max_buffered: int = Field(default=10_000, ge=1)

    # Gates of the admin's quality dashboard (018). It shows the service as unhealthy while one
    # fails. The accuracy is QA-5's. The others depend on the traffic, so they are off.
    quality_min_accuracy: float = Field(default=0.9, ge=0.0, le=1.0)
    quality_max_llm_share: float | None = Field(default=None, ge=0.0, le=1.0)
    quality_max_uncategorized_rate: float | None = Field(default=None, ge=0.0, le=1.0)

    # Help assistant: how close a question must be to an article to be in scope (CSLS).
    assistant_min_score: float = Field(default=0.0, ge=-2.0, le=2.0)
    # For the LLM, retries and failover included. Past it the closest article is the answer.
    # Below core-api's 5 s KnowledgeTimeout.
    assistant_timeout_s: float = Field(default=4.0, gt=0.0)
    # The same for a query about the ledger. Past it the closest categories are the answer.
    search_timeout_s: float = Field(default=4.0, gt=0.0)

    # Fitted calibrators from `smartfinance-ai calibrate`. Unset = conservative priors.
    calibration_file: Path | None = None

    # Dictionary level: curated or k-anonymously promoted entries.
    dictionary_confidence: float = Field(default=0.97, gt=0.0, le=1.0)

    # Feedback promotion (architecture §7.4, open question Q6).
    promotion_k: int = Field(default=5, ge=1)
    promotion_min_agreement: float = Field(default=0.8, gt=0.5, le=1.0)
    vote_retention_days: int = Field(default=180, ge=1)

    # Prediction cache level. Bump the namespace to invalidate every cached answer,
    # e.g. after a taxonomy or prompt change that makes old answers wrong.
    cache_namespace: str = "v1"
    cache_ttl_s: int = Field(default=7 * 24 * 3600, ge=60)
    cache_max_entries: int = Field(default=100_000, ge=1)

    # Retrieval level (L4): nearest labeled merchants by a CPU embedding model.
    # Model files come from `smartfinance-ai download-model`; if they are missing the
    # cascade runs without this level.
    retrieval_enabled: bool = True
    embedding_model_dir: Path = Path(".models/multilingual-e5-small")
    embedding_hub_url: str = "https://huggingface.co"  # or a mirror, e.g. hf-mirror.com
    embedding_threads: int = Field(default=1, ge=1, le=16)
    retrieval_k: int = Field(default=5, ge=1, le=50)
    # Include taxonomy labels ("کافه" → food.cafe) as anchors next to merchant names.
    retrieval_label_anchors: bool = True

    # LLM gateway (ADR-0010). Any OpenAI-compatible endpoint works: hosted
    # providers, or a self-hosted vLLM / Ollama as fallback. No base URL = LLM off.
    llm_base_url: str | None = None
    llm_api_key: SecretStr | None = None
    llm_model: str = ""
    llm_fallback_base_url: str | None = None
    llm_fallback_api_key: SecretStr | None = None
    llm_fallback_model: str = ""
    # The order providers are tried in. A provider left out gets no traffic.
    llm_order: tuple[ProviderName, ...] = ("primary", "fallback")
    # One provider attempt. Hosted answers take up to 3.3 s at p95 (evals/README.md).
    llm_timeout_s: float = Field(default=4.0, gt=0.0)
    llm_max_retries: int = Field(default=1, ge=0, le=3)
    # Per replica. With N replicas the cluster-wide cap is N times this.
    llm_daily_token_budget: int = Field(default=2_000_000, ge=0)
    llm_breaker_failures: int = Field(default=5, ge=1)
    llm_breaker_open_s: float = Field(default=30.0, gt=0.0)
    # For llm_cost_usd_cents_total. The fallback is assumed self-hosted, so it costs nothing.
    llm_input_usd_per_1k: Decimal = Field(default=Decimal(0), ge=0)
    llm_output_usd_per_1k: Decimal = Field(default=Decimal(0), ge=0)
    # Distinct merchants per LLM call; the taxonomy in the prompt is paid once per batch.
    llm_batch_size: int = Field(default=10, ge=1, le=50)
    # Labeled merchants shown per item as evidence (RAG). 0 turns it off.
    llm_few_shot_k: int = Field(default=3, ge=0, le=10)

    # Speech to text for voice labelling (feature 022, ADR-0017). Any OpenAI-compatible
    # /audio/transcriptions endpoint. Left unset, it reuses the LLM gateway's primary
    # endpoint and key, which is the usual deployment; no endpoint at all = voice off.
    stt_base_url: str | None = None
    stt_api_key: SecretStr | None = None
    stt_model: str = "groq.whisper-large-v3"
    # Tried once on the same endpoint if the first model fails.
    stt_fallback_model: str = "whisper-1"
    # One model's turn. The fallback model gets what is left of voice_timeout_s.
    stt_timeout_s: float = Field(default=12.0, gt=0.0)
    # Merchant names sent as recognition vocabulary. Brand names are where Persian
    # recognition fails; 0 turns the vocabulary off.
    stt_vocabulary_chars: int = Field(default=700, ge=0, le=4000)
    # Voice labelling gets its own LLM timeout and its own budget. Classification is a
    # background batch with a short limit; this is a person holding a phone waiting for one
    # answer, and its prompt carries the taxonomy and the candidate rows, so it does not fit
    # in the batch timeout. Measured: the batch timeout made every voice call fall back to
    # the deterministic matcher without an error.
    voice_llm_timeout_s: float = Field(default=12.0, gt=0.0)
    # Everything a voice call waits for, together. Below core's VoiceTimeout (25 s), so the
    # deterministic matcher still gets to answer when recognition or the LLM is slow.
    voice_timeout_s: float = Field(default=22.0, gt=0.0)
    # A phrase asked twice inside this window is the same question: the user tapped
    # again, or the app retried. Short, because the cached value holds the transcript
    # and the ledger moves on. Zero entries turns the cache off.
    voice_cache_entries: int = Field(default=512, ge=0)
    voice_cache_ttl_s: float = Field(default=300.0, gt=0.0)

    # TOML overriding thresholds and LLM routing; a change applies without a restart.
    # See runtime_config.py for which settings it may hold. Unset: environment only.
    runtime_config_file: Path | None = None
    runtime_config_refresh_s: float = Field(default=5.0, gt=0.0)

    @field_validator("environment", mode="before")
    @classmethod
    def _one_name_for_production(cls, value: object) -> object:
        """``production`` is what the other services call it; ``prod`` was this one's."""
        return "production" if value == "prod" else value

    @model_validator(mode="after")
    def _thresholds_ordered(self) -> "Settings":
        if self.t_suggest >= self.t_auto:
            raise ValueError("t_suggest must be lower than t_auto")
        return self

    @model_validator(mode="after")
    def _order_has_no_repeats(self) -> "Settings":
        if len(set(self.llm_order)) != len(self.llm_order):
            raise ValueError("llm_order must not repeat a provider")
        return self


@lru_cache(maxsize=1)
def get_settings() -> Settings:
    """Process-wide settings, read once."""
    return Settings()

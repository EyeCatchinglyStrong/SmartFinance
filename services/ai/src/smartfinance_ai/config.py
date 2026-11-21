"""Service configuration.

All settings come from environment variables prefixed with ``SF_AI_`` (12-factor).
Each feature adds its own settings here as it lands, so this stays the single
place to see what the service can be configured with.
"""

from functools import lru_cache
from typing import Literal

from pydantic import Field
from pydantic_settings import BaseSettings, SettingsConfigDict

Environment = Literal["local", "ci", "staging", "prod"]
LogFormat = Literal["json", "console"]
LogLevel = Literal["DEBUG", "INFO", "WARNING", "ERROR", "CRITICAL"]


class Settings(BaseSettings):
    model_config = SettingsConfigDict(
        env_prefix="SF_AI_",
        env_file=".env",
        env_file_encoding="utf-8",
        extra="ignore",
        frozen=True,
    )

    service_name: str = "smartfinance-ai"
    environment: Environment = "local"

    log_level: LogLevel = "INFO"
    log_format: LogFormat = "json"

    grpc_host: str = "0.0.0.0"  # noqa: S104 - container listens on all interfaces
    grpc_port: int = Field(default=50051, ge=1, le=65535)


@lru_cache(maxsize=1)
def get_settings() -> Settings:
    """Process-wide settings, read once."""
    return Settings()

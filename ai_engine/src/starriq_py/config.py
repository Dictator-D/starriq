from functools import lru_cache

from pydantic import Field
from pydantic_settings import BaseSettings, SettingsConfigDict


class EngineSettings(BaseSettings):
    """Environment-driven settings for the StarrIQ Python Intelligence Engine."""

    model_config = SettingsConfigDict(
        env_file=".env",
        env_file_encoding="utf-8",
        extra="ignore",
    )

    environment: str = Field(default="production", alias="ENVIRONMENT")
    allowed_origins: str = Field(default="*", alias="ALLOWED_ORIGINS")
    python_engine_secret: str = Field(default="", alias="PYTHON_ENGINE_SECRET")

    # Optional Supercell static-IP proxy configuration
    brawl_stars_api_base: str = Field(
        default="https://api.brawlstars.com/v1",
        alias="BRAWL_STARS_API_BASE",
    )
    brawl_stars_api_token: str = Field(default="", alias="BRAWL_STARS_API_TOKEN")

    # Live BrawlAPI catalog (no auth required)
    brawlapi_base: str = Field(
        default="https://api.brawlapi.com/v1",
        alias="BRAWLAPI_BASE",
    )
    brawlify_cdn_base: str = Field(
        default="https://cdn.brawlify.com",
        alias="BRAWLIFY_CDN_BASE",
    )

    # Cloudflare KV REST sync credentials (used by meta_sync CLI pipeline)
    cf_account_id: str = Field(default="", alias="CF_ACCOUNT_ID")
    cf_kv_namespace_id: str = Field(default="", alias="CF_KV_NAMESPACE_ID")
    cf_api_token: str = Field(default="", alias="CF_API_TOKEN")

    http_timeout_seconds: float = Field(default=12.0, alias="HTTP_TIMEOUT_SECONDS")


@lru_cache(maxsize=1)
def get_settings() -> EngineSettings:
    return EngineSettings()

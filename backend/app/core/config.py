from pydantic_settings import BaseSettings, SettingsConfigDict
from typing import List


class Settings(BaseSettings):
    PROJECT_NAME: str = "VillageNova Backend API"
    VERSION: str = "1.0.0-live"
    RELEASE_TAG: str = "v1.0.0-live"
    ENVIRONMENT: str = "production"
    API_V1_PREFIX: str = "/v1"
    DEBUG: bool = False

    # Supabase Configuration
    SUPABASE_URL: str = "https://udncpejresbvgqksedip.supabase.co"
    SUPABASE_KEY: str = "placeholder-anon-key"
    SUPABASE_ANON_KEY: str = ""
    SUPABASE_SERVICE_ROLE_KEY: str = "placeholder-service-role-key"
    SUPABASE_JWT_SECRET: str = "placeholder-jwt-secret"

    # Database Configuration (PostgreSQL / Supabase connection pooling)
    DATABASE_URL: str = "postgresql+asyncpg://postgres:postgres@localhost:5432/villagenova"

    # AI Configuration (Google Gemini Production Quota & Multi-Model Redundancy)
    GEMINI_API_KEY: str = "placeholder-gemini-key"
    GEMINI_MODEL: str = "gemini-3.1-flash-lite"
    GEMINI_FALLBACK_MODELS: List[str] = ["gemini-3.1-flash-lite", "gemini-3-flash-preview", "gemini-3.5-flash", "gemini-3.1-flash-lite-preview"]
    GEMINI_DAILY_QUOTA_LIMIT: int = 100000
    GEMINI_RPM_LIMIT: int = 1200

    # Bhashini National Language AI (ULCA ASR / TTS Pipeline — Week 20)
    BHASHINI_API_KEY: str = ""
    BHASHINI_USER_ID: str = ""
    BHASHINI_INFERENCE_URL: str = "https://dhruva-api.bhashini.gov.in/services/inference/pipeline"

    # Redis Cache Configuration
    REDIS_URL: str = "redis://localhost:6379/0"

    # CORS Allowed Origins
    CORS_ORIGINS: List[str] = ["*"]

    model_config = SettingsConfigDict(
        env_file=(".env", "../.env"),
        env_file_encoding="utf-8",
        extra="ignore"
    )


settings = Settings()

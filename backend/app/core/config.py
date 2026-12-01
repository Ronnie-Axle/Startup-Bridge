from pydantic_settings import BaseSettings
from pydantic import field_validator
from functools import lru_cache
from typing import List
from urllib.parse import parse_qsl, urlencode, urlsplit, urlunsplit


def _to_asyncpg_url(url: str) -> str:
    """Normalise a Postgres URL for SQLAlchemy's asyncpg driver.

    Managed providers (Neon, Render, Heroku, ...) hand out libpq-style URLs
    such as ``postgresql://u:p@host/db?sslmode=require&channel_binding=require``.
    The async engine instead needs the ``postgresql+asyncpg`` scheme, asyncpg's
    ``ssl`` option rather than libpq's ``sslmode``, and must not be given
    libpq-only options such as ``channel_binding`` (asyncpg rejects unknown
    parameters). Non-Postgres URLs (e.g. sqlite+aiosqlite) pass through as-is.
    """
    if not url or "postgresql" not in url:
        return url
    if url.startswith("postgres://"):
        url = "postgresql://" + url[len("postgres://"):]
    parts = urlsplit(url)
    if parts.scheme in ("postgresql", "postgresql+psycopg2", "postgresql+psycopg"):
        scheme = "postgresql+asyncpg"
    elif parts.scheme == "postgresql+asyncpg":
        scheme = parts.scheme
    else:
        return url
    params = dict(parse_qsl(parts.query, keep_blank_values=True))
    if "sslmode" in params:
        params.setdefault("ssl", params.pop("sslmode"))
    params.pop("channel_binding", None)
    return urlunsplit((scheme, parts.netloc, parts.path, urlencode(params), parts.fragment))


class Settings(BaseSettings):
    # App
    APP_NAME: str = "Startup-Bridge API"
    APP_VERSION: str = "1.0.0"
    DEBUG: bool = False
    API_V1_STR: str = "/api/v1"
    FRONTEND_URL: str = "http://localhost:8080"

    # Uploads
    MAX_UPLOAD_SIZE_MB: int = 25
    ALLOWED_MIME_TYPES: List[str] = [
        "application/pdf",
        "application/msword",
        "application/vnd.openxmlformats-officedocument.wordprocessingml.document",
        "image/png",
        "image/jpeg",
    ]

    # Local media storage (profile images). Documents go to S3/MinIO, but small
    # profile images must persist even when object storage is unreachable.
    MEDIA_ROOT: str = "media"
    MEDIA_URL_PREFIX: str = "/media"
    MAX_IMAGE_SIZE_MB: int = 5

    # Auth policy
    PASSWORD_MIN_LENGTH: int = 8
    REQUIRE_EMAIL_VERIFICATION: bool = False  # enable in production
    AUTH_RATE_LIMIT_PER_MINUTE: int = 10

    # Database
    DATABASE_URL: str
    DATABASE_POOL_SIZE: int = 10
    DATABASE_MAX_OVERFLOW: int = 20

    @field_validator("DATABASE_URL")
    @classmethod
    def _normalise_database_url(cls, value: str) -> str:
        return _to_asyncpg_url(value)

    # Redis
    REDIS_URL: str = "redis://localhost:6379/0"

    # Security
    SECRET_KEY: str
    ACCESS_TOKEN_EXPIRE_MINUTES: int = 60
    REFRESH_TOKEN_EXPIRE_DAYS: int = 30
    ALGORITHM: str = "HS256"

    # Storage (AWS S3 or MinIO)
    S3_BUCKET_NAME: str
    S3_REGION: str = "af-south-1"
    AWS_ACCESS_KEY_ID: str
    AWS_SECRET_ACCESS_KEY: str
    S3_ENDPOINT_URL: str | None = None  # set for MinIO

    # AI Agent Service
    AI_AGENT_SERVICE_URL: str = "http://ai_agents:8001"
    AI_AGENT_API_KEY: str

    # Celery
    CELERY_BROKER_URL: str = "redis://localhost:6379/1"
    CELERY_RESULT_BACKEND: str = "redis://localhost:6379/2"

    # Email (SendGrid or SMTP)
    SENDGRID_API_KEY: str | None = None
    SMTP_HOST: str | None = None
    SMTP_PORT: int = 587
    EMAILS_FROM_EMAIL: str = "noreply@startupbridge.ug"

    # CORS
    ALLOWED_ORIGINS: List[str] = ["http://localhost:3000"]

    # Uganda-specific regulatory desk codes
    REGULATORY_DESKS: List[str] = [
        "URA",        # Uganda Revenue Authority
        "URSB",       # Uganda Registration Services Bureau
        "NEMA",       # National Environment Management Authority
        "FIA",        # Financial Intelligence Authority
        "BOU",        # Bank of Uganda
        "UCC",        # Uganda Communications Commission
        "PPDA",       # Public Procurement & Disposal of Public Assets
        "UNBS",       # Uganda National Bureau of Standards
    ]

    class Config:
        env_file = ".env"
        case_sensitive = True


@lru_cache()
def get_settings() -> Settings:
    return Settings()


settings = get_settings()

from pydantic_settings import BaseSettings
from functools import lru_cache
from typing import List


class Settings(BaseSettings):
    # App
    APP_NAME: str = "Startup-Bridge API"
    APP_VERSION: str = "1.0.0"
    DEBUG: bool = False
    API_V1_STR: str = "/api/v1"

    # Database
    DATABASE_URL: str
    DATABASE_POOL_SIZE: int = 10
    DATABASE_MAX_OVERFLOW: int = 20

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

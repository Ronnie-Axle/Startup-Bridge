"""Redis-backed rate limiting for sensitive endpoints (e.g. auth).

Fails open: if Redis is unreachable the request is allowed rather than blocking
the whole API, and a warning is emitted so the issue is visible.
"""
import logging
from fastapi import HTTPException, Request, status

from app.core.config import settings

logger = logging.getLogger(__name__)

try:  # redis is optional at import time (e.g. during unit tests)
    from redis import asyncio as aioredis
except Exception:  # pragma: no cover
    aioredis = None  # type: ignore

_redis_client = None


def _get_client():
    global _redis_client
    if aioredis is None:
        return None
    if _redis_client is None:
        _redis_client = aioredis.from_url(settings.REDIS_URL, decode_responses=True)
    return _redis_client


async def enforce_rate_limit(request: Request, bucket: str, limit: int, window_seconds: int = 60) -> None:
    """Sliding-window counter keyed by client IP + bucket.

    Raises HTTP 429 when the caller exceeds ``limit`` requests per window.
    """
    client = _get_client()
    if client is None:
        return
    client_ip = request.client.host if request.client else "unknown"
    key = f"ratelimit:{bucket}:{client_ip}"
    try:
        current = await client.incr(key)
        if current == 1:
            await client.expire(key, window_seconds)
        if current > limit:
            raise HTTPException(
                status_code=status.HTTP_429_TOO_MANY_REQUESTS,
                detail="Too many requests. Please try again later.",
            )
    except HTTPException:
        raise
    except Exception as exc:  # pragma: no cover - fail open on infra errors
        logger.warning("Rate limiter unavailable (%s); allowing request", exc)


async def auth_rate_limit(request: Request) -> None:
    """Dependency target for auth endpoints (per-IP)."""
    await enforce_rate_limit(request, "auth", settings.AUTH_RATE_LIMIT_PER_MINUTE)

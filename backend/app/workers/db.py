"""Helpers for running async database work from the synchronous Celery workers."""
import asyncio
from typing import Any, Awaitable, Callable

from app.core.database import AsyncSessionLocal, engine


async def _with_session(fn: Callable[[Any], Awaitable[Any]]) -> Any:
    try:
        async with AsyncSessionLocal() as session:
            try:
                result = await fn(session)
                await session.commit()
                return result
            except Exception:
                await session.rollback()
                raise
    finally:
        # Each Celery task runs inside its own asyncio.run() event loop, but the
        # pooled asyncpg connections remain bound to the loop that created them.
        # Dispose the pool before the loop closes so the next task does not reuse
        # a connection from a dead loop ("Event loop is closed" / "another
        # operation is in progress").
        await engine.dispose()


def run_with_session(fn: Callable[[Any], Awaitable[Any]]) -> Any:
    """Execute ``fn(session)`` inside a fresh async session/event loop and commit."""
    return asyncio.run(_with_session(fn))

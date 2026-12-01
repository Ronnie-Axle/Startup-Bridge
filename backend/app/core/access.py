"""Ownership / authorization helpers shared across endpoints.

Centralises the "can this user act on this resource?" decision so that every
endpoint enforces the same rule (preventing IDOR regressions).
"""
from fastapi import HTTPException, status
from sqlalchemy.ext.asyncio import AsyncSession

from app.models.document import Document
from app.models.startup import Startup
from app.models.user import User, UserRole


async def get_owned_startup(
    startup_id: str,
    user: User,
    db: AsyncSession,
    *,
    for_write: bool = False,
) -> Startup:
    """Return the startup if the user may access it, else raise 404/403.

    404 is returned when the resource does not exist; 403 when it exists but the
    caller is not permitted to touch it.
    """
    startup = await db.get(Startup, startup_id)
    if not startup:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Startup not found")

    if user.role == UserRole.ADMIN:
        return startup

    if startup.founder_id != user.id:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="You do not have access to this startup.",
        )
    return startup


async def get_owned_document(
    document_id: str,
    user: User,
    db: AsyncSession,
) -> Document:
    document = await db.get(Document, document_id)
    if not document:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Document not found")

    if user.role == UserRole.ADMIN:
        return document

    startup = await db.get(Startup, document.startup_id)
    if not startup or startup.founder_id != user.id:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="You do not have access to this document.",
        )
    return document

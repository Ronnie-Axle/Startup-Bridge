from fastapi import Depends, Header, HTTPException, status
from fastapi.security import OAuth2PasswordBearer
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import settings
from app.core.database import get_db
from app.core.security import decode_token
from app.models.user import User, UserRole

oauth2_scheme = OAuth2PasswordBearer(tokenUrl="/api/v1/auth/login")
oauth2_scheme_optional = OAuth2PasswordBearer(tokenUrl="/api/v1/auth/login", auto_error=False)


async def get_current_user(
    token: str = Depends(oauth2_scheme),
    db: AsyncSession = Depends(get_db),
) -> User:
    payload = decode_token(token)
    if payload.get("type") != "access":
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid token type",
            headers={"WWW-Authenticate": "Bearer"},
        )

    subject = payload.get("sub")
    if not subject:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid token subject",
            headers={"WWW-Authenticate": "Bearer"},
        )

    user = await db.get(User, subject)
    if not user or not user.is_active:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="User not found or inactive",
            headers={"WWW-Authenticate": "Bearer"},
        )
    return user


async def get_optional_current_user(
    token: str | None = Depends(oauth2_scheme_optional),
    db: AsyncSession = Depends(get_db),
) -> User | None:
    """Resolve the caller when an access token is supplied, otherwise ``None``.

    Used by endpoints that accept either a service-to-service key or an
    authenticated end-user (e.g. presigned download URLs)."""
    if not token:
        return None
    payload = decode_token(token)
    if payload.get("type") != "access":
        return None
    subject = payload.get("sub")
    if not subject:
        return None
    user = await db.get(User, subject)
    if not user or not user.is_active:
        return None
    return user


async def get_current_verified_user(current_user: User = Depends(get_current_user)) -> User:
    """Like get_current_user but rejects unverified accounts when the deployment
    requires e-mail verification."""
    if settings.REQUIRE_EMAIL_VERIFICATION and not current_user.is_verified:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="E-mail address is not verified.",
        )
    return current_user


def require_role(*roles: UserRole):
    """Dependency factory enforcing role-based access control.

    Usage: ``Depends(require_role(UserRole.REGULATOR, UserRole.ADMIN))``
    """

    async def _dependency(current_user: User = Depends(get_current_user)) -> User:
        if current_user.role not in roles:
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail="Insufficient permissions for this action.",
            )
        return current_user

    return _dependency


async def require_internal_key(x_internal_key: str | None = Header(default=None)) -> None:
    """Guards service-to-service endpoints with the shared AI agent API key."""
    if not settings.AI_AGENT_API_KEY or x_internal_key != settings.AI_AGENT_API_KEY:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Invalid internal key.",
        )

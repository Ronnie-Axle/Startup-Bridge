from fastapi import APIRouter, Depends, HTTPException, status
from fastapi.security import OAuth2PasswordRequestForm
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy import select, update
from pydantic import BaseModel, EmailStr, Field, field_validator

from app.core.config import settings
from app.core.database import get_db
from app.core.dependencies import get_current_user
from app.core.ratelimit import auth_rate_limit
from app.core.security import (
    hash_password, verify_password,
    create_access_token, create_refresh_token, create_email_verification_token, decode_token,
)
from app.models.user import User, UserRole
from app.services import audit, notifications

router = APIRouter(prefix="/auth", tags=["auth"])

# Roles a user may self-assign at sign-up. Privileged roles are provisioned by
# an administrator, never through the public registration endpoint.
_SELF_ASSIGNABLE_ROLES = {UserRole.FOUNDER, UserRole.INVESTOR}


class RegisterRequest(BaseModel):
    email: EmailStr
    password: str = Field(..., min_length=settings.PASSWORD_MIN_LENGTH, max_length=128)
    full_name: str = Field(..., min_length=2, max_length=255)
    phone: str | None = Field(default=None, max_length=30)
    role: UserRole = UserRole.FOUNDER

    @field_validator("role")
    @classmethod
    def _validate_role(cls, value: UserRole) -> UserRole:
        if value not in _SELF_ASSIGNABLE_ROLES:
            raise ValueError("Role may only be 'founder' or 'investor' at registration.")
        return value

    @field_validator("password")
    @classmethod
    def _validate_password_bytes(cls, value: str) -> str:
        # bcrypt silently truncates at 72 bytes; reject rather than truncate.
        if len(value.encode("utf-8")) > 72:
            raise ValueError("Password is too long (max 72 bytes).")
        return value


class TokenResponse(BaseModel):
    access_token: str
    refresh_token: str
    token_type: str = "bearer"


class RefreshRequest(BaseModel):
    refresh_token: str


class VerifyEmailRequest(BaseModel):
    token: str


def _issue_tokens(user: User) -> TokenResponse:
    return TokenResponse(
        access_token=create_access_token(user.id),
        refresh_token=create_refresh_token(user.id, token_version=user.token_version or 0),
    )


@router.post("/register", status_code=status.HTTP_201_CREATED)
async def register(
    payload: RegisterRequest,
    db: AsyncSession = Depends(get_db),
    _: None = Depends(auth_rate_limit),
):
    existing = await db.execute(select(User).where(User.email == payload.email))
    if existing.scalar_one_or_none():
        raise HTTPException(status_code=400, detail="Email already registered")

    user = User(
        email=payload.email,
        hashed_password=hash_password(payload.password),
        full_name=payload.full_name,
        phone=payload.phone,
        role=payload.role,
    )
    db.add(user)
    await db.flush()

    verification_token = create_email_verification_token(user.id)
    await notifications.send_verification_email(user.email, verification_token)
    await audit.record(
        db,
        action="user.registered",
        actor_id=user.id,
        resource_type="user",
        resource_id=user.id,
        details={"role": user.role.value},
    )

    return {
        "id": user.id,
        "email": user.email,
        "role": user.role,
        "verification_required": settings.REQUIRE_EMAIL_VERIFICATION,
    }


@router.post("/login", response_model=TokenResponse)
async def login(
    form: OAuth2PasswordRequestForm = Depends(),
    db: AsyncSession = Depends(get_db),
    _: None = Depends(auth_rate_limit),
):
    result = await db.execute(select(User).where(User.email == form.username))
    user = result.scalar_one_or_none()
    if not user or not verify_password(form.password, user.hashed_password):
        raise HTTPException(status_code=401, detail="Invalid credentials")
    if not user.is_active:
        raise HTTPException(status_code=403, detail="Account disabled")
    if settings.REQUIRE_EMAIL_VERIFICATION and not user.is_verified:
        raise HTTPException(status_code=403, detail="Email address is not verified")

    await audit.record(
        db, action="user.login", actor_id=user.id, resource_type="user", resource_id=user.id
    )
    return _issue_tokens(user)


@router.post("/refresh", response_model=TokenResponse)
async def refresh_token(
    payload: RefreshRequest,
    db: AsyncSession = Depends(get_db),
    _: None = Depends(auth_rate_limit),
):
    claims = decode_token(payload.refresh_token)
    if claims.get("type") != "refresh":
        raise HTTPException(status_code=401, detail="Invalid token type")

    user = await db.get(User, claims.get("sub"))
    if not user or not user.is_active:
        raise HTTPException(status_code=401, detail="User not found")

    # Rotation: a refresh token is only valid for the user's current version.
    if claims.get("ver") != (user.token_version or 0):
        raise HTTPException(status_code=401, detail="Refresh token has been revoked")

    user.token_version = (user.token_version or 0) + 1
    await db.flush()

    return _issue_tokens(user)


@router.post("/logout", status_code=status.HTTP_204_NO_CONTENT)
async def logout(
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """Revoke all outstanding refresh tokens for the current user."""
    await db.execute(
        update(User)
        .where(User.id == current_user.id)
        .values(token_version=(current_user.token_version or 0) + 1)
    )
    await audit.record(
        db, action="user.logout", actor_id=current_user.id, resource_type="user",
        resource_id=current_user.id,
    )
    return None


@router.post("/verify-email")
async def verify_email(payload: VerifyEmailRequest, db: AsyncSession = Depends(get_db)):
    claims = decode_token(payload.token)
    if claims.get("type") != "email_verify":
        raise HTTPException(status_code=400, detail="Invalid verification token")

    user = await db.get(User, claims.get("sub"))
    if not user:
        raise HTTPException(status_code=400, detail="Invalid verification token")

    user.is_verified = True
    await db.flush()
    await audit.record(
        db, action="user.email_verified", actor_id=user.id, resource_type="user",
        resource_id=user.id,
    )
    return {"email": user.email, "is_verified": True}


@router.post("/resend-verification")
async def resend_verification(
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
    _: None = Depends(auth_rate_limit),
):
    if current_user.is_verified:
        return {"detail": "Email already verified."}
    token = create_email_verification_token(current_user.id)
    await notifications.send_verification_email(current_user.email, token)
    return {"detail": "Verification email sent."}


@router.get("/me")
async def me(current_user: User = Depends(get_current_user)):
    return {
        "id": current_user.id,
        "email": current_user.email,
        "full_name": current_user.full_name,
        "role": current_user.role,
        "is_verified": current_user.is_verified,
        "organisation": current_user.organisation,
        "regulatory_desk": current_user.regulatory_desk,
    }


class ProfileUpdate(BaseModel):
    full_name: str | None = Field(default=None, min_length=2, max_length=255)
    phone: str | None = Field(default=None, max_length=30)
    organisation: str | None = Field(default=None, max_length=255)
    role: UserRole | None = None

    @field_validator("role")
    @classmethod
    def _validate_role(cls, value: UserRole | None) -> UserRole | None:
        if value is not None and value not in _SELF_ASSIGNABLE_ROLES:
            raise ValueError("Role may only be changed to 'founder' or 'investor'.")
        return value


@router.patch("/me")
async def update_me(
    payload: ProfileUpdate,
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """Update the calling user's own profile (name, phone, organisation, role)."""
    changes = payload.model_dump(exclude_none=True)
    for field, value in changes.items():
        setattr(current_user, field, value)
    await db.flush()
    await audit.record(
        db,
        action="user.profile_updated",
        actor_id=current_user.id,
        resource_type="user",
        resource_id=current_user.id,
        details={"fields": list(changes.keys())},
    )
    return {
        "id": current_user.id,
        "email": current_user.email,
        "full_name": current_user.full_name,
        "role": current_user.role,
        "is_verified": current_user.is_verified,
        "organisation": current_user.organisation,
        "regulatory_desk": current_user.regulatory_desk,
    }

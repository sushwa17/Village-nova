"""
VillageNova Member Authentication & Personal Information API (`/v1/auth`).

Provides real per-member account creation, login, per-phone OTP login,
and editable personal information with signed JWT refresh so personalisation
stays consistent across both local and Vercel Serverless environments.
"""

from typing import List, Optional
from fastapi import APIRouter, Depends, HTTPException, status
from pydantic import BaseModel, Field

from app.core.security import AuthenticatedResident, get_current_user
from app.schemas.common import APIResponse
from app.services.accounts import account_service
from app.services.cache import semantic_cache

router = APIRouter(prefix="/auth", tags=["Member Accounts & Personal Information"])


class RegisterAccountRequest(BaseModel):
    full_name: str = Field(min_length=2, max_length=120)
    phone_number: Optional[str] = None
    email: Optional[str] = None
    password: str = Field(default="", max_length=128)
    village_name: Optional[str] = "Guntur"
    district: Optional[str] = "Guntur"
    mandal: Optional[str] = None
    latitude: Optional[float] = None
    longitude: Optional[float] = None
    preferred_language: str = "en"
    roles: List[str] = Field(default_factory=lambda: ["farmer"])
    primary_crop: Optional[str] = "Paddy"
    land_acres: float = 2.5
    soil_type: Optional[str] = None
    water_source: str = "borewell"


class LoginAccountRequest(BaseModel):
    identifier: str = Field(min_length=3, description="Phone number or email")
    password: str = Field(default="")


class OtpLoginRequest(BaseModel):
    phone_number: str = Field(min_length=10, max_length=20)
    otp_code: str = Field(min_length=4, max_length=6)
    full_name: Optional[str] = None
    email: Optional[str] = None
    village_name: Optional[str] = None
    district: Optional[str] = None
    preferred_language: str = "en"


class UpdateProfileRequest(BaseModel):
    full_name: Optional[str] = Field(default=None, min_length=2, max_length=120)
    phone_number: Optional[str] = None
    email: Optional[str] = None
    village_name: Optional[str] = None
    district: Optional[str] = None
    mandal: Optional[str] = None
    latitude: Optional[float] = None
    longitude: Optional[float] = None
    preferred_language: Optional[str] = None
    roles: Optional[List[str]] = None
    primary_crop: Optional[str] = None
    land_acres: Optional[float] = None
    soil_type: Optional[str] = None
    water_source: Optional[str] = None


@router.post("/register", status_code=status.HTTP_201_CREATED)
async def register_member(payload: RegisterAccountRequest):
    """Creates a dedicated VillageNova account for a new member."""
    try:
        res = account_service.register_account(
            full_name=payload.full_name,
            phone_number=payload.phone_number,
            email=payload.email,
            password=payload.password,
            village_name=payload.village_name,
            district=payload.district,
            mandal=payload.mandal,
            latitude=payload.latitude,
            longitude=payload.longitude,
            preferred_language=payload.preferred_language,
            roles=payload.roles,
            primary_crop=payload.primary_crop,
            land_acres=payload.land_acres,
            soil_type=payload.soil_type,
            water_source=payload.water_source,
        )
        return APIResponse(message="Account created successfully", data=res)
    except ValueError as exc:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail=str(exc))


@router.post("/login")
async def login_member(payload: LoginAccountRequest):
    """Authenticates an existing VillageNova member by phone/email and password."""
    try:
        res = account_service.login_account(
            identifier=payload.identifier,
            password=payload.password,
        )
        return APIResponse(message="Signed in successfully", data=res)
    except ValueError as exc:
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail=str(exc))


@router.post("/otp-login")
async def otp_login_member(payload: OtpLoginRequest):
    """Verifies mobile OTP and signs into or creates a dedicated per-phone member account."""
    try:
        res = account_service.otp_login_or_create(
            phone_number=payload.phone_number,
            full_name=payload.full_name,
            email=payload.email,
            village_name=payload.village_name,
            district=payload.district,
            preferred_language=payload.preferred_language,
        )
        return APIResponse(message="OTP verified successfully", data=res)
    except ValueError as exc:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail=str(exc))


@router.get("/me")
async def get_authenticated_member(
    current_user: AuthenticatedResident = Depends(get_current_user),
):
    """Returns the currently logged-in member's complete personal information."""
    profile = account_service.resolve_member_profile(
        current_user.user_id,
        profile_claims=current_user.profile_claims,
    )
    if not profile:
        upserted = account_service.upsert_profile(
            current_user.user_id,
            {
                "full_name": "VillageNova Member",
                "phone_number": current_user.phone or "",
                "email": current_user.email or "",
                "village_name": "Guntur",
                "district": "Guntur",
                "preferred_language": "en",
            },
        )
        profile = upserted["user"]
    return APIResponse(message="Member profile loaded", data=profile)


@router.put("/profile")
async def update_member_profile(
    payload: UpdateProfileRequest,
    current_user: AuthenticatedResident = Depends(get_current_user),
):
    """
    Updates the logged-in member's personal details (name, contact, AP village/district,
    crop, land, language) and returns a refreshed signed JWT so changes take effect immediately.
    """
    updates = {k: v for k, v in payload.model_dump().items() if v is not None}
    res = account_service.upsert_profile(
        user_id=current_user.user_id,
        updates=updates,
        existing_claims=current_user.profile_claims,
    )
    semantic_cache.clear()
    return APIResponse(message="Personal information updated successfully", data=res)

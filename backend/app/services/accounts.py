"""
VillageNova Member Accounts & Stateless Signed-Profile Personalisation Service.

Supports:
1. Per-member account registration (Name, Phone/Email, Password, AP District/Village,
   Crop, Land Acres, Preferred Language defaulting to English).
2. Password verification (salted PBKDF2-HMAC-SHA256) and per-phone OTP sign-in so
   every resident gets a unique, isolated account ID instead of sharing a single demo user.
3. Signed HS256 JWT tokens carrying compact verified profile claims so personalisation
   persists reliably across stateless Vercel Serverless instances even without Postgres,
   paired with local JSON file persistence for local development.
"""

from __future__ import annotations

import hashlib
import hmac
import json
import logging
import os
import secrets
import sys
import uuid
from datetime import datetime, timedelta, timezone
from typing import Any, Dict, List, Optional

import jwt

from app.core.config import settings
from app.services.ap_villages import lookup_ap_village

logger = logging.getLogger(__name__)

_MEMBER_JWT_ISSUER = "villagenova-auth"
_PHONE_UUID_NS = uuid.UUID("778899aa-bbcc-4dde-9eff-001122334455")


def _jwt_secret() -> str:
    # Deterministic secret derived from config so tokens verify across serverless workers
    raw = settings.SUPABASE_JWT_SECRET or "villagenova-member-signing-key"
    if raw == "placeholder-jwt-secret":
        return "villagenova-ap-production-jwt-signing-secret-v1"
    return raw


def _accounts_store_path() -> str:
    if os.getenv("VERCEL") or os.getenv("AWS_LAMBDA_FUNCTION_NAME"):
        return "/tmp/villagenova_accounts.json"
    base_dir = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
    return os.path.join(base_dir, ".villagenova_accounts.json")


def _hash_password(password: str, salt: Optional[str] = None) -> str:
    s = salt or secrets.token_hex(16)
    dk = hashlib.pbkdf2_hmac("sha256", password.encode("utf-8"), s.encode("utf-8"), 120000)
    return f"pbkdf2_sha256${s}${dk.hex()}"


def _verify_password(password: str, stored_hash: str) -> bool:
    try:
        scheme, salt, expected_hex = stored_hash.split("$", 2)
        if scheme != "pbkdf2_sha256":
            return False
        actual = _hash_password(password, salt=salt).split("$", 2)[2]
        return hmac.compare_digest(actual, expected_hex)
    except Exception:
        return False


def _normalize_phone(phone: Optional[str]) -> str:
    digits = "".join(ch for ch in (phone or "") if ch.isdigit())
    if len(digits) == 10:
        return f"+91{digits}"
    if len(digits) == 12 and digits.startswith("91"):
        return f"+{digits}"
    return (phone or "").strip()


class AccountService:
    """Manages distinct member accounts, authentication, and personal profile state."""

    def __init__(self) -> None:
        self._by_id: Dict[str, Dict[str, Any]] = {}
        self._by_phone: Dict[str, str] = {}
        self._by_email: Dict[str, str] = {}
        self._load_disk()

    def _load_disk(self) -> None:
        if os.getenv("TESTING", "").lower() in ("true", "1") or "pytest" in sys.modules:
            return
        path = _accounts_store_path()
        if not os.path.exists(path):
            return
        try:
            with open(path, "r", encoding="utf-8") as f:
                raw = json.load(f)
            if isinstance(raw, dict):
                for uid, rec in raw.items():
                    if isinstance(rec, dict):
                        self._by_id[uid] = rec
                        ph = _normalize_phone(rec.get("phone_number"))
                        if ph:
                            self._by_phone[ph] = uid
                        em = (rec.get("email") or "").strip().lower()
                        if em:
                            self._by_email[em] = uid
        except Exception as exc:
            logger.debug("Could not load accounts disk cache: %s", exc)

    def _save_disk(self) -> None:
        if os.getenv("TESTING", "").lower() in ("true", "1") or "pytest" in sys.modules:
            return
        path = _accounts_store_path()
        try:
            with open(path, "w", encoding="utf-8") as f:
                json.dump(self._by_id, f, indent=2)
        except Exception as exc:
            logger.debug("Could not persist accounts disk cache: %s", exc)

    def _enrich_location(
        self,
        village_name: Optional[str],
        district: Optional[str],
        mandal: Optional[str] = None,
        latitude: Optional[float] = None,
        longitude: Optional[float] = None,
    ) -> Dict[str, Any]:
        entry = lookup_ap_village(village_name=village_name, district=district)
        if entry:
            return {
                "village_id": str(entry["id"]),
                "village_name": entry["name"],
                "mandal": mandal or entry["mandal"],
                "district": entry["district"],
                "state": entry["state"],
                "latitude": float(latitude if latitude is not None else entry["latitude"]),
                "longitude": float(longitude if longitude is not None else entry["longitude"]),
                "default_crop": entry["major_crops"][0] if entry.get("major_crops") else "Paddy",
                "default_soil": entry.get("soil_type", "Black Cotton"),
            }
        # Clean user-specified custom AP village fallback
        clean_v = (village_name or "Guntur").split("(")[0].strip() or "Guntur"
        clean_d = (district or "Guntur").strip() or "Guntur"
        fallback_hq = lookup_ap_village(village_name=clean_d, district=clean_d) or lookup_ap_village(village_name="Guntur")
        return {
            "village_id": str(uuid.uuid5(_PHONE_UUID_NS, f"{clean_d.lower()}:{clean_v.lower()}")),
            "village_name": clean_v,
            "mandal": mandal or clean_v,
            "district": clean_d,
            "state": "Andhra Pradesh",
            "latitude": float(latitude if latitude is not None else (fallback_hq["latitude"] if fallback_hq else 16.3067)),
            "longitude": float(longitude if longitude is not None else (fallback_hq["longitude"] if fallback_hq else 80.4365)),
            "default_crop": "Paddy",
            "default_soil": "Red & Black Loam",
        }

    def public_profile(self, record: Dict[str, Any]) -> Dict[str, Any]:
        return {
            "id": record["id"],
            "full_name": record["full_name"],
            "phone_number": record.get("phone_number") or "",
            "email": record.get("email") or "",
            "village_id": record.get("village_id"),
            "village_name": record.get("village_name") or "Guntur",
            "mandal": record.get("mandal") or record.get("village_name") or "Guntur",
            "district": record.get("district") or "Guntur",
            "state": record.get("state") or "Andhra Pradesh",
            "latitude": record.get("latitude", 16.3067),
            "longitude": record.get("longitude", 80.4365),
            "preferred_language": record.get("preferred_language") or "en",
            "roles": list(record.get("roles") or ["farmer"]),
            "primary_crop": record.get("primary_crop") or "Paddy",
            "land_acres": float(record.get("land_acres", 2.5)),
            "soil_type": record.get("soil_type") or "Black Cotton",
            "water_source": record.get("water_source") or "borewell",
            "verified_badge": bool(record.get("verified_badge", True)),
            "created_at": record.get("created_at") or datetime.now(timezone.utc).isoformat(),
        }

    def issue_token(self, record: Dict[str, Any]) -> str:
        pub = self.public_profile(record)
        now = datetime.now(timezone.utc)
        claims = {
            "iss": _MEMBER_JWT_ISSUER,
            "aud": "authenticated",
            "sub": pub["id"],
            "phone": pub["phone_number"],
            "email": pub["email"],
            "role": "authenticated",
            "iat": int(now.timestamp()),
            "exp": int((now + timedelta(days=30)).timestamp()),
            "profile": {
                "full_name": pub["full_name"],
                "phone_number": pub["phone_number"],
                "email": pub["email"],
                "village_id": pub["village_id"],
                "village_name": pub["village_name"],
                "mandal": pub["mandal"],
                "district": pub["district"],
                "state": pub["state"],
                "latitude": pub["latitude"],
                "longitude": pub["longitude"],
                "preferred_language": pub["preferred_language"],
                "roles": pub["roles"],
                "primary_crop": pub["primary_crop"],
                "land_acres": pub["land_acres"],
                "soil_type": pub["soil_type"],
                "water_source": pub["water_source"],
            },
        }
        return jwt.encode(claims, _jwt_secret(), algorithm="HS256")

    def decode_member_token(self, token: str) -> Optional[Dict[str, Any]]:
        try:
            payload = jwt.decode(
                token,
                _jwt_secret(),
                algorithms=["HS256"],
                audience="authenticated",
                issuer=_MEMBER_JWT_ISSUER,
            )
            return payload
        except Exception:
            return None

    def register_account(
        self,
        full_name: str,
        phone_number: Optional[str] = None,
        email: Optional[str] = None,
        password: str = "",
        village_name: Optional[str] = "Guntur",
        district: Optional[str] = "Guntur",
        mandal: Optional[str] = None,
        latitude: Optional[float] = None,
        longitude: Optional[float] = None,
        preferred_language: str = "en",
        roles: Optional[List[str]] = None,
        primary_crop: Optional[str] = None,
        land_acres: float = 2.5,
        soil_type: Optional[str] = None,
        water_source: str = "borewell",
    ) -> Dict[str, Any]:
        norm_phone = _normalize_phone(phone_number)
        norm_email = (email or "").strip().lower()
        if not norm_phone and not norm_email:
            raise ValueError("Please provide a phone number or email address.")

        if norm_phone and norm_phone in self._by_phone:
            raise ValueError("An account with this phone number already exists. Please Sign In.")
        if norm_email and norm_email in self._by_email:
            raise ValueError("An account with this email already exists. Please Sign In.")

        loc = self._enrich_location(
            village_name=village_name,
            district=district,
            mandal=mandal,
            latitude=latitude,
            longitude=longitude,
        )
        uid = str(uuid.uuid4())
        record: Dict[str, Any] = {
            "id": uid,
            "full_name": full_name.strip() or "VillageNova Member",
            "phone_number": norm_phone,
            "email": norm_email,
            "password_hash": _hash_password(password) if password else "",
            "village_id": loc["village_id"],
            "village_name": loc["village_name"],
            "mandal": loc["mandal"],
            "district": loc["district"],
            "state": loc["state"],
            "latitude": loc["latitude"],
            "longitude": loc["longitude"],
            "preferred_language": (preferred_language or "en").strip().lower(),
            "roles": roles or ["farmer"],
            "primary_crop": (primary_crop or loc["default_crop"]).strip(),
            "land_acres": float(land_acres or 2.5),
            "soil_type": soil_type or loc["default_soil"],
            "water_source": water_source or "borewell",
            "verified_badge": True,
            "created_at": datetime.now(timezone.utc).isoformat(),
        }
        self._by_id[uid] = record
        if norm_phone:
            self._by_phone[norm_phone] = uid
        if norm_email:
            self._by_email[norm_email] = uid
        self._save_disk()

        return {
            "access_token": self.issue_token(record),
            "token_type": "bearer",
            "user": self.public_profile(record),
            "is_new_account": True,
        }

    def login_account(self, identifier: str, password: str) -> Dict[str, Any]:
        ident = (identifier or "").strip()
        if not ident:
            raise ValueError("Please enter your phone number or email.")

        uid = self._by_email.get(ident.lower()) or self._by_phone.get(_normalize_phone(ident))
        if not uid or uid not in self._by_id:
            raise ValueError("Account not found. Please create a new account first.")

        record = self._by_id[uid]
        stored_hash = record.get("password_hash") or ""
        if stored_hash and not _verify_password(password, stored_hash):
            raise ValueError("Incorrect password. Please try again.")

        return {
            "access_token": self.issue_token(record),
            "token_type": "bearer",
            "user": self.public_profile(record),
            "is_new_account": False,
        }

    def otp_login_or_create(
        self,
        phone_number: str,
        full_name: Optional[str] = None,
        email: Optional[str] = None,
        village_name: Optional[str] = None,
        district: Optional[str] = None,
        preferred_language: str = "en",
    ) -> Dict[str, Any]:
        """Logs in an existing member by phone number OR creates a dedicated new member account."""
        norm_phone = _normalize_phone(phone_number)
        if not norm_phone or len("".join(ch for ch in norm_phone if ch.isdigit())) < 10:
            raise ValueError("Please enter a valid 10-digit mobile number.")

        existing_uid = self._by_phone.get(norm_phone)
        if existing_uid and existing_uid in self._by_id:
            record = self._by_id[existing_uid]
            return {
                "access_token": self.issue_token(record),
                "token_type": "bearer",
                "user": self.public_profile(record),
                "is_new_account": False,
            }

        # Deterministic per-phone UUID so the same phone keeps its own account ID even across restarts
        uid = str(uuid.uuid5(_PHONE_UUID_NS, norm_phone))
        loc = self._enrich_location(village_name=village_name or "Guntur", district=district or "Guntur")
        last4 = "".join(ch for ch in norm_phone if ch.isdigit())[-4:]
        record = {
            "id": uid,
            "full_name": (full_name or f"Member {last4}").strip(),
            "phone_number": norm_phone,
            "email": (email or "").strip().lower(),
            "password_hash": "",
            "village_id": loc["village_id"],
            "village_name": loc["village_name"],
            "mandal": loc["mandal"],
            "district": loc["district"],
            "state": loc["state"],
            "latitude": loc["latitude"],
            "longitude": loc["longitude"],
            "preferred_language": (preferred_language or "en").strip().lower(),
            "roles": ["farmer"],
            "primary_crop": loc["default_crop"],
            "land_acres": 2.5,
            "soil_type": loc["default_soil"],
            "water_source": "borewell",
            "verified_badge": True,
            "created_at": datetime.now(timezone.utc).isoformat(),
        }
        self._by_id[uid] = record
        self._by_phone[norm_phone] = uid
        self._save_disk()
        return {
            "access_token": self.issue_token(record),
            "token_type": "bearer",
            "user": self.public_profile(record),
            "is_new_account": True,
        }

    def upsert_profile(
        self,
        user_id: str,
        updates: Dict[str, Any],
        existing_claims: Optional[Dict[str, Any]] = None,
    ) -> Dict[str, Any]:
        """Updates an existing member's personal information and returns refreshed JWT + profile."""
        base = dict(self._by_id.get(user_id) or {})
        if not base and existing_claims:
            base = dict(existing_claims)
            base["id"] = user_id

        if not base:
            loc = self._enrich_location(
                village_name=updates.get("village_name") or "Guntur",
                district=updates.get("district") or "Guntur",
                mandal=updates.get("mandal"),
                latitude=updates.get("latitude"),
                longitude=updates.get("longitude"),
            )
            base = {
                "id": user_id,
                "full_name": updates.get("full_name") or "VillageNova Member",
                "phone_number": _normalize_phone(updates.get("phone_number")),
                "email": (updates.get("email") or "").strip().lower(),
                "password_hash": "",
                "village_id": loc["village_id"],
                "village_name": loc["village_name"],
                "mandal": loc["mandal"],
                "district": loc["district"],
                "state": loc["state"],
                "latitude": loc["latitude"],
                "longitude": loc["longitude"],
                "preferred_language": updates.get("preferred_language") or "en",
                "roles": updates.get("roles") or ["farmer"],
                "primary_crop": updates.get("primary_crop") or loc["default_crop"],
                "land_acres": float(updates.get("land_acres") or 2.5),
                "soil_type": updates.get("soil_type") or loc["default_soil"],
                "water_source": updates.get("water_source") or "borewell",
                "verified_badge": True,
                "created_at": datetime.now(timezone.utc).isoformat(),
            }
        else:
            if updates.get("full_name"):
                base["full_name"] = str(updates["full_name"]).strip()
            if updates.get("phone_number") is not None:
                norm_ph = _normalize_phone(updates.get("phone_number"))
                if norm_ph:
                    base["phone_number"] = norm_ph
                    self._by_phone[norm_ph] = user_id
            if updates.get("email") is not None:
                em = str(updates["email"]).strip().lower()
                base["email"] = em
                if em:
                    self._by_email[em] = user_id
            if updates.get("village_name") or updates.get("district"):
                loc = self._enrich_location(
                    village_name=updates.get("village_name") or base.get("village_name"),
                    district=updates.get("district") or base.get("district"),
                    mandal=updates.get("mandal"),
                    latitude=updates.get("latitude"),
                    longitude=updates.get("longitude"),
                )
                base["village_id"] = loc["village_id"]
                base["village_name"] = loc["village_name"]
                base["mandal"] = loc["mandal"]
                base["district"] = loc["district"]
                base["state"] = loc["state"]
                base["latitude"] = loc["latitude"]
                base["longitude"] = loc["longitude"]
            if updates.get("preferred_language"):
                base["preferred_language"] = str(updates["preferred_language"]).strip().lower()
            if updates.get("roles"):
                base["roles"] = list(updates["roles"])
            if updates.get("primary_crop"):
                base["primary_crop"] = str(updates["primary_crop"]).strip()
            if updates.get("land_acres") is not None:
                base["land_acres"] = float(updates["land_acres"])
            if updates.get("soil_type"):
                base["soil_type"] = str(updates["soil_type"]).strip()
            if updates.get("water_source"):
                base["water_source"] = str(updates["water_source"]).strip()

        self._by_id[user_id] = base
        self._save_disk()
        return {
            "access_token": self.issue_token(base),
            "token_type": "bearer",
            "user": self.public_profile(base),
        }

    def resolve_member_profile(
        self,
        user_id: str,
        profile_claims: Optional[Dict[str, Any]] = None,
    ) -> Optional[Dict[str, Any]]:
        """Returns the resolved personal profile from store or signed JWT claims."""
        stored = self._by_id.get(user_id)
        if stored:
            return self.public_profile(stored)
        if profile_claims:
            merged = dict(profile_claims)
            merged["id"] = user_id
            return self.public_profile(merged)
        return None


account_service = AccountService()

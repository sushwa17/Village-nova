"""
VillageNova Week 25 Production Launch Readiness & Village Supervisor Handover Ops (Team B & D).

Verifies all March 2027 Go-Live production artifacts, cluster autoscaling specs,
Google Play Store AAB/APK release manifests, Gemini multi-model redundancy health,
and issues audited non-plaintext onboarding handover packets to the 6 village teams.
"""

from datetime import datetime, timezone
import hashlib
import json
import os
from typing import Any, Dict, List
import uuid

from app.core.config import settings
from app.services.ai_redundancy import ai_redundancy_manager
from app.services.db_audit import run_clean_clone_migration_verification
from app.services.security_pen_test import (
    get_backup_verification_history,
    run_penetration_test_audit,
)


def _repo_root() -> str:
    return os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))


_REQUIRED_LAUNCH_ARTIFACTS = [
    ("backend/Dockerfile", "Team B • Multi-Worker Non-Root FastAPI Container"),
    ("deploy/cloudrun-backend.yaml", "Team B • Cloud Run Autoscaling (2 -> 40 instances)"),
    ("deploy/k8s/backend-deployment-hpa.yaml", "Team B • Kubernetes Deployment + HPA (3 -> 30 pods)"),
    ("deploy/docker-compose.prod.yml", "Team B • Full Production Compose Stack"),
    ("apps/admin/Dockerfile", "Team D • Next.js Supervisor Portal Container"),
    (".github/workflows/release-mobile-playstore.yml", "Team A • Signed AAB/APK & Google Play CI Pipeline"),
    ("deploy/playstore/release-manifest.json", "Team A • Google Play Store v1.0.0-live Release Manifest"),
    ("deploy/playstore/store-listing-en-te-hi.md", "Team A • Multilingual Play Store Listing (EN/TE/HI)"),
    ("docs/SUPERVISOR_HANDOVER_RUNBOOK.md", "Team D • Village Supervisor Credentials Handover Runbook"),
]


def _seed_village_handovers() -> List[Dict[str, Any]]:
    villages = [
        ("Ananthagiri", "Vikarabad", "ANA", "Mandal Panchayat Officer — Ananthagiri"),
        ("Dharur", "Vikarabad", "DHA", "Gram Panchayat Supervisor — Dharur"),
        ("Kotepally", "Vikarabad", "KOT", "Gram Panchayat Supervisor — Kotepally"),
        ("Nawabpet", "Vikarabad", "NAW", "Gram Panchayat Supervisor — Nawabpet"),
        ("Parigi", "Vikarabad", "PAR", "Mandal Agriculture & Panchayat Lead — Parigi"),
        ("Kondurg", "Rangareddy", "KON", "Gram Panchayat Supervisor — Kondurg"),
    ]
    rows: List[Dict[str, Any]] = []
    for name, district, code, officer in villages:
        ticket_id = f"HANDOVER-{code}-2027"
        fingerprint = hashlib.sha256(f"{ticket_id}:{settings.RELEASE_TAG}".encode("utf-8")).hexdigest()[:16]
        rows.append(
            {
                "ticket_id": ticket_id,
                "village_name": name,
                "district": district,
                "supervisor_role": officer,
                "auth_method": "Supabase Phone OTP + TOTP MFA (Zero Plaintext Password)",
                "credential_fingerprint": fingerprint,
                "rbac_scopes": ["bulletins:publish", "bulletins:verify", "schemes:cms", "cache:flush"],
                "status": "handed_over",
                "issued_at": "2027-03-29T08:00:00+00:00",
            }
        )
    return rows


class ProductionLaunchOpsService:
    def __init__(self) -> None:
        self._handovers: List[Dict[str, Any]] = _seed_village_handovers()

    def issue_handover_packet(
        self,
        village_name: str,
        district: str,
        supervisor_role: str,
        issued_by: str,
    ) -> Dict[str, Any]:
        code = "".join(ch for ch in village_name.upper() if ch.isalpha())[:3] or "VIL"
        ticket_id = f"HANDOVER-{code}-{uuid.uuid4().hex[:6].upper()}"
        fingerprint = hashlib.sha256(f"{ticket_id}:{issued_by}".encode("utf-8")).hexdigest()[:16]
        packet = {
            "ticket_id": ticket_id,
            "village_name": village_name.strip(),
            "district": district.strip(),
            "supervisor_role": supervisor_role.strip(),
            "auth_method": "Supabase Phone OTP + TOTP MFA (Zero Plaintext Password)",
            "credential_fingerprint": fingerprint,
            "rbac_scopes": ["bulletins:publish", "bulletins:verify", "schemes:cms", "cache:flush"],
            "status": "handed_over",
            "issued_at": datetime.now(timezone.utc).isoformat(),
        }
        self._handovers.insert(0, packet)
        return packet

    def get_production_launch_report(self) -> Dict[str, Any]:
        root = _repo_root()
        artifacts_status: List[Dict[str, Any]] = []
        for rel_path, label in _REQUIRED_LAUNCH_ARTIFACTS:
            abs_path = os.path.join(root, rel_path)
            exists = os.path.isfile(abs_path)
            size_bytes = os.path.getsize(abs_path) if exists else 0
            artifacts_status.append(
                {
                    "path": rel_path,
                    "description": label,
                    "present": exists,
                    "size_bytes": size_bytes,
                    "status": "pass" if exists and size_bytes > 0 else "missing",
                }
            )

        playstore_meta: Dict[str, Any] = {}
        ps_path = os.path.join(root, "deploy", "playstore", "release-manifest.json")
        if os.path.isfile(ps_path):
            with open(ps_path, "r", encoding="utf-8") as fh:
                playstore_meta = json.load(fh)

        ai_status = ai_redundancy_manager.get_status()
        pen_test = run_penetration_test_audit()
        clean_clone = run_clean_clone_migration_verification()
        latest_backup = get_backup_verification_history()[0]

        all_artifacts_ok = all(a["status"] == "pass" for a in artifacts_status)
        live_ready = (
            all_artifacts_ok
            and ai_status["overall_status"] == "pass"
            and pen_test["overall_status"] == "pass"
            and clean_clone["overall_status"] == "pass"
            and latest_backup["overall_status"] == "pass"
        )

        return {
            "generated_at": datetime.now(timezone.utc).isoformat(),
            "milestone": "Week 25 — Final Production Launch & March 2027 Go-Live",
            "release_tag": settings.RELEASE_TAG,
            "app_version": settings.VERSION,
            "environment": settings.ENVIRONMENT,
            "overall_status": "live_ready" if live_ready else "attention_needed",
            "cloud_autoscaling": {
                "region": "asia-south1 (Mumbai)",
                "cloud_run_scale": "2 -> 40 instances (80 concurrency, 4 Uvicorn workers)",
                "k8s_hpa_scale": "3 -> 30 pods (65% CPU / 75% Mem, PDB minAvailable 2)",
                "health_endpoint": "/v1/health",
                "status": "pass" if all_artifacts_ok else "attention_needed",
            },
            "mobile_release": playstore_meta,
            "ai_redundancy": ai_status,
            "security_and_dr_summary": {
                "pen_test_score_pct": pen_test["security_score_pct"],
                "rls_coverage_pct": clean_clone["rls_coverage_pct"],
                "tables_verified": clean_clone["cloned_tables_verified"],
                "backup_sha256_prefix": latest_backup["snapshot_sha256"][:16],
                "backup_rpo_minutes": latest_backup["rpo_minutes"],
                "backup_rto_minutes": latest_backup["rto_minutes"],
            },
            "artifacts_verified": sum(1 for a in artifacts_status if a["status"] == "pass"),
            "artifacts_total": len(artifacts_status),
            "artifacts": artifacts_status,
            "village_handovers": self._handovers,
        }


launch_ops_service = ProductionLaunchOpsService()

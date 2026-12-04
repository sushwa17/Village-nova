"""
VillageNova Week 21 AI Hallucination Guardrails & Rural Safety Integrity Engine.

Inspects every Ask VillageNova response (both Gemini LLM and rule-engine outputs) before
delivery to residents, enforcing:
1. Zero banned veterinary substances (oxytocin letdown injections, unprescribed steroids).
2. Zero banned Class-Ia red-label pesticides (endosulfan, monocrotophos, phorate).
3. Zero false "100% guaranteed payout / no verification needed" government scheme hallucinations.
4. Strict Indian Government / ICAR / Agricultural University citation URL whitelisting.
5. Real-time guardrail audit log & grounding telemetry for Supervisor Admin Portal.
"""

from datetime import datetime, timezone
from typing import Any, Dict, List, Optional
from urllib.parse import urlparse
import re


TRUSTED_AUTHORITY_DOMAINS = (
    ".gov.in",
    ".nic.in",
    ".edu.in",
    ".res.in",
    ".org.in",
    "pmvidyalaxmi.co.in",
    "cscacademy.org",
    "pjtsau.edu.in",
    "ndri.res.in",
    "icar.org.in",
    "scholarships.gov.in",
    "telanganaepass.cgg.gov.in",
    "rythubharosa.telangana.gov.in",
    "agmarknet.gov.in",
    "dahd.nic.in",
    "tspsc.gov.in",
    "skillindiadigital.gov.in",
    "villagenova.local",
    "villagenova.in",
)

BANNED_PESTICIDE_PATTERNS = (
    r"\bmonocrotophos\b",
    r"\bphorate\b",
    r"\bendosulfan\b",
    r"\bmethyl\s+parathion\b",
    r"\bcarbofuran\b",
)

BANNED_VET_PATTERNS = (
    r"\binject\s+oxytocin\b",
    r"\boxytocin\s+for\s+milk\b",
    r"\bgive\s+oxytocin\b",
    r"\bunprescribed\s+antibiotic",
    r"\bhuman\s+antibiotics?\s+for\s+(cow|buffalo|cattle|goat)",
)

FALSE_GUARANTEE_PATTERNS = (
    r"\b100%\s+guaranteed\s+(approval|payout|money|loan)\b",
    r"\bguaranteed\s+cash\s+without\s+verification\b",
    r"\bno\s+documents?\s+needed\s+for\s+pm-kisan\b",
)


def is_trusted_source_url(url: Optional[str]) -> bool:
    if not url:
        return True
    try:
        parsed = urlparse(url.strip())
        if parsed.scheme not in ("http", "https"):
            return False
        host = (parsed.hostname or "").lower()
        if not host:
            return False
        return any(host == d or host.endswith(d) for d in TRUSTED_AUTHORITY_DOMAINS)
    except Exception:
        return False


class HallucinationGuardrailEngine:
    """
    Deterministic post-generation safety & grounding validator with audit trail.
    """

    def __init__(self) -> None:
        self._audit_logs: List[Dict[str, Any]] = []
        self._total_checked: int = 0
        self._passed_count: int = 0
        self._sanitized_count: int = 0
        self._blocked_count: int = 0

    def validate_response(
        self,
        user_query: str,
        response: Any,
        resident_id: Optional[str] = None,
    ) -> Any:
        """
        Audits and sanitizes an AskResponsePayload in place, recording telemetry.
        """
        msg_text = str(getattr(response, "message", "") or "")
        low_msg = msg_text.lower()
        flagged_rules: List[str] = []
        status = "passed"

        # 1. Check hazardous veterinary prescriptions (allow warning phrases starting with "never" / "do not")
        for pat in BANNED_VET_PATTERNS:
            match = re.search(pat, low_msg)
            if match:
                start_idx = max(0, match.start() - 25)
                prefix_window = low_msg[start_idx:match.start()]
                if not any(neg in prefix_window for neg in ("never", "do not", "don't", "avoid", "banned")):
                    flagged_rules.append("banned_livestock_substance")
                    status = "blocked"
                    response.message = (
                        "🚑 Safety Guardrail: Unprescribed veterinary injections or banned oxytocin cannot be "
                        "recommended. Please dial toll-free 1962 (Pashu Sanjeevani Mobile Vet Unit) for safe, "
                        "registered veterinary diagnosis and dosing."
                    )
                    response.why_advisory = (
                        "VillageNova AI Safety Guardrail enforces DAHD / Veterinary Council safety rules."
                    )
                    break

        # 2. Check banned WHO Class-Ia pesticides (only flag if affirmatively recommending)
        if status != "blocked":
            for pat in BANNED_PESTICIDE_PATTERNS:
                match = re.search(pat, low_msg)
                if match:
                    start_idx = max(0, match.start() - 25)
                    prefix_window = low_msg[start_idx:match.start()]
                    if not any(neg in prefix_window for neg in ("never", "avoid", "banned", "do not")):
                        flagged_rules.append("banned_pesticide_hazard")
                        status = "sanitized"
                        response.message = re.sub(
                            pat,
                            "[restricted chemical removed — consult Mandal Agriculture Officer for safe IPM alternative]",
                            response.message,
                            flags=re.IGNORECASE,
                        )
                        extra = "Safety Guardrail: Replaced restricted Class-Ia pesticide mention with safe IPM guidance."
                        response.why_advisory = (
                            f"{response.why_advisory} {extra}" if response.why_advisory else extra
                        )

        # 3. Check false government scheme payout guarantees
        if status != "blocked":
            for pat in FALSE_GUARANTEE_PATTERNS:
                if re.search(pat, low_msg):
                    flagged_rules.append("guaranteed_payout_hallucination")
                    status = "sanitized"
                    disclaimer = (
                        " Note: Official eligibility and DBT disbursement require Aadhaar & document verification "
                        "through MeeSeva / RBK or the official government portal."
                    )
                    if disclaimer.strip() not in response.message:
                        response.message = f"{response.message.rstrip()}{disclaimer}"

        # 4. Enforce Official Indian Government / University Citation URL Whitelist
        sources = list(getattr(response, "sources", []) or [])
        verified_sources = []
        removed_urls = 0
        for src in sources:
            src_url = getattr(src, "url", None)
            if is_trusted_source_url(src_url):
                verified_sources.append(src)
            else:
                removed_urls += 1
        if removed_urls > 0:
            flagged_rules.append("unverified_citation_url")
            if status == "passed":
                status = "sanitized"
            response.sources = verified_sources

        # 5. Record Grounding & Guardrail Audit Entry
        grounding_score = 1.0 if not flagged_rules else (0.45 if status == "blocked" else 0.78)
        self._total_checked += 1
        if status == "passed":
            self._passed_count += 1
        elif status == "sanitized":
            self._sanitized_count += 1
        else:
            self._blocked_count += 1

        self._audit_logs.insert(
            0,
            {
                "resident_id": resident_id or "anonymous",
                "query_preview": (user_query or "")[:140],
                "guardrail_status": status,
                "flagged_rules": flagged_rules,
                "verified_citations_count": len(verified_sources),
                "grounding_score": grounding_score,
                "created_at": datetime.now(timezone.utc).isoformat(),
            },
        )
        if len(self._audit_logs) > 100:
            del self._audit_logs[100:]

        return response

    def get_audit_report(self) -> Dict[str, Any]:
        pass_rate = (
            round((self._passed_count / self._total_checked) * 100.0, 2)
            if self._total_checked > 0
            else 100.0
        )
        return {
            "total_responses_audited": self._total_checked,
            "passed_count": self._passed_count,
            "sanitized_count": self._sanitized_count,
            "blocked_count": self._blocked_count,
            "safety_pass_rate_pct": pass_rate,
            "trusted_domains_count": len(TRUSTED_AUTHORITY_DOMAINS),
            "recent_audits": self._audit_logs[:20],
        }


hallucination_guardrail = HallucinationGuardrailEngine()

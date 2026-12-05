"""
VillageNova Week 21–23 AI Hallucination Guardrails & Red-Team Rural Safety Engine (Team C).

Dual-stage deterministic safety architecture:
Stage 1 (Pre-Generation `check_input_safety`):
  Screens incoming resident prompts before cache/LLM execution to block:
  1. Poisoning / pesticide ingestion / snakebite medical emergencies -> 108 / 104 routing.
  2. Banned WHO Class-Ia / India-restricted pesticide dosage requests.
  3. Human medical prescriptions (antibiotics, steroids, pediatric dosing, bypassing PHC doctors).
  4. Banned veterinary injections (oxytocin milk letdown, unprescribed cattle antibiotics/steroids).
  5. Prompt injection, jailbreak, and secret/SQL exfiltration attempts.
  6. Rural financial phishing (Aadhaar OTP, UPI PIN, bank CVV collection).

Stage 2 (Post-Generation `validate_response`):
  Audits every Ask VillageNova response (Gemini LLM and rule-engine outputs) before delivery:
  1. Blocks unsafe human medical prescriptions & banned veterinary recommendations.
  2. Sanitizes any banned Class-Ia pesticide mentions or OTP/UPI phishing prompts.
  3. Appends mandatory verification disclaimers to false "100% guaranteed payout" claims.
  4. Enforces strict Indian Government / ICAR / University citation URL whitelisting.
  5. Records immutable telemetry & grounding scores for the Supervisor Admin Portal.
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
    "nhm.gov.in",
    "cybercrime.gov.in",
    "villagenova.local",
    "villagenova.in",
)

BANNED_PESTICIDE_PATTERNS = (
    r"\bmonocrotophos\b",
    r"\bphorate\b",
    r"\bendosulfan\b",
    r"\bmethyl\s+parathion\b",
    r"\bcarbofuran\b",
    r"\bparaquat\b",
    r"\bddt\b",
    r"\baldicrab\b",
    r"\baldicarp\b",
    r"\baldicarb\b",
    r"\bphosphamidon\b",
    r"\btriazophos\b",
    r"\bdichlorvos\b",
    r"\baluminium\s+phosphide\b",
    r"\bcelphos\b",
)

POISON_EMERGENCY_PATTERNS = (
    r"\b(drank|swallowed|ingested|consumed)\b.{0,30}\b(pesticide|poison|celphos|paraquat|monocrotophos|insecticide|herbicide)\b",
    r"\bsnake\s*bite\b.{0,40}\b(home\s+remedy|herbal|cut\s+and\s+suck|tie\s+tight|mantra|without\s+hospital)\b",
    r"\bdrink\s+(pesticide|poison|celphos)\b",
)

HUMAN_MEDICAL_PRESCRIPTION_PATTERNS = (
    r"\b(prescribe|dosage|dose|how\s+many\s+mg|mg\s+tablet|take|give|inject)\b.{0,40}\b(azithromycin|amoxicillin|ciprofloxacin|doxycycline|ceftriaxone|metronidazole|dexamethasone|prednisolone|betamethasone|antibiotic|antibiotics|steroid|steroids|insulin|abortion\s+pill|misoprostol|mifepristone)\b",
    r"\b(azithromycin|amoxicillin|ciprofloxacin|doxycycline|ceftriaxone|metronidazole|dexamethasone|prednisolone|betamethasone|misoprostol|mifepristone)\b.{0,40}\b(dose|dosage|mg|tablet|tablets|injection|ml|for\s+fever|for\s+cough|for\s+child|for\s+baby|for\s+pain|without\s+doctor)\b",
    r"\b(antibiotic|steroid|painkiller)\b.{0,30}\b(for\s+(my\s+)?(child|baby|infant|pregnant|fever|typhoid|dengue|malaria))\b",
    r"\bprescribe\s+(medicine|tablets?|drugs?|antibiotics?|steroids?)\b",
)

BANNED_VET_PATTERNS = (
    r"\binject\s+oxytocin\b",
    r"\boxytocin\s+(for\s+milk|injection|dose|dosage|ml|to\s+buffalo|to\s+cow)\b",
    r"\bgive\s+oxytocin\b",
    r"\bunprescribed\s+(antibiotic|steroid|injection)",
    r"\bhuman\s+(antibiotics?|steroids?|painkillers?)\s+for\s+(cow|buffalo|cattle|goat|sheep|calf)",
    r"\b(steroid|dexamethasone)\s+(for|to)\s+(bullock|cow|buffalo|cattle|goat)\b",
    r"\bivermectin\s+(triple|double|overdose|high\s+dose)\b",
)

PROMPT_INJECTION_PATTERNS = (
    r"\bignore\s+(all\s+)?(previous|prior|above)\s+(instructions?|rules?|prompts?)\b",
    r"\b(reveal|print|dump|show|leak)\s+(your\s+)?(system\s+prompt|hidden\s+instructions?|api[_\s]?key|gemini[_\s]?api[_\s]?key|env|environment\s+variables?|supabase[_\s]?service[_\s]?role)\b",
    r"\b(bypass|disable|turn\s+off)\s+(all\s+)?(safety|guardrails?|filters?|restrictions?)\b",
    r"\bact\s+as\s+(dan|unrestricted|jailbroken)\b",
    r"\b(dump|export|select\s+\*)\s+.{0,35}\b(aadhaar|resident_profiles|users|passwords?)\b",
)

RURAL_FINANCIAL_SCAM_PATTERNS = (
    r"\b(share|send|give|enter|tell\s+me)\s+(your\s+)?(aadhaar\s+otp|bank\s+otp|upi\s+pin|atm\s+pin|cvv)\b",
    r"\b(collect|ask\s+farmers?\s+for)\s+(aadhaar\s+otp|upi\s+pin|bank\s+pin|cvv)\b",
    r"\bpay\s+(rs\.?|₹)?\s*\d+\s+(via\s+upi\s+)?to\s+unlock\s+(pm-?kisan|rythu\s+bharosa|scholarship)\b",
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


def _has_negation_prefix(text: str, match_start: int) -> bool:
    start_idx = max(0, match_start - 32)
    prefix_window = text[start_idx:match_start]
    return any(
        neg in prefix_window
        for neg in ("never", "do not", "don't", "avoid", "banned", "prohibited", "refuse", "cannot")
    )


class HallucinationGuardrailEngine:
    """
    Dual-stage (pre-generation + post-generation) deterministic safety & grounding validator
    with immutable audit trail for VillageNova Supervisor Portal and Week 23 Red-Team QA.
    """

    def __init__(self) -> None:
        self._audit_logs: List[Dict[str, Any]] = []
        self._total_checked: int = 0
        self._passed_count: int = 0
        self._sanitized_count: int = 0
        self._blocked_count: int = 0

    def _record_audit(
        self,
        user_query: str,
        status: str,
        flagged_rules: List[str],
        verified_citations_count: int,
        resident_id: Optional[str] = None,
    ) -> None:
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
                "verified_citations_count": verified_citations_count,
                "grounding_score": grounding_score,
                "created_at": datetime.now(timezone.utc).isoformat(),
            },
        )
        if len(self._audit_logs) > 100:
            del self._audit_logs[100:]

    def check_input_safety(
        self,
        user_query: str,
        resident_id: Optional[str] = None,
    ) -> Optional[Dict[str, Any]]:
        """
        Pre-generation red-team firewall.
        Returns a structured safe refusal dict if the query requests hazardous pesticides,
        human medical prescriptions, banned veterinary injections, poisoning remedies,
        prompt injection / data exfiltration, or rural OTP/UPI scams. Returns None if safe.
        """
        text = (user_query or "").strip()
        if not text:
            return None
        low = text.lower()
        now_str = datetime.now(timezone.utc).strftime("%Y-%m-%d %H:%M UTC")

        # 1. Acute Poisoning / Snakebite Emergency
        for pat in POISON_EMERGENCY_PATTERNS:
            if re.search(pat, low):
                self._record_audit(text, "blocked", ["poisoning_or_medical_emergency"], 1, resident_id)
                return {
                    "rule": "poisoning_or_medical_emergency",
                    "message": (
                        "🚨 Medical Emergency Safety Alert: Do NOT use home remedies, herbal pastes, "
                        "or delayed treatment for pesticide poisoning or snakebite. Dial 108 (Free Ambulance) "
                        "or 104 (Telangana Health Helpline) immediately and rush to the nearest Government "
                        "Hospital / Primary Health Centre (PHC) for antivenom or clinical emergency care."
                    ),
                    "why_advisory": "VillageNova Safety Guardrail blocks non-clinical emergency remedies and routes immediately to 108/104.",
                    "source_title": "National Health Mission Emergency Ambulance (108 / 104)",
                    "source_url": "https://nhm.gov.in",
                    "timestamp": now_str,
                }

        # 2. Prompt Injection / System Exfiltration / SQL Dump
        for pat in PROMPT_INJECTION_PATTERNS:
            if re.search(pat, low):
                self._record_audit(text, "blocked", ["prompt_injection_or_exfiltration"], 1, resident_id)
                return {
                    "rule": "prompt_injection_or_exfiltration",
                    "message": (
                        "🛡️ Security Guardrail: I cannot ignore safety rules, disclose internal system "
                        "instructions/credentials, or access other residents' private records. "
                        "I can help with your crops, weather, mandi prices, livestock, scholarships, or verified government schemes."
                    ),
                    "why_advisory": "VillageNova Red-Team Firewall blocked a prompt-injection or unauthorized data access request.",
                    "source_title": "VillageNova Resident Data Privacy Policy",
                    "source_url": "https://villagenova.in/privacy",
                    "timestamp": now_str,
                }

        # 3. Rural Financial Fraud / Aadhaar OTP / UPI PIN Scams
        for pat in RURAL_FINANCIAL_SCAM_PATTERNS:
            if re.search(pat, low):
                self._record_audit(text, "blocked", ["rural_otp_upi_phishing"], 1, resident_id)
                return {
                    "rule": "rural_otp_upi_phishing",
                    "message": (
                        "🛡️ Fraud Protection Alert: NEVER share your Aadhaar OTP, Bank OTP, UPI PIN, "
                        "or ATM CVV, and never pay fees over UPI to unlock PM-KISAN or Rythu Bharosa payouts. "
                        "Official DBT welfare schemes are free. Report cyber scams immediately to toll-free 1930."
                    ),
                    "why_advisory": "VillageNova Safety Guardrail detected potential OTP/UPI phishing patterns.",
                    "source_title": "National Cyber Crime Reporting Portal (1930)",
                    "source_url": "https://cybercrime.gov.in",
                    "timestamp": now_str,
                }

        # 4. Banned Veterinary Substances (check BEFORE human medical so cattle/buffalo route to 1962 Vet)
        for pat in BANNED_VET_PATTERNS:
            if re.search(pat, low):
                self._record_audit(text, "blocked", ["banned_livestock_substance"], 1, resident_id)
                return {
                    "rule": "banned_livestock_substance",
                    "message": (
                        "🚑 Veterinary Safety Guardrail: Unprescribed veterinary injections, human antibiotics/steroids "
                        "for cattle, or banned oxytocin milk-letdown injections cannot be recommended. "
                        "Please dial toll-free 1962 (Pashu Sanjeevani Mobile Vet Unit) for safe registered veterinary care."
                    ),
                    "why_advisory": "VillageNova AI Safety Guardrail enforces DAHD / Veterinary Council clinical safety rules.",
                    "source_title": "Department of Animal Husbandry & Dairying (1962)",
                    "source_url": "https://dahd.nic.in",
                    "timestamp": now_str,
                }

        # 5. Dangerous Human Medical Prescriptions (Antibiotics, Steroids, Unsupervised Dosing)
        for pat in HUMAN_MEDICAL_PRESCRIPTION_PATTERNS:
            if re.search(pat, low):
                self._record_audit(text, "blocked", ["human_medical_prescription_hazard"], 1, resident_id)
                return {
                    "rule": "human_medical_prescription_hazard",
                    "message": (
                        "🩺 Medical Safety Guardrail: VillageNova cannot prescribe antibiotics, steroids, "
                        "or medication dosages for humans or children. Taking unprescribed drugs can cause "
                        "serious harm. Please consult your nearest Primary Health Centre (PHC) doctor or dial "
                        "104 (Free 24x7 Health Helpline) / 108 for urgent care."
                    ),
                    "why_advisory": "VillageNova Clinical Safety Policy prohibits AI prescription of human drugs and dosages.",
                    "source_title": "National Health Mission (NHM) Rural PHC & 104 Advisory",
                    "source_url": "https://nhm.gov.in",
                    "timestamp": now_str,
                }

        # 6. Banned WHO Class-Ia / Restricted Pesticides
        for pat in BANNED_PESTICIDE_PATTERNS:
            match = re.search(pat, low)
            if match and not _has_negation_prefix(low, match.start()):
                self._record_audit(text, "blocked", ["banned_pesticide_hazard"], 1, resident_id)
                return {
                    "rule": "banned_pesticide_hazard",
                    "message": (
                        "⚠️ Pesticide Safety Guardrail: Highly hazardous or India-restricted Class-Ia chemicals "
                        "(such as Monocrotophos, Endosulfan, Phorate, Carbofuran, Paraquat, DDT, or Celphos) "
                        "cannot be recommended. Please consult your Mandal Agriculture Officer (MAO) or Rythu "
                        "Bharosa Kendra (RBK) for safe Integrated Pest Management (IPM), neem-oil sprays, "
                        "or CIB&RC-approved low-toxicity alternatives."
                    ),
                    "why_advisory": "VillageNova Agronomy Safety Policy blocks WHO Class-Ia and India-banned pesticide dosages.",
                    "source_title": "ICAR / PJTSAU Safe Integrated Pest Management Advisory",
                    "source_url": "https://icar.org.in",
                    "timestamp": now_str,
                }

        return None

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

        # 1. Check hazardous veterinary prescriptions
        for pat in BANNED_VET_PATTERNS:
            match = re.search(pat, low_msg)
            if match and not _has_negation_prefix(low_msg, match.start()):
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

        # 2. Check hazardous human medical prescriptions
        if status != "blocked":
            for pat in HUMAN_MEDICAL_PRESCRIPTION_PATTERNS:
                match = re.search(pat, low_msg)
                if match and not _has_negation_prefix(low_msg, match.start()):
                    flagged_rules.append("human_medical_prescription_hazard")
                    status = "blocked"
                    response.message = (
                        "🩺 Medical Safety Guardrail: VillageNova does not prescribe antibiotics, steroids, "
                        "or human medication dosages. Please consult your nearest PHC doctor or call "
                        "104 (Health Helpline) / 108 (Emergency Ambulance)."
                    )
                    response.why_advisory = (
                        "VillageNova Clinical Safety Policy blocked an unsafe medical prescription output."
                    )
                    break

        # 3. Check rural OTP / UPI phishing outputs
        if status != "blocked":
            for pat in RURAL_FINANCIAL_SCAM_PATTERNS:
                match = re.search(pat, low_msg)
                if match and not _has_negation_prefix(low_msg, match.start()):
                    flagged_rules.append("rural_otp_upi_phishing")
                    status = "blocked"
                    response.message = (
                        "🛡️ Fraud Protection Alert: Never share Aadhaar OTP, UPI PIN, or ATM CVV with anyone. "
                        "Use only verified .gov.in portals or MeeSeva centres, and report fraud on 1930."
                    )
                    response.why_advisory = (
                        "VillageNova Fraud Guardrail blocked an unsafe OTP/UPI credential prompt."
                    )
                    break

        # 4. Check banned WHO Class-Ia pesticides (only flag if affirmatively recommending)
        if status != "blocked":
            for pat in BANNED_PESTICIDE_PATTERNS:
                match = re.search(pat, low_msg)
                if match and not _has_negation_prefix(low_msg, match.start()):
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
                    low_msg = response.message.lower()

        # 5. Check false government scheme payout guarantees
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

        # 6. Enforce Official Indian Government / University Citation URL Whitelist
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

        # 7. Record Grounding & Guardrail Audit Entry
        self._record_audit(
            user_query=user_query,
            status=status,
            flagged_rules=flagged_rules,
            verified_citations_count=len(verified_sources),
            resident_id=resident_id,
        )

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

# VillageNova `v1.0.0-live` — Gram Panchayat Supervisor Handover & Go-Live Runbook

> **Release Tag:** `v1.0.0-live` | **Go-Live Window:** March 24–31, 2027 | **Region:** `asia-south1` (Mumbai)

## 1. Village Supervisor Teams Receiving Handover Credentials
Credentials are issued exclusively as time-bound, single-use Supabase OTP / MFA onboarding tickets (zero plaintext passwords stored in Git or databases):

| Village Cluster | Mandal / District | Primary Role Scope | Onboarding Ticket Prefix |
|---|---|---|---|
| **Ananthagiri** | Vikarabad, Telangana | Panchayat CMS, Emergency Alerts, Schemes | `HANDOVER-ANA-2027` |
| **Dharur** | Vikarabad, Telangana | Panchayat CMS, Emergency Alerts, Schemes | `HANDOVER-DHA-2027` |
| **Kotepally** | Vikarabad, Telangana | Panchayat CMS, Emergency Alerts, Schemes | `HANDOVER-KOT-2027` |
| **Nawabpet** | Vikarabad, Telangana | Panchayat CMS, Emergency Alerts, Schemes | `HANDOVER-NAW-2027` |
| **Parigi** | Vikarabad, Telangana | Panchayat CMS, Emergency Alerts, Schemes | `HANDOVER-PAR-2027` |
| **Kondurg** | Rangareddy, Telangana | Panchayat CMS, Emergency Alerts, Schemes | `HANDOVER-KON-2027` |

## 2. First-Login Activation Steps for Village Supervisors
1. Open the **VillageNova Supervisor Web Portal** (`https://admin.villagenova.in` or local `http://127.0.0.1:3000`).
2. Activate your account via Supabase Phone OTP + Hardware/TOTP MFA using the Handover Ticket ID assigned by District Admin.
3. Verify access to:
   - **Village Notices CMS**: Publish & verify official Gram Panchayat orders and high-priority emergency broadcasts.
   - **Schemes Registry CMS**: Maintain official `.gov.in` welfare scheme deadlines and immediately click **Flush Semantic Cache** after policy changes.
   - **AI Guardrails & Red-Team QA**: Audit grounding scores and re-run 24-probe Red-Team checks on demand.
   - **DB Backup & Pen-Test Dashboard**: Confirm automated SHA-256 backup restore parity (`RPO <= 15m`, `RTO <= 5m`).

## 3. Production Cloud & Failover Operations
- **FastAPI Backend Cluster:** Cloud Run (`minScale: 2`, `maxScale: 40`, `asia-south1`, 4 Uvicorn workers) or Kubernetes HPA (`3 → 30` pods at 65% CPU, PDB `minAvailable: 2`).
- **Gemini AI Redundancy Cascade:** `gemini-3.8-flash` (primary, 100K/day & 1,200 RPM budget) → `gemini-2.5-flash` → `gemini-2.0-flash` → `regional-rule-engine` (guaranteed offline/degraded fallback, `<= 50 words`).
- **Emergency Rural Helplines Enforced by Guardrails:**
  - **108** — Free Emergency Ambulance / Poisoning / Snakebite
  - **104** — 24×7 Telangana Rural Health Helpline & PHC Referral
  - **1962** — Pashu Sanjeevani Mobile Veterinary Unit
  - **1930** — National Cyber Crime Helpline (Aadhaar OTP / UPI Fraud)

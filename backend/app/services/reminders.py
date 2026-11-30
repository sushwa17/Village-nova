"""
VillageNova Week 17 Service: Scheme Application Tracker, Deadline Reminder Scheduler,
Multilingual Voice Reminder Generator & Resident Notification Inbox.
"""

from datetime import date, datetime, time, timedelta, timezone
from typing import Any, Dict, List, Optional, Tuple
import uuid

from app.schemas.notification import (
    DeadlineAlertsGenerateOut,
    NotificationInboxOut,
    NotificationItemOut,
)
from app.schemas.scheme import (
    ResidentEligibilityInput,
    SchemeApplicationOut,
    SchemeReminderCreateRequest,
    SchemeReminderOut,
    SchemeTimelineStepOut,
    SchemeTrackRequest,
)


TRACKING_STAGES: List[Tuple[str, str, int, str]] = [
    (
        "preparing_docs",
        "Preparing Docs",
        25,
        "Verify Aadhaar, Pattadar Passbook & bank passbook copies before visiting RBK/MeeSeva.",
    ),
    (
        "submitted",
        "Submitted",
        50,
        "Keep your acknowledgement slip safe; Mandal AEO field check usually completes within 7–10 days.",
    ),
    (
        "under_verification",
        "Under Verification",
        75,
        "Ensure Aadhaar e-KYC and NPCI bank seeding stay active for verification clearance.",
    ),
    (
        "approved",
        "Approved",
        90,
        "Sanction approved! Direct Benefit Transfer (DBT) credit will reflect in your linked bank account.",
    ),
    (
        "disbursed",
        "Benefit Credited",
        100,
        "Benefit disbursed. Check bank SMS / passbook entry and keep receipt for next season.",
    ),
]

VALID_TRACKING_STATUSES = {stage[0] for stage in TRACKING_STAGES}


def _today_utc_date() -> date:
    return datetime.now(timezone.utc).date()


def compute_days_until_deadline(deadline: Optional[date]) -> Optional[int]:
    if not deadline:
        return None
    return (deadline - _today_utc_date()).days


def _find_scheme_in_catalog(scheme_identifier: str) -> Optional[Dict[str, Any]]:
    from app.services.schemes import SCHEMES_CATALOG

    norm = scheme_identifier.strip().lower()
    for item in SCHEMES_CATALOG:
        if item["scheme_code"].lower() == norm:
            return item
    # Also allow hyphenated aliases like "pm-kisan" -> "pm_kisan"
    underscored = norm.replace("-", "_")
    for item in SCHEMES_CATALOG:
        if item["scheme_code"].lower() == underscored:
            return item
    return None


def _build_timeline_steps(current_status: str) -> Tuple[List[SchemeTimelineStepOut], str, int, str]:
    status_norm = current_status if current_status in VALID_TRACKING_STATUSES else "preparing_docs"
    idx_map = {s[0]: i for i, s in enumerate(TRACKING_STAGES)}
    curr_idx = idx_map[status_norm]

    steps: List[SchemeTimelineStepOut] = []
    for i, (key, label, _pct, _next_tip) in enumerate(TRACKING_STAGES):
        steps.append(
            SchemeTimelineStepOut(
                step_key=key,
                label=label,
                completed=i <= curr_idx,
                is_current=i == curr_idx,
            )
        )
    _, status_label, progress_pct, next_step_label = TRACKING_STAGES[curr_idx]
    return steps, status_label, progress_pct, next_step_label


def generate_scheme_voice_reminder(
    scheme: Dict[str, Any],
    resident_name: str = "Ravi",
    language: str = "te",
    days_left: Optional[int] = None,
    custom_note: Optional[str] = None,
) -> Tuple[str, str, str, str]:
    """
    Team C Week 17: Generates concise, natural spoken voice scripts (Telugu, Hindi, English)
    and push notification copy for upcoming scheme deadlines (<45 words for rural audio clarity).
    Returns (localized_voice_script, english_voice_script, notif_title, notif_body).
    """
    title = scheme["title"]
    deadline_str = scheme.get("deadline_label") or "Open Year-Round"
    apply_at = scheme.get("application_mode", "RBK / MeeSeva")
    top_docs = ", ".join(scheme.get("required_documents", [])[:2]) or "Aadhaar Card and Passbook"
    urgency_en = (
        f"only {days_left} days left"
        if days_left is not None and days_left > 0
        else (f"deadline {deadline_str}" if deadline_str != "Open Year-Round" else "registration is open now")
    )
    note_suffix = f" Note: {custom_note.strip()}." if custom_note and custom_note.strip() else ""

    en_script = (
        f"Namaste {resident_name}! Reminder for {title}: {urgency_en} ({deadline_str}). "
        f"Keep {top_docs} ready and complete submission at {apply_at}.{note_suffix}"
    )

    lang = (language or "te").strip().lower()
    if lang == "te":
        te_days = (
            f"ఇంకా {days_left} రోజులు మాత్రమే మిగిలాయి"
            if days_left is not None and days_left > 0
            else f"గడువు {deadline_str}"
        )
        localized_script = (
            f"నమస్కారం {resident_name} గారు! {title} పథకం దరఖాస్తు రిమైండర్: {te_days}. "
            f"{top_docs} సిద్ధంగా ఉంచుకుని సమీప {apply_at} కేంద్రంలో నమోదు పూర్తి చేయండి."
        )
        if custom_note and custom_note.strip():
            localized_script = f"{localized_script} గమనిక: {custom_note.strip()}."
    elif lang == "hi":
        hi_days = (
            f"केवल {days_left} दिन शेष हैं"
            if days_left is not None and days_left > 0
            else f"अंतिम तिथि {deadline_str} है"
        )
        localized_script = (
            f"नमस्ते {resident_name} जी! {title} योजना का रिमाइंडर: {hi_days}। "
            f"कृपया {top_docs} तैयार रखें और नजदीकी {apply_at} पर आवेदन पूरा करें।"
        )
        if custom_note and custom_note.strip():
            localized_script = f"{localized_script} नोट: {custom_note.strip()}।"
    else:
        localized_script = en_script

    notif_title = f"⏰ Deadline Alert: {title.split('(')[0].strip()}"
    notif_body = (
        f"Due {deadline_str} • Prepare {top_docs} & submit via {apply_at}."
        if deadline_str != "Open Year-Round"
        else f"Open enrollment • Prepare {top_docs} & apply via {apply_at}."
    )
    return localized_script, en_script, notif_title, notif_body


class SchemeTrackingAndReminderStore:
    """
    In-memory stateful coordinator mirroring Week 17 PostgreSQL tables
    (`scheme_applications`, `scheme_reminders`, `notifications`) for instant offline/demo execution.
    """

    def __init__(self) -> None:
        # user_id -> {scheme_code -> dict}
        self._applications: Dict[str, Dict[str, Dict[str, Any]]] = {}
        # user_id -> List[SchemeReminderOut]
        self._reminders: Dict[str, List[SchemeReminderOut]] = {}
        # user_id -> List[NotificationItemOut]
        self._notifications: Dict[str, List[NotificationItemOut]] = {}

    def _ensure_user_seeded(
        self,
        user_id: str,
        resident_name: str = "Ravi",
    ) -> None:
        now = datetime.now(timezone.utc)
        if user_id not in self._applications:
            self._applications[user_id] = {
                "pm_kisan": {
                    "id": str(uuid.uuid5(uuid.NAMESPACE_DNS, f"app-{user_id}-pm_kisan")),
                    "scheme_code": "pm_kisan",
                    "status": "submitted",
                    "reference_number": "PMK-TS-VKB-2026-8841",
                    "submission_channel": "PM-KISAN Portal / MeeSeva",
                    "notes": "e-KYC verified at Ananthagiri CSC; awaiting Mandal AEO sign-off.",
                    "updated_at": now - timedelta(hours=6),
                }
            }

        if user_id not in self._reminders:
            rythu = _find_scheme_in_catalog("rythu_bharosa")
            reminders_list: List[SchemeReminderOut] = []
            if rythu:
                dl = rythu.get("deadline")
                d_left = compute_days_until_deadline(dl)
                remind_dt = (
                    datetime.combine(dl - timedelta(days=7), time(9, 0), tzinfo=timezone.utc)
                    if dl
                    else now + timedelta(days=3)
                )
                if remind_dt <= now:
                    remind_dt = now + timedelta(days=1)
                te_script, en_script, n_title, n_body = generate_scheme_voice_reminder(
                    rythu,
                    resident_name=resident_name,
                    language="te",
                    days_left=d_left,
                )
                reminders_list.append(
                    SchemeReminderOut(
                        id=str(uuid.uuid5(uuid.NAMESPACE_DNS, f"rem-{user_id}-rythu_bharosa")),
                        scheme_code="rythu_bharosa",
                        scheme_title=rythu["title"],
                        remind_at=remind_dt,
                        days_before_deadline=7,
                        channel="push_and_voice",
                        language="te",
                        voice_script=te_script,
                        voice_script_english=en_script,
                        notification_title=n_title,
                        notification_body=n_body,
                        status="scheduled",
                        created_at=now - timedelta(hours=4),
                    )
                )
            self._reminders[user_id] = reminders_list

        if user_id not in self._notifications:
            pmfby = _find_scheme_in_catalog("pmfby")
            rythu = _find_scheme_in_catalog("rythu_bharosa")
            seeded_notifs: List[NotificationItemOut] = []
            if pmfby:
                d_left = compute_days_until_deadline(pmfby.get("deadline"))
                te_s, _en_s, n_t, n_b = generate_scheme_voice_reminder(
                    pmfby,
                    resident_name=resident_name,
                    language="te",
                    days_left=d_left,
                )
                seeded_notifs.append(
                    NotificationItemOut(
                        id=str(uuid.uuid5(uuid.NAMESPACE_DNS, f"notif-{user_id}-pmfby")),
                        domain="scheme",
                        title=n_t,
                        body=n_b,
                        voice_script=te_s,
                        language="te",
                        priority="high",
                        related_code="pmfby",
                        scheduled_for=now - timedelta(hours=2),
                        is_read=False,
                        created_at=now - timedelta(hours=2),
                    )
                )
            if rythu:
                d_left = compute_days_until_deadline(rythu.get("deadline"))
                te_s, _en_s, n_t, n_b = generate_scheme_voice_reminder(
                    rythu,
                    resident_name=resident_name,
                    language="te",
                    days_left=d_left,
                )
                seeded_notifs.append(
                    NotificationItemOut(
                        id=str(uuid.uuid5(uuid.NAMESPACE_DNS, f"notif-{user_id}-rythu")),
                        domain="scheme",
                        title=f"🔊 Voice Reminder Ready: {rythu['title'].split('(')[0].strip()}",
                        body=n_b,
                        voice_script=te_s,
                        language="te",
                        priority="normal",
                        related_code="rythu_bharosa",
                        scheduled_for=now - timedelta(hours=4),
                        is_read=False,
                        created_at=now - timedelta(hours=4),
                    )
                )
            seeded_notifs.append(
                NotificationItemOut(
                    id=str(uuid.uuid5(uuid.NAMESPACE_DNS, f"notif-{user_id}-village-power")),
                    domain="village",
                    title="⚡ Ananthagiri 3-Phase Borewell Power Alert",
                    body="Grid maintenance schedule active: 4:00 AM–11:00 AM & 7:00 PM–10:00 PM.",
                    voice_script="అనంతగిరి గ్రామ రైతులకు ముఖ్య ప్రకటన: బోర్‌వెల్ త్రీ-ఫేజ్ విద్యుత్ ఉదయం 4 నుండి 11 గంటల వరకు అందుబాటులో ఉంటుంది.",
                    language="te",
                    priority="critical",
                    related_code="bul_001",
                    scheduled_for=now - timedelta(hours=3),
                    is_read=False,
                    created_at=now - timedelta(hours=3),
                )
            )
            self._notifications[user_id] = seeded_notifs

    def get_tracking_snapshot(self, user_id: str, scheme_code: str) -> Tuple[Optional[str], Optional[str], bool]:
        """Returns (tracking_status, tracking_reference, has_active_reminder) for card rendering."""
        self._ensure_user_seeded(user_id)
        app_rec = self._applications[user_id].get(scheme_code)
        has_rem = any(
            r.scheme_code == scheme_code and r.status == "scheduled"
            for r in self._reminders[user_id]
        )
        if not app_rec:
            return None, None, has_rem
        return app_rec["status"], app_rec.get("reference_number"), has_rem

    def _hydrate_application(self, user_id: str, raw_app: Dict[str, Any]) -> SchemeApplicationOut:
        from app.services.schemes import scheme_state_store

        scheme = _find_scheme_in_catalog(raw_app["scheme_code"])
        assert scheme is not None
        req_docs = list(scheme.get("required_documents", []))
        checked_all = scheme_state_store.get_checked_docs(user_id, scheme["scheme_code"])
        checked_docs = [d for d in checked_all if d in req_docs]
        steps, status_label, progress_pct, next_step_label = _build_timeline_steps(raw_app["status"])

        active_rems = [
            r
            for r in self._reminders.get(user_id, [])
            if r.scheme_code == scheme["scheme_code"] and r.status == "scheduled"
        ]
        active_rems.sort(key=lambda r: r.remind_at)
        next_rem_at = active_rems[0].remind_at if active_rems else None

        dl = scheme.get("deadline")
        return SchemeApplicationOut(
            id=raw_app["id"],
            scheme_code=scheme["scheme_code"],
            scheme_title=scheme["title"],
            department=scheme["department"],
            benefit_summary=scheme["benefit_summary"],
            status=raw_app["status"],
            status_label=status_label,
            progress_percent=progress_pct,
            reference_number=raw_app.get("reference_number"),
            submission_channel=raw_app.get("submission_channel") or scheme.get("application_mode", "RBK / MeeSeva"),
            notes=raw_app.get("notes"),
            next_step_label=next_step_label,
            deadline=dl,
            deadline_label=scheme.get("deadline_label"),
            days_until_deadline=compute_days_until_deadline(dl),
            documents_ready_count=len(checked_docs),
            documents_total_count=len(req_docs),
            required_documents=req_docs,
            checked_documents=checked_docs,
            timeline_steps=steps,
            has_active_reminder=len(active_rems) > 0,
            next_reminder_at=next_rem_at,
            updated_at=raw_app["updated_at"],
        )

    def track_application(
        self,
        user_id: str,
        scheme_identifier: str,
        payload: SchemeTrackRequest,
        resident_name: str = "Ravi",
    ) -> Optional[SchemeApplicationOut]:
        from app.services.schemes import scheme_state_store

        scheme = _find_scheme_in_catalog(scheme_identifier)
        if not scheme:
            return None

        self._ensure_user_seeded(user_id, resident_name=resident_name)
        status_norm = payload.status.strip().lower()
        if status_norm not in VALID_TRACKING_STATUSES:
            raise ValueError(
                f"Invalid application status '{payload.status}'. "
                f"Allowed: {', '.join(sorted(VALID_TRACKING_STATUSES))}"
            )

        scheme_code = scheme["scheme_code"]
        now = datetime.now(timezone.utc)
        existing = self._applications[user_id].get(scheme_code)
        app_id = existing["id"] if existing else str(uuid.uuid4())
        ref_no = (
            payload.reference_number.strip()
            if payload.reference_number and payload.reference_number.strip()
            else (
                existing.get("reference_number")
                if existing and existing.get("reference_number")
                else (f"VN-{scheme_code.upper()[:6]}-{str(uuid.uuid4())[:6].upper()}" if status_norm != "preparing_docs" else None)
            )
        )

        record = {
            "id": app_id,
            "scheme_code": scheme_code,
            "status": status_norm,
            "reference_number": ref_no,
            "submission_channel": payload.submission_channel
            or (existing.get("submission_channel") if existing else None)
            or scheme.get("application_mode", "RBK / MeeSeva"),
            "notes": payload.notes if payload.notes is not None else (existing.get("notes") if existing else None),
            "updated_at": now,
        }
        self._applications[user_id][scheme_code] = record

        # Ensure tracked scheme is also bookmarked in Saved Schemes
        if scheme_code not in scheme_state_store.get_saved_codes(user_id):
            scheme_state_store.toggle_saved(user_id, scheme_code)

        hydrated = self._hydrate_application(user_id, record)

        # Insert tracking progress notification
        self._notifications[user_id].insert(
            0,
            NotificationItemOut(
                id=str(uuid.uuid4()),
                domain="scheme",
                title=f"📋 Application Updated: {scheme['title'].split('(')[0].strip()}",
                body=f"Status moved to '{hydrated.status_label}'"
                + (f" (Ref: {hydrated.reference_number})" if hydrated.reference_number else "")
                + f". {hydrated.next_step_label}",
                voice_script=(
                    f"నమస్కారం {resident_name} గారు! మీ {scheme['title']} దరఖాస్తు స్థితి "
                    f"'{hydrated.status_label}' గా నవీకరించబడింది."
                ),
                language="te",
                priority="normal",
                related_code=scheme_code,
                scheduled_for=now,
                is_read=False,
                created_at=now,
            ),
        )
        return hydrated

    def list_tracked_applications(
        self,
        user_id: str,
        resident_name: str = "Ravi",
    ) -> List[SchemeApplicationOut]:
        self._ensure_user_seeded(user_id, resident_name=resident_name)
        records = list(self._applications[user_id].values())
        records.sort(key=lambda r: r["updated_at"], reverse=True)
        return [self._hydrate_application(user_id, r) for r in records]

    def schedule_reminder(
        self,
        user_id: str,
        scheme_identifier: str,
        payload: SchemeReminderCreateRequest,
        resident_name: str = "Ravi",
    ) -> Optional[SchemeReminderOut]:
        scheme = _find_scheme_in_catalog(scheme_identifier)
        if not scheme:
            return None

        self._ensure_user_seeded(user_id, resident_name=resident_name)
        now = datetime.now(timezone.utc)
        dl = scheme.get("deadline")
        d_left = compute_days_until_deadline(dl)

        if payload.remind_at is not None:
            remind_dt = (
                payload.remind_at
                if payload.remind_at.tzinfo is not None
                else payload.remind_at.replace(tzinfo=timezone.utc)
            )
        elif dl is not None:
            candidate = datetime.combine(
                dl - timedelta(days=payload.days_before_deadline),
                time(9, 0),
                tzinfo=timezone.utc,
            )
            remind_dt = candidate if candidate > now else now + timedelta(hours=12)
        else:
            remind_dt = now + timedelta(days=min(payload.days_before_deadline, 7))

        voice_script, voice_en, notif_title, notif_body = generate_scheme_voice_reminder(
            scheme=scheme,
            resident_name=resident_name,
            language=payload.language,
            days_left=d_left,
            custom_note=payload.custom_note,
        )

        rem = SchemeReminderOut(
            id=str(uuid.uuid4()),
            scheme_code=scheme["scheme_code"],
            scheme_title=scheme["title"],
            remind_at=remind_dt,
            days_before_deadline=payload.days_before_deadline,
            channel=payload.channel,
            language=payload.language,
            voice_script=voice_script,
            voice_script_english=voice_en,
            notification_title=notif_title,
            notification_body=notif_body,
            status="scheduled",
            created_at=now,
        )

        # Replace existing scheduled reminder for the same scheme so user has 1 clean active reminder per scheme
        self._reminders[user_id] = [
            r
            for r in self._reminders[user_id]
            if not (r.scheme_code == scheme["scheme_code"] and r.status == "scheduled")
        ]
        self._reminders[user_id].insert(0, rem)

        self._notifications[user_id].insert(
            0,
            NotificationItemOut(
                id=str(uuid.uuid4()),
                domain="scheme",
                title=f"🔔 Reminder Set: {scheme['title'].split('(')[0].strip()}",
                body=f"Scheduled for {remind_dt.strftime('%d %b %Y, %I:%M %p')} ({payload.channel.replace('_', ' ')}). {notif_body}",
                voice_script=voice_script,
                language=payload.language,
                priority="high",
                related_code=scheme["scheme_code"],
                scheduled_for=remind_dt,
                is_read=False,
                created_at=now,
            ),
        )
        return rem

    def list_reminders(
        self,
        user_id: str,
        resident_name: str = "Ravi",
    ) -> List[SchemeReminderOut]:
        self._ensure_user_seeded(user_id, resident_name=resident_name)
        return [r for r in self._reminders[user_id] if r.status != "dismissed"]

    def cancel_reminder(self, user_id: str, reminder_id: str) -> bool:
        self._ensure_user_seeded(user_id)
        for idx, r in enumerate(self._reminders[user_id]):
            if r.id == reminder_id:
                self._reminders[user_id][idx] = r.model_copy(update={"status": "dismissed"})
                return True
        return False

    def generate_deadline_alerts(
        self,
        profile: ResidentEligibilityInput,
        language: str = "te",
        within_days: int = 120,
    ) -> DeadlineAlertsGenerateOut:
        from app.services.schemes import get_recommended_schemes

        self._ensure_user_seeded(profile.user_id, resident_name=profile.resident_name)
        rec = get_recommended_schemes(profile)
        now = datetime.now(timezone.utc)

        generated: List[NotificationItemOut] = []
        voice_lines: List[str] = []

        for item in rec.recommended:
            if not item.deadline:
                continue
            d_left = compute_days_until_deadline(item.deadline)
            if d_left is None or d_left < 0 or d_left > within_days:
                continue

            raw_scheme = _find_scheme_in_catalog(item.scheme_code)
            if not raw_scheme:
                continue

            voice_script, _voice_en, notif_title, notif_body = generate_scheme_voice_reminder(
                scheme=raw_scheme,
                resident_name=profile.resident_name,
                language=language,
                days_left=d_left,
            )
            priority = "critical" if d_left <= 30 else ("high" if d_left <= 60 else "normal")
            notif = NotificationItemOut(
                id=str(uuid.uuid4()),
                domain="scheme",
                title=f"{notif_title} ({d_left}d left)",
                body=notif_body,
                voice_script=voice_script,
                language=language,
                priority=priority,
                related_code=item.scheme_code,
                scheduled_for=now,
                is_read=False,
                created_at=now,
            )
            generated.append(notif)
            voice_lines.append(voice_script)
            if len(generated) >= 4:
                break

        # Prepend newly generated alerts to resident inbox
        for n in reversed(generated):
            self._notifications[profile.user_id].insert(0, n)

        if voice_lines:
            voice_digest = " ".join(voice_lines[:2])
        elif language == "te":
            voice_digest = f"నమస్కారం {profile.resident_name} గారు! రాబోయే {within_days} రోజుల్లో అత్యవసర పథకం గడువులు లేవు."
        elif language == "hi":
            voice_digest = f"नमस्ते {profile.resident_name} जी! अगले {within_days} दिनों में कोई तत्काल योजना अंतिम तिथि नहीं है।"
        else:
            voice_digest = f"Hello {profile.resident_name}! No urgent scheme deadlines within the next {within_days} days."

        return DeadlineAlertsGenerateOut(
            generated_count=len(generated),
            language=language,
            voice_digest=voice_digest,
            notifications=generated,
        )

    def get_inbox(
        self,
        user_id: str,
        resident_name: str = "Ravi",
    ) -> NotificationInboxOut:
        self._ensure_user_seeded(user_id, resident_name=resident_name)
        notifs = list(self._notifications[user_id])
        notifs.sort(key=lambda n: n.created_at, reverse=True)
        active_rems = [r for r in self._reminders[user_id] if r.status == "scheduled"]
        unread_cnt = sum(1 for n in notifs if not n.is_read)
        return NotificationInboxOut(
            unread_count=unread_cnt,
            total_count=len(notifs),
            upcoming_reminders_count=len(active_rems),
            notifications=notifs,
            reminders=active_rems,
        )

    def mark_notification_read(self, user_id: str, notification_id: str) -> Optional[NotificationItemOut]:
        self._ensure_user_seeded(user_id)
        for idx, n in enumerate(self._notifications[user_id]):
            if n.id == notification_id:
                updated = n.model_copy(update={"is_read": True})
                self._notifications[user_id][idx] = updated
                return updated
        return None

    def mark_all_read(self, user_id: str) -> int:
        self._ensure_user_seeded(user_id)
        changed = 0
        next_list: List[NotificationItemOut] = []
        for n in self._notifications[user_id]:
            if not n.is_read:
                changed += 1
                next_list.append(n.model_copy(update={"is_read": True}))
            else:
                next_list.append(n)
        self._notifications[user_id] = next_list
        return changed

    def get_home_counts(self, user_id: str, resident_name: str = "Ravi") -> Tuple[int, int]:
        """Returns (tracked_schemes_count, unread_notifications_count) for GET /v1/home."""
        self._ensure_user_seeded(user_id, resident_name=resident_name)
        tracked_cnt = len(self._applications[user_id])
        unread_cnt = sum(1 for n in self._notifications[user_id] if not n.is_read)
        return tracked_cnt, unread_cnt


# Singleton service store
scheme_tracking_service = SchemeTrackingAndReminderStore()

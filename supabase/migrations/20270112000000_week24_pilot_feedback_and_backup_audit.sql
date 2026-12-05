-- ==============================================================================
-- VILLAGENOVA WEEK 24: VILLAGE PILOT FEEDBACK & AUTOMATED BACKUP VERIFICATION
-- ==============================================================================
-- Supports Phase 8 Week 24 closed 30-user rural field trial usability telemetry
-- and automated Team D database backup / SHA-256 restore verification audit logs.

CREATE TABLE IF NOT EXISTS public.pilot_usability_feedback (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    resident_id UUID REFERENCES public.resident_profiles(id) ON DELETE SET NULL,
    participant_code VARCHAR(32) NOT NULL,
    village_name VARCHAR(80) NOT NULL,
    role_segment VARCHAR(40) NOT NULL DEFAULT 'farmer',
    preferred_language VARCHAR(16) NOT NULL DEFAULT 'te',
    network_profile VARCHAR(24) NOT NULL DEFAULT '3g',
    task_completed BOOLEAN NOT NULL DEFAULT TRUE,
    touch_target_rating INTEGER NOT NULL CHECK (touch_target_rating BETWEEN 1 AND 5),
    font_legibility_rating INTEGER NOT NULL CHECK (font_legibility_rating BETWEEN 1 AND 5),
    ai_brevity_rating INTEGER NOT NULL CHECK (ai_brevity_rating BETWEEN 1 AND 5),
    notes TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

ALTER TABLE public.pilot_usability_feedback ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Residents and supervisors can manage pilot feedback" ON public.pilot_usability_feedback;
CREATE POLICY "Residents and supervisors can manage pilot feedback"
    ON public.pilot_usability_feedback FOR ALL
    USING (auth.role() = 'authenticated' OR auth.role() = 'service_role')
    WITH CHECK (auth.role() = 'authenticated' OR auth.role() = 'service_role');

CREATE INDEX IF NOT EXISTS idx_pilot_feedback_village_created
    ON public.pilot_usability_feedback (village_name, created_at DESC);


CREATE TABLE IF NOT EXISTS public.backup_verification_logs (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    verification_id VARCHAR(48) NOT NULL UNIQUE,
    snapshot_sha256 VARCHAR(64) NOT NULL,
    compressed_bytes INTEGER NOT NULL,
    migrations_included INTEGER NOT NULL,
    tables_verified INTEGER NOT NULL,
    restore_dry_run_passed BOOLEAN NOT NULL DEFAULT TRUE,
    rpo_minutes INTEGER NOT NULL DEFAULT 15,
    rto_minutes INTEGER NOT NULL DEFAULT 5,
    verified_by VARCHAR(80) NOT NULL DEFAULT 'automated-scheduler',
    verified_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

ALTER TABLE public.backup_verification_logs ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Supervisors can inspect backup verification logs" ON public.backup_verification_logs;
CREATE POLICY "Supervisors can inspect backup verification logs"
    ON public.backup_verification_logs FOR ALL
    USING (auth.role() = 'authenticated' OR auth.role() = 'service_role')
    WITH CHECK (auth.role() = 'authenticated' OR auth.role() = 'service_role');

CREATE INDEX IF NOT EXISTS idx_backup_verification_verified_at
    ON public.backup_verification_logs (verified_at DESC);

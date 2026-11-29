-- ==============================================================================
-- VillageNova Week 15 Migration: My Village Verified Alerts, AI GO Summaries
-- & Supabase Realtime Publication for Instant Community Broadcasts
-- ==============================================================================

-- 1. Extend village_updates table with verified authorship, deadlines, AI summaries & push telemetry
ALTER TABLE public.village_updates
    ADD COLUMN IF NOT EXISTS author_name VARCHAR(120) DEFAULT 'Panchayat Secretary',
    ADD COLUMN IF NOT EXISTS author_role VARCHAR(120) DEFAULT 'Gram Panchayat Admin',
    ADD COLUMN IF NOT EXISTS summary_en TEXT,
    ADD COLUMN IF NOT EXISTS summary_te TEXT,
    ADD COLUMN IF NOT EXISTS action_required TEXT,
    ADD COLUMN IF NOT EXISTS deadline_label VARCHAR(120),
    ADD COLUMN IF NOT EXISTS alert_priority VARCHAR(30) DEFAULT 'normal',
    ADD COLUMN IF NOT EXISTS push_dispatched_at TIMESTAMPTZ;

-- 2. Performance indexes for fast village + category + emergency lookups
CREATE INDEX IF NOT EXISTS idx_village_updates_village_cat_created
    ON public.village_updates (village_id, category, created_at DESC);

CREATE INDEX IF NOT EXISTS idx_village_updates_emergency_created
    ON public.village_updates (village_id, is_emergency, created_at DESC)
    WHERE is_emergency = TRUE;

-- 3. Enable Supabase Realtime replication for instant community & emergency alerts
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_publication WHERE pubname = 'supabase_realtime') THEN
        IF NOT EXISTS (
            SELECT 1
            FROM pg_publication_tables
            WHERE pubname = 'supabase_realtime'
              AND schemaname = 'public'
              AND tablename = 'village_updates'
        ) THEN
            ALTER PUBLICATION supabase_realtime ADD TABLE public.village_updates;
        END IF;
    END IF;
END $$;

-- 4. RLS Policy allowing authenticated residents to submit community notices
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM pg_policies
        WHERE schemaname = 'public'
          AND tablename = 'village_updates'
          AND policyname = 'Authenticated residents post village updates'
    ) THEN
        CREATE POLICY "Authenticated residents post village updates"
            ON public.village_updates
            FOR INSERT
            TO authenticated
            WITH CHECK (auth.uid() IS NOT NULL);
    END IF;
END $$;

-- 5. Seed initial Week 15 verified Panchayat, Agriculture, Education & Health notices
INSERT INTO public.village_updates (
    id, village_id, category, title, content, is_emergency, is_verified,
    author_name, author_role, summary_en, deadline_label, alert_priority
)
VALUES
    (
        'c0000000-0000-0000-0000-000000000001',
        'a0000000-0000-0000-0000-000000000001',
        'panchayat',
        '⚡ 3-Phase Agricultural Power Schedule Changed',
        'Due to 33/11 kV substation maintenance, 3-phase borewell power runs 4:00 AM–11:00 AM and 7:00 PM–10:00 PM starting Tuesday.',
        TRUE,
        TRUE,
        'TSSPDCL Vikarabad & Gram Panchayat',
        'Assistant Engineer / Panchayat Admin',
        'Borewell 3-phase power runs 4–11 AM & 7–10 PM from Tuesday due to grid work.',
        'Starting Tuesday',
        'critical'
    ),
    (
        'c0000000-0000-0000-0000-000000000002',
        'a0000000-0000-0000-0000-000000000001',
        'education',
        '🎓 NSP & Telangana Post-Matric Scholarship Biometric Verification',
        'High school and degree students must complete Aadhaar biometric authentication and bonafide upload at MeeSeva / Mandal Education Office before Friday 5 PM.',
        FALSE,
        TRUE,
        'Mandal Education Officer (MEO)',
        'School Education Department',
        'Students must finish Aadhaar biometric e-KYC & bonafide verification by Friday 5 PM.',
        'Friday 5:00 PM',
        'high'
    )
ON CONFLICT (id) DO NOTHING;

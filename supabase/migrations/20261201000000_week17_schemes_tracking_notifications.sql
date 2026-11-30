-- ==============================================================================
-- VillageNova Week 17 Migration: Scheme Application Tracker, Voice Deadline
-- Reminders & Resident Notifications Inbox (Phase 5 Consolidation)
-- ==============================================================================

-- 1. Scheme Applications Tracker Table
CREATE TABLE IF NOT EXISTS public.scheme_applications (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    resident_id UUID NOT NULL REFERENCES public.resident_profiles(id) ON DELETE CASCADE,
    scheme_code VARCHAR(100) NOT NULL REFERENCES public.schemes(scheme_code) ON DELETE CASCADE,
    status VARCHAR(50) NOT NULL DEFAULT 'preparing_docs', -- preparing_docs, submitted, under_verification, approved, disbursed
    reference_number VARCHAR(120),
    submission_channel VARCHAR(120) DEFAULT 'Rythu Bharosa Kendra (RBK) / MeeSeva',
    notes TEXT,
    next_step_label VARCHAR(255),
    submitted_at TIMESTAMPTZ,
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    created_at TIMESTAMPTZ DEFAULT NOW(),
    UNIQUE(resident_id, scheme_code)
);

-- 2. Scheme Deadline Reminders Table (Push + Localized Voice Scripts)
CREATE TABLE IF NOT EXISTS public.scheme_reminders (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    resident_id UUID NOT NULL REFERENCES public.resident_profiles(id) ON DELETE CASCADE,
    scheme_code VARCHAR(100) NOT NULL REFERENCES public.schemes(scheme_code) ON DELETE CASCADE,
    remind_at TIMESTAMPTZ NOT NULL,
    days_before_deadline INTEGER NOT NULL DEFAULT 7,
    channel VARCHAR(40) NOT NULL DEFAULT 'push_and_voice', -- push, voice, sms, push_and_voice
    language VARCHAR(16) NOT NULL DEFAULT 'te', -- te, hi, en
    voice_script TEXT NOT NULL,
    status VARCHAR(40) NOT NULL DEFAULT 'scheduled', -- scheduled, sent, dismissed
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 3. Resident Notifications Inbox Table (Schemes, Deadlines & Village Alerts)
CREATE TABLE IF NOT EXISTS public.notifications (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    resident_id UUID NOT NULL REFERENCES public.resident_profiles(id) ON DELETE CASCADE,
    domain VARCHAR(50) NOT NULL DEFAULT 'scheme', -- scheme, village, farm, emergency
    title VARCHAR(255) NOT NULL,
    body TEXT NOT NULL,
    voice_script TEXT,
    language VARCHAR(16) NOT NULL DEFAULT 'en',
    priority VARCHAR(30) NOT NULL DEFAULT 'normal', -- low, normal, high, critical
    related_code VARCHAR(100),
    scheduled_for TIMESTAMPTZ DEFAULT NOW(),
    is_read BOOLEAN DEFAULT FALSE,
    read_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 4. Performance Indexes
CREATE INDEX IF NOT EXISTS idx_scheme_applications_resident_status
    ON public.scheme_applications (resident_id, status);

CREATE INDEX IF NOT EXISTS idx_scheme_reminders_resident_remind_at
    ON public.scheme_reminders (resident_id, remind_at);

CREATE INDEX IF NOT EXISTS idx_notifications_resident_unread_created
    ON public.notifications (resident_id, is_read, created_at DESC);

-- 5. Enable Row Level Security (RLS)
ALTER TABLE public.scheme_applications ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.scheme_reminders ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.notifications ENABLE ROW LEVEL SECURITY;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_policies
        WHERE schemaname = 'public' AND tablename = 'scheme_applications' AND policyname = 'Residents manage own scheme applications'
    ) THEN
        CREATE POLICY "Residents manage own scheme applications"
            ON public.scheme_applications FOR ALL
            TO authenticated
            USING (auth.uid() = resident_id)
            WITH CHECK (auth.uid() = resident_id);
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM pg_policies
        WHERE schemaname = 'public' AND tablename = 'scheme_reminders' AND policyname = 'Residents manage own scheme reminders'
    ) THEN
        CREATE POLICY "Residents manage own scheme reminders"
            ON public.scheme_reminders FOR ALL
            TO authenticated
            USING (auth.uid() = resident_id)
            WITH CHECK (auth.uid() = resident_id);
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM pg_policies
        WHERE schemaname = 'public' AND tablename = 'notifications' AND policyname = 'Residents manage own notifications'
    ) THEN
        CREATE POLICY "Residents manage own notifications"
            ON public.notifications FOR ALL
            TO authenticated
            USING (auth.uid() = resident_id)
            WITH CHECK (auth.uid() = resident_id);
    END IF;
END $$;

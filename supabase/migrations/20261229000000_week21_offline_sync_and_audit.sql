-- ==============================================================================
-- VillageNova Week 21 Migration: Offline-First Batch Sync & AI Guardrail Audits
-- Creates sync_idempotency_ledger, ai_guardrail_audit_logs, and admin_audit_logs
-- with composite indexes and Supabase Row Level Security (RLS) policies.
-- ==============================================================================

-- 1. Offline Sync Idempotency Ledger (Prevents duplicate farm/milk/task replays on flaky rural 2G/3G)
CREATE TABLE IF NOT EXISTS public.sync_idempotency_ledger (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    resident_id UUID NOT NULL REFERENCES public.resident_profiles(id) ON DELETE CASCADE,
    device_id VARCHAR(120) NOT NULL DEFAULT 'mobile-device',
    client_mutation_id VARCHAR(120) NOT NULL,
    mutation_type VARCHAR(60) NOT NULL, -- farm_activity, task_toggle, milk_log, milestone_toggle, scholarship_bookmark
    payload_json JSONB NOT NULL DEFAULT '{}'::jsonb,
    server_entity_id VARCHAR(120),
    status VARCHAR(32) NOT NULL DEFAULT 'applied', -- applied, duplicate_skipped, failed
    client_timestamp TIMESTAMPTZ,
    applied_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    UNIQUE (resident_id, client_mutation_id)
);

-- 2. AI Hallucination Guardrail Audit Logs (Tracks safety validation on Ask VillageNova outputs)
CREATE TABLE IF NOT EXISTS public.ai_guardrail_audit_logs (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    resident_id UUID REFERENCES public.resident_profiles(id) ON DELETE SET NULL,
    query_preview VARCHAR(240) NOT NULL,
    guardrail_status VARCHAR(32) NOT NULL DEFAULT 'passed', -- passed, sanitized, blocked
    flagged_rules TEXT[] NOT NULL DEFAULT ARRAY[]::TEXT[],
    verified_citations_count INTEGER NOT NULL DEFAULT 0,
    grounding_score NUMERIC(4, 2) NOT NULL DEFAULT 1.00,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 3. Supervisor Admin Moderation & CMS Audit Logs (Foundation for Week 22 Next.js Admin Portal)
CREATE TABLE IF NOT EXISTS public.admin_audit_logs (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    supervisor_id VARCHAR(120) NOT NULL,
    action_type VARCHAR(80) NOT NULL, -- verify_bulletin, publish_scheme, emergency_alert, guardrail_review
    target_entity_id VARCHAR(120),
    notes TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 4. Performance Indexes
CREATE INDEX IF NOT EXISTS idx_sync_ledger_resident_applied
    ON public.sync_idempotency_ledger (resident_id, applied_at DESC);

CREATE INDEX IF NOT EXISTS idx_sync_ledger_mutation_type
    ON public.sync_idempotency_ledger (mutation_type, status);

CREATE INDEX IF NOT EXISTS idx_ai_guardrails_status_created
    ON public.ai_guardrail_audit_logs (guardrail_status, created_at DESC);

CREATE INDEX IF NOT EXISTS idx_admin_audit_created_action
    ON public.admin_audit_logs (created_at DESC, action_type);

-- 5. Enable Row Level Security (RLS)
ALTER TABLE public.sync_idempotency_ledger ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ai_guardrail_audit_logs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.admin_audit_logs ENABLE ROW LEVEL SECURITY;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_policies
        WHERE schemaname = 'public' AND tablename = 'sync_idempotency_ledger' AND policyname = 'Residents manage own offline sync ledger'
    ) THEN
        CREATE POLICY "Residents manage own offline sync ledger"
            ON public.sync_idempotency_ledger FOR ALL
            TO authenticated
            USING (auth.uid() = resident_id)
            WITH CHECK (auth.uid() = resident_id);
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM pg_policies
        WHERE schemaname = 'public' AND tablename = 'ai_guardrail_audit_logs' AND policyname = 'Residents view own AI guardrail audits'
    ) THEN
        CREATE POLICY "Residents view own AI guardrail audits"
            ON public.ai_guardrail_audit_logs FOR SELECT
            TO authenticated
            USING (auth.uid() = resident_id);
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM pg_policies
        WHERE schemaname = 'public' AND tablename = 'admin_audit_logs' AND policyname = 'Service role manages admin audit logs'
    ) THEN
        CREATE POLICY "Service role manages admin audit logs"
            ON public.admin_audit_logs FOR ALL
            TO service_role
            USING (TRUE)
            WITH CHECK (TRUE);
    END IF;
END $$;

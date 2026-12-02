-- ==============================================================================
-- VillageNova Week 20 Migration: Multilingual Voice-First Audio Pipeline (Bhashini)
-- Creates voice_sessions & voice_audio_logs with RLS policies + Phase 6 index tuning
-- ==============================================================================

-- 1. Voice Interaction Sessions Table (Tracks Bhashini ASR/TTS language & persona)
CREATE TABLE IF NOT EXISTS public.voice_sessions (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    resident_id UUID NOT NULL REFERENCES public.resident_profiles(id) ON DELETE CASCADE,
    conversation_id VARCHAR(120),
    preferred_language VARCHAR(12) NOT NULL DEFAULT 'te',
    speaker_persona VARCHAR(24) NOT NULL DEFAULT 'auto', -- auto, raju, lakshmi
    total_turns INTEGER NOT NULL DEFAULT 0,
    avg_pipeline_ms NUMERIC(8, 2) DEFAULT 0.0,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- 2. Voice Audio Turn Logs (ASR transcript, TTS provider, latency & cache telemetry)
CREATE TABLE IF NOT EXISTS public.voice_audio_logs (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    session_id UUID REFERENCES public.voice_sessions(id) ON DELETE SET NULL,
    resident_id UUID NOT NULL REFERENCES public.resident_profiles(id) ON DELETE CASCADE,
    direction VARCHAR(20) NOT NULL, -- asr_in, tts_out, roundtrip
    language VARCHAR(12) NOT NULL DEFAULT 'te',
    speaker VARCHAR(24) NOT NULL DEFAULT 'raju',
    provider VARCHAR(64) NOT NULL DEFAULT 'bhashini-regional-fallback',
    transcript_text TEXT,
    spoken_script TEXT,
    audio_duration_ms INTEGER NOT NULL DEFAULT 0,
    latency_ms INTEGER NOT NULL DEFAULT 0,
    cache_hit BOOLEAN NOT NULL DEFAULT FALSE,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 3. Week 20 Audio & Phase 6 Composite Performance Indexes
CREATE INDEX IF NOT EXISTS idx_voice_sessions_resident_updated
    ON public.voice_sessions (resident_id, updated_at DESC);

CREATE INDEX IF NOT EXISTS idx_voice_audio_logs_resident_created
    ON public.voice_audio_logs (resident_id, created_at DESC);

CREATE INDEX IF NOT EXISTS idx_voice_audio_logs_lang_speaker
    ON public.voice_audio_logs (language, speaker, direction);

-- Phase 6 Index Tuning for Hot Queries (Notifications Inbox & Resident Tasks)
CREATE INDEX IF NOT EXISTS idx_notifications_resident_unread_created
    ON public.notifications (resident_id, is_read, created_at DESC);

CREATE INDEX IF NOT EXISTS idx_tasks_resident_completed_created
    ON public.tasks (resident_id, is_completed, created_at DESC);

-- 4. Enable Row Level Security (RLS)
ALTER TABLE public.voice_sessions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.voice_audio_logs ENABLE ROW LEVEL SECURITY;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_policies
        WHERE schemaname = 'public' AND tablename = 'voice_sessions' AND policyname = 'Residents manage own voice sessions'
    ) THEN
        CREATE POLICY "Residents manage own voice sessions"
            ON public.voice_sessions FOR ALL
            TO authenticated
            USING (auth.uid() = resident_id)
            WITH CHECK (auth.uid() = resident_id);
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM pg_policies
        WHERE schemaname = 'public' AND tablename = 'voice_audio_logs' AND policyname = 'Residents view own voice audio logs'
    ) THEN
        CREATE POLICY "Residents view own voice audio logs"
            ON public.voice_audio_logs FOR ALL
            TO authenticated
            USING (auth.uid() = resident_id)
            WITH CHECK (auth.uid() = resident_id);
    END IF;
END $$;

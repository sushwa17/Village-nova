-- ==============================================================================
-- VillageNova Week 19 Migration: Education, Scholarships & Rural Youth Career Hub
-- Creates education_profiles, scholarship_bookmarks, learning_milestones, and
-- education_quiz_attempts tables with composite indexes & Supabase RLS policies.
-- ==============================================================================

-- 1. Education Learner Profile Table
CREATE TABLE IF NOT EXISTS public.education_profiles (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    resident_id UUID NOT NULL UNIQUE REFERENCES public.resident_profiles(id) ON DELETE CASCADE,
    learner_name VARCHAR(120) NOT NULL,
    grade_level VARCHAR(50) NOT NULL DEFAULT 'inter_12', -- class_10, inter_12, iti_diploma, ug_degree, skill_seeker
    target_goal VARCHAR(160) NOT NULL DEFAULT 'PJTSAU Agri-Polytechnic & Government Scholarships',
    family_income_inr INTEGER NOT NULL DEFAULT 150000,
    is_girl_student BOOLEAN NOT NULL DEFAULT FALSE,
    preferred_language VARCHAR(12) NOT NULL DEFAULT 'te',
    study_streak_days INTEGER NOT NULL DEFAULT 3,
    total_xp INTEGER NOT NULL DEFAULT 120,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- 2. Scholarship Bookmarks & Application Tracking Table
CREATE TABLE IF NOT EXISTS public.scholarship_bookmarks (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    resident_id UUID NOT NULL REFERENCES public.resident_profiles(id) ON DELETE CASCADE,
    scholarship_code VARCHAR(80) NOT NULL,
    application_status VARCHAR(40) NOT NULL DEFAULT 'bookmarked', -- bookmarked, preparing_docs, submitted, sanctioned
    reminder_scheduled BOOLEAN NOT NULL DEFAULT FALSE,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    UNIQUE (resident_id, scholarship_code)
);

-- 3. Personalized Study & Career Milestones Table
CREATE TABLE IF NOT EXISTS public.learning_milestones (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    resident_id UUID NOT NULL REFERENCES public.resident_profiles(id) ON DELETE CASCADE,
    track_code VARCHAR(80) NOT NULL,
    title VARCHAR(200) NOT NULL,
    category VARCHAR(60) NOT NULL DEFAULT 'scholarship_prep',
    xp_reward INTEGER NOT NULL DEFAULT 25,
    is_completed BOOLEAN NOT NULL DEFAULT FALSE,
    completed_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 4. Daily Bilingual Practice Quiz Attempts Table
CREATE TABLE IF NOT EXISTS public.education_quiz_attempts (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    resident_id UUID NOT NULL REFERENCES public.resident_profiles(id) ON DELETE CASCADE,
    quiz_date DATE NOT NULL DEFAULT CURRENT_DATE,
    score INTEGER NOT NULL DEFAULT 0,
    total_questions INTEGER NOT NULL DEFAULT 3,
    xp_earned INTEGER NOT NULL DEFAULT 0,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 5. Performance Indexes
CREATE INDEX IF NOT EXISTS idx_education_profiles_resident
    ON public.education_profiles (resident_id);

CREATE INDEX IF NOT EXISTS idx_scholarship_bookmarks_resident_code
    ON public.scholarship_bookmarks (resident_id, scholarship_code);

CREATE INDEX IF NOT EXISTS idx_learning_milestones_resident_track
    ON public.learning_milestones (resident_id, track_code, is_completed);

CREATE INDEX IF NOT EXISTS idx_education_quiz_resident_date
    ON public.education_quiz_attempts (resident_id, quiz_date DESC);

-- 6. Enable Row Level Security (RLS)
ALTER TABLE public.education_profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.scholarship_bookmarks ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.learning_milestones ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.education_quiz_attempts ENABLE ROW LEVEL SECURITY;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_policies
        WHERE schemaname = 'public' AND tablename = 'education_profiles' AND policyname = 'Residents manage own education profile'
    ) THEN
        CREATE POLICY "Residents manage own education profile"
            ON public.education_profiles FOR ALL
            TO authenticated
            USING (auth.uid() = resident_id)
            WITH CHECK (auth.uid() = resident_id);
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM pg_policies
        WHERE schemaname = 'public' AND tablename = 'scholarship_bookmarks' AND policyname = 'Residents manage own scholarship bookmarks'
    ) THEN
        CREATE POLICY "Residents manage own scholarship bookmarks"
            ON public.scholarship_bookmarks FOR ALL
            TO authenticated
            USING (auth.uid() = resident_id)
            WITH CHECK (auth.uid() = resident_id);
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM pg_policies
        WHERE schemaname = 'public' AND tablename = 'learning_milestones' AND policyname = 'Residents manage own learning milestones'
    ) THEN
        CREATE POLICY "Residents manage own learning milestones"
            ON public.learning_milestones FOR ALL
            TO authenticated
            USING (auth.uid() = resident_id)
            WITH CHECK (auth.uid() = resident_id);
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM pg_policies
        WHERE schemaname = 'public' AND tablename = 'education_quiz_attempts' AND policyname = 'Residents manage own quiz attempts'
    ) THEN
        CREATE POLICY "Residents manage own quiz attempts"
            ON public.education_quiz_attempts FOR ALL
            TO authenticated
            USING (auth.uid() = resident_id)
            WITH CHECK (auth.uid() = resident_id);
    END IF;
END $$;

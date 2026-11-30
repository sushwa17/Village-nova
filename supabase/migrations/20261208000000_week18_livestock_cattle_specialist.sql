-- ==============================================================================
-- VillageNova Week 18 Migration: My Livestock (Cattle Specialist)
-- Creates livestock_profiles and livestock_records tables with indexes & RLS
-- ==============================================================================

-- 1. Livestock Profiles Table (Individual Animal Cards & Bharat Pashudhan Ear-Tag)
CREATE TABLE IF NOT EXISTS public.livestock_profiles (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    resident_id UUID NOT NULL REFERENCES public.resident_profiles(id) ON DELETE CASCADE,
    animal_name VARCHAR(120) NOT NULL,
    tag_number VARCHAR(100),
    species VARCHAR(50) NOT NULL DEFAULT 'buffalo', -- buffalo, cow, goat, sheep, ox
    breed VARCHAR(100),
    age_months INTEGER NOT NULL DEFAULT 36,
    weight_kg NUMERIC(6, 2),
    lactation_stage VARCHAR(50) NOT NULL DEFAULT 'milking', -- milking, dry, pregnant, calf, working
    daily_milk_target_liters NUMERIC(5, 2) DEFAULT 0.0,
    health_status VARCHAR(40) NOT NULL DEFAULT 'healthy', -- healthy, watch, treatment
    notes TEXT,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- 2. Livestock Records Table (Milk Yield Logs, Vaccinations, Deworming & Vet Visits)
CREATE TABLE IF NOT EXISTS public.livestock_records (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    livestock_id UUID NOT NULL REFERENCES public.livestock_profiles(id) ON DELETE CASCADE,
    resident_id UUID NOT NULL REFERENCES public.resident_profiles(id) ON DELETE CASCADE,
    record_type VARCHAR(50) NOT NULL, -- milk_yield, vaccination, deworming, vet_visit, feed_log
    title VARCHAR(200) NOT NULL,
    milk_liters NUMERIC(6, 2),
    fat_percentage NUMERIC(4, 2),
    milking_session VARCHAR(20), -- morning, evening, daily_total
    vaccine_code VARCHAR(60),
    vaccine_name VARCHAR(120),
    dose_notes TEXT,
    cost_inr NUMERIC(10, 2) DEFAULT 0.0,
    recorded_at TIMESTAMPTZ DEFAULT NOW(),
    next_due_date DATE,
    status VARCHAR(40) NOT NULL DEFAULT 'completed', -- scheduled, due_soon, completed, overdue
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 3. Performance Indexes
CREATE INDEX IF NOT EXISTS idx_livestock_profiles_resident_species
    ON public.livestock_profiles (resident_id, species);

CREATE INDEX IF NOT EXISTS idx_livestock_records_livestock_type_recorded
    ON public.livestock_records (livestock_id, record_type, recorded_at DESC);

CREATE INDEX IF NOT EXISTS idx_livestock_records_resident_due
    ON public.livestock_records (resident_id, next_due_date);

-- 4. Enable Row Level Security (RLS)
ALTER TABLE public.livestock_profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.livestock_records ENABLE ROW LEVEL SECURITY;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_policies
        WHERE schemaname = 'public' AND tablename = 'livestock_profiles' AND policyname = 'Residents manage own livestock profiles'
    ) THEN
        CREATE POLICY "Residents manage own livestock profiles"
            ON public.livestock_profiles FOR ALL
            TO authenticated
            USING (auth.uid() = resident_id)
            WITH CHECK (auth.uid() = resident_id);
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM pg_policies
        WHERE schemaname = 'public' AND tablename = 'livestock_records' AND policyname = 'Residents manage own livestock records'
    ) THEN
        CREATE POLICY "Residents manage own livestock records"
            ON public.livestock_records FOR ALL
            TO authenticated
            USING (auth.uid() = resident_id)
            WITH CHECK (auth.uid() = resident_id);
    END IF;
END $$;

-- ==============================================================================
-- VillageNova Week 16 Migration: Government Schemes Catalog (25 Central & State
-- Schemes), Deterministic Eligibility Metadata & Document Checklists
-- ==============================================================================

-- 1. Extend schemes and scheme_matches tables with Week 16 metadata & checklist state
ALTER TABLE public.schemes
    ADD COLUMN IF NOT EXISTS category VARCHAR(80) DEFAULT 'agriculture',
    ADD COLUMN IF NOT EXISTS government_level VARCHAR(40) DEFAULT 'central',
    ADD COLUMN IF NOT EXISTS state VARCHAR(80) DEFAULT 'All India',
    ADD COLUMN IF NOT EXISTS benefit_summary VARCHAR(255),
    ADD COLUMN IF NOT EXISTS application_mode VARCHAR(120) DEFAULT 'Online / MeeSeva / RBK';

ALTER TABLE public.scheme_matches
    ADD COLUMN IF NOT EXISTS checked_documents TEXT[] DEFAULT '{}';

-- 2. Performance indexes for fast scheme category, role & resident match queries
CREATE INDEX IF NOT EXISTS idx_schemes_category_level
    ON public.schemes (category, government_level);

CREATE INDEX IF NOT EXISTS idx_scheme_matches_resident_saved
    ON public.scheme_matches (resident_id, is_saved);

-- 3. Row Level Security Policies
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_policies
        WHERE schemaname = 'public' AND tablename = 'schemes' AND policyname = 'Public read schemes'
    ) THEN
        CREATE POLICY "Public read schemes"
            ON public.schemes FOR SELECT USING (TRUE);
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM pg_policies
        WHERE schemaname = 'public' AND tablename = 'scheme_matches' AND policyname = 'Residents manage own scheme matches'
    ) THEN
        CREATE POLICY "Residents manage own scheme matches"
            ON public.scheme_matches FOR ALL
            TO authenticated
            USING (auth.uid() = resident_id)
            WITH CHECK (auth.uid() = resident_id);
    END IF;
END $$;

-- 4. Seed 25 Official Central & Telangana State Rural Schemes
INSERT INTO public.schemes (
    scheme_code, title, department, category, government_level, state,
    benefit_summary, application_mode, description, target_roles,
    eligibility_criteria, required_documents, official_portal_url, deadline
) VALUES
('pm_kisan', 'PM-KISAN Samman Nidhi (17th Installment)', 'Ministry of Agriculture & Farmers Welfare', 'agriculture', 'central', 'All India',
 '₹6,000 / year Direct Benefit Transfer (3 tranches of ₹2,000)', 'PM-KISAN Portal / CSC / MeeSeva',
 'Direct income support of ₹6,000 per year transferred in three equal installments into Aadhaar-seeded bank accounts of landholding farmer families.',
 ARRAY['farmer'], '{"required_roles":["farmer"],"max_land_acres":5.0,"min_land_acres":0.1}'::jsonb,
 ARRAY['Aadhaar Card (e-KYC Completed)', 'Pattadar Passbook / RoR Land Record', 'Aadhaar-Seeded Bank Passbook'], 'https://pmkisan.gov.in', '2027-03-31'),

('rythu_bharosa', 'Telangana Rythu Bharosa Investment Support', 'Department of Agriculture, Govt. of Telangana', 'agriculture', 'state', 'Telangana',
 '₹15,000 / acre / year Kharif & Rabi crop investment grant', 'Rythu Bharosa Kendra (RBK) / Mandal Agriculture Office',
 'Seasonal input investment assistance for Telangana cultivators to purchase quality seeds, fertilizers, and pest management inputs without informal debt.',
 ARRAY['farmer'], '{"required_roles":["farmer"],"min_land_acres":0.1,"states":["Telangana"]}'::jsonb,
 ARRAY['Telangana Pattadar Passbook', 'Aadhaar Card', 'DBT Bank Account Details', 'Crop Sowing Confirmation with AEO'], 'https://rythubharosa.telangana.gov.in', '2027-01-31'),

('pmfby', 'Pradhan Mantri Fasal Bima Yojana (PMFBY Kharif)', 'Ministry of Agriculture & Farmers Welfare', 'agriculture', 'central', 'All India',
 'Full crop yield insurance at 2% Kharif farmer premium (1.5% Rabi)', 'PMFBY Portal / Bank / CSC',
 'Comprehensive crop insurance protecting oilseed, pulse, and cereal farmers against unseasonal rainfall, hailstorms, drought, and post-harvest cyclone losses.',
 ARRAY['farmer'], '{"required_roles":["farmer"],"min_land_acres":0.25}'::jsonb,
 ARRAY['Aadhaar Card', 'Pattadar Passbook / Tenancy Proof', 'Crop Sowing Certificate', 'Bank Account Cancelled Cheque / Passbook'], 'https://pmfby.gov.in', '2027-01-15'),

('kcc', 'Kisan Credit Card (KCC 4% Interest Subvention)', 'Department of Financial Services & NABARD', 'credit', 'central', 'All India',
 'Up to ₹3,00,000 short-term crop credit at 4% effective interest', 'Rural Bank Branch / SBI / Telangana Grameena Bank',
 'Revolving working-capital credit line for seed, fertilizer, irrigation, and post-harvest expenses with 3% prompt-repayment interest subvention.',
 ARRAY['farmer'], '{"required_roles":["farmer"],"min_land_acres":0.2}'::jsonb,
 ARRAY['Aadhaar Card', 'PAN / Voter ID', 'Pattadar Passbook (1B Extract)', 'Passport Photo'], 'https://eseva.csccloud.in/kcc', NULL),

('ts_micro_irrigation', 'Telangana Micro Irrigation Project (Drip & Sprinkler)', 'Telangana State Micro Irrigation Project (TSMIP)', 'irrigation', 'state', 'Telangana',
 '70%–90% capital subsidy on drip & sprinkler irrigation systems', 'TSMIP Online / Mandal Horticulture Officer',
 'Subsidized drip and sprinkler installation conserving borewell groundwater while boosting yield in Soybean, Cotton, Maize, and horticultural crops.',
 ARRAY['farmer'], '{"required_roles":["farmer"],"max_land_acres":12.5,"water_sources":["borewell","well","canal"],"states":["Telangana"]}'::jsonb,
 ARRAY['Pattadar Passbook', 'Aadhaar Card', 'Borewell / Electricity Service Connection Copy', 'Soil & Water Test Report'], 'https://tsmip.telangana.gov.in', '2027-02-28'),

('pm_kusum', 'PM-KUSUM Standalone Solar Pump Subsidy', 'Ministry of New & Renewable Energy (MNRE)', 'irrigation', 'central', 'All India',
 '60% subsidy on 3 HP – 7.5 HP solar agricultural water pumps', 'TGREDCO / PM-KUSUM Portal',
 'Replaces diesel pumps and erratic grid schedules with daytime solar-powered irrigation pumps with 30% Central + 30% State capital grant.',
 ARRAY['farmer'], '{"required_roles":["farmer"],"min_land_acres":1.0,"water_sources":["borewell","well","open_well"]}'::jsonb,
 ARRAY['Aadhaar Card', 'Pattadar Passbook', 'Borewell Ownership Declaration', 'Bank Passbook'], 'https://pmkusum.mnre.gov.in', '2027-03-15'),

('soil_health_card', 'National Soil Health Card & Micronutrient Advisory', 'Ministry of Agriculture & Farmers Welfare', 'agriculture', 'central', 'All India',
 'Free lab testing of 12 soil parameters + crop-wise fertilizer dosage card', 'Mandal Agriculture Office / Soil Testing Lab',
 'Provides GPS-tagged plot soil testing for NPK, organic carbon, pH, zinc, boron, and sulphur with customized fertilizer savings recommendations.',
 ARRAY['farmer'], '{"required_roles":["farmer"],"min_land_acres":0.1}'::jsonb,
 ARRAY['Aadhaar Card', 'Survey Number / Passbook Copy', 'Mobile Number for SMS Card'], 'https://soilhealth.dac.gov.in', NULL),

('nmeo_oilseeds', 'National Mission on Edible Oils – Oilseeds (Soybean Seed Grant)', 'Ministry of Agriculture & Farmers Welfare', 'agriculture', 'central', 'All India',
 '50% subsidy on certified JS-335 / high-yielding oilseed minikits & Rhizobium', 'Mandal Agriculture Officer / RBK Seed Counter',
 'Supports oilseed farmers cultivating Soybean, Groundnut, and Sunflower with subsidized breeder/certified seed kits, bio-fertilizers, and block demonstrations.',
 ARRAY['farmer'], '{"required_roles":["farmer"],"eligible_crops":["Soybean","Groundnut","Sunflower","Mustard"]}'::jsonb,
 ARRAY['Aadhaar Card', 'Pattadar Passbook', 'Mobile OTP Registration at RBK'], 'https://nfsm.gov.in', '2027-02-10'),

('smam_machinery', 'Sub-Mission on Agricultural Mechanization (SMAM)', 'Ministry of Agriculture & Farmers Welfare', 'agriculture', 'central', 'All India',
 '40%–50% subsidy on rotavators, seed-cum-fertilizer drills & power weeders', 'agrimachinery.nic.in / District Agriculture Officer',
 'Financial grant for individual small/marginal farmers and Custom Hiring Centres (CHCs) to purchase modern tillage, sowing, and spraying machinery.',
 ARRAY['farmer'], '{"required_roles":["farmer"],"min_land_acres":1.0,"requires_income_or_category_proof":true}'::jsonb,
 ARRAY['Aadhaar Card', 'Pattadar Passbook', 'Authorized Dealer Quotation', 'Caste Certificate (for 50% SC/ST/Small Farmer slab)', 'Bank Passbook'], 'https://agrimachinery.nic.in', '2027-03-20'),

('rythu_bima', 'Telangana Rythu Bima Farmers Group Life Insurance', 'Department of Agriculture, Govt. of Telangana', 'welfare', 'state', 'Telangana',
 '₹5,00,000 zero-premium life insurance cover for enrolled farmers (18–59 yrs)', 'Agricultural Extension Officer (AEO)',
 '100% state-funded LIC group life insurance providing ₹5 lakh immediate family financial security within 10 days of claim intimation.',
 ARRAY['farmer'], '{"required_roles":["farmer"],"min_land_acres":0.1,"states":["Telangana"]}'::jsonb,
 ARRAY['Pattadar Passbook', 'Farmer Aadhaar Card (Age 18–59)', 'Nominee Aadhaar Card'], 'https://rythubima.telangana.gov.in', NULL),

('enam_trade', 'e-NAM Digital Mandi Assaying & Transport Incentive', 'Small Farmers Agribusiness Consortium (SFAC)', 'agriculture', 'central', 'All India',
 'Free FPO/farmer quality assaying + direct e-payment from regional buyers', 'Vikarabad / Tandur APMC e-NAM Gate Counter',
 'Enables transparent electronic bidding across APMC mandis with moisture/oil quality testing certificates and same-day RTGS settlement.',
 ARRAY['farmer'], '{"required_roles":["farmer"],"min_land_acres":0.1}'::jsonb,
 ARRAY['Aadhaar Card', 'Bank Account IFSC & Passbook', 'Mobile Number Registered at APMC Gate'], 'https://enam.gov.in', NULL),

('pkvy_organic', 'Paramparagat Krishi Vikas Yojana (PKVY Organic Farming)', 'Ministry of Agriculture & Farmers Welfare', 'agriculture', 'central', 'All India',
 '₹31,500 / hectare over 3 years for organic inputs, vermicompost & PGS certification', 'District Agriculture Office / Organic Cluster FPO',
 'Cluster-based financial support for farmers transitioning to chemical-free bio-inputs, neem botanicals, and certified organic market branding.',
 ARRAY['farmer'], '{"required_roles":["farmer"],"max_land_acres":5.0,"requires_income_or_category_proof":true}'::jsonb,
 ARRAY['Aadhaar Card', 'Pattadar Passbook', 'Cluster Enrollment Consent Form', 'Bank Passbook'], 'https://pgsindia-ncof.gov.in', '2027-03-31'),

('nlm_livestock', 'National Livestock Mission (Fodder, Sheep/Goat & Poultry Grant)', 'Department of Animal Husbandry & Dairying', 'livestock', 'central', 'All India',
 '50% capital subsidy on rural sheep/goat breeding, poultry & fodder baling units', 'nlm.udyamimitra.in / Mandal Veterinary Hospital',
 'Entrepreneurship and rural livelihood subsidy for establishing small ruminant units, backyard poultry hatcheries, and silage fodder blocks.',
 ARRAY['cattle_owner', 'farmer'], '{"required_roles":["cattle_owner"]}'::jsonb,
 ARRAY['Aadhaar Card', 'Bank Loan Sanction / Self-Financing Proof', 'Land / Shed Availability Proof', 'Veterinary Training Certificate'], 'https://nlm.udyamimitra.in', '2027-03-10'),

('nadcp_vaccination', 'National Animal Disease Control Programme (Free FMD & Brucellosis)', 'Department of Animal Husbandry & Dairying', 'livestock', 'central', 'All India',
 '100% free doorstep ear-tagging & FMD / Brucellosis cattle vaccination', 'Village Veterinary Assistant / 1962 Mobile Vet Unit',
 'Protects cows, buffaloes, sheep, and goats against Foot & Mouth Disease and Brucellosis with Bharat Pashudhan digital health cards.',
 ARRAY['cattle_owner', 'farmer'], '{"required_roles":["cattle_owner","farmer"]}'::jsonb,
 ARRAY['Owner Aadhaar Card', 'Mobile Number for Bharat Pashudhan Animal UID'], 'https://dahd.nic.in', NULL),

('pashu_kisan_credit', 'Pashu Kisan Credit Card (Dairy & Livestock Working Capital)', 'Department of Animal Husbandry & NABARD', 'livestock', 'central', 'All India',
 'Up to ₹1,60,000 collateral-free working capital loan at 4% subvented interest', 'Lead Bank / Telangana Grameena Bank / Veterinary Doctor',
 'Provides low-interest credit per cow/buffalo/sheep unit to cover concentrate feed, mineral mixtures, veterinary care, and water troughs.',
 ARRAY['cattle_owner'], '{"required_roles":["cattle_owner"]}'::jsonb,
 ARRAY['Aadhaar Card', 'Ear-Tagged Animal Health Certificate', 'Bank Passbook', 'Passport Photo'], 'https://dahd.nic.in', NULL),

('ts_dairy_subsidy', 'Telangana Vijaya Dairy Milch Cattle & Chilling Incentive', 'Telangana Dairy Development Cooperative Federation', 'livestock', 'state', 'Telangana',
 '₹4 / liter milk pouring bonus + 50% subsidized cattle insurance', 'Village Milk Producers Cooperative Society',
 'Cash incentive per liter supplied to cooperative collection centers alongside subsidized milch animal mortality insurance.',
 ARRAY['cattle_owner'], '{"required_roles":["cattle_owner"],"states":["Telangana"]}'::jsonb,
 ARRAY['Aadhaar Card', 'Milk Cooperative Pourer ID', 'Bank Passbook', 'Veterinary Ear-Tag Certificate'], 'https://tgddcf.telangana.gov.in', '2027-02-28'),

('nsp_pre_matric', 'National Scholarship Portal (NSP) Pre-Matric Scholarship', 'Ministry of Social Justice / Minority / Tribal Affairs', 'education', 'central', 'All India',
 '₹3,500 – ₹6,000 annual school scholarship + book & hostel allowance', 'scholarships.gov.in (NSP OTR)',
 'Supports Class 9 and Class 10 rural students from eligible income brackets to prevent secondary school drop-outs.',
 ARRAY['student'], '{"required_roles":["student"],"max_annual_income_inr":250000,"requires_income_or_category_proof":true}'::jsonb,
 ARRAY['Student Aadhaar Card (OTR Biometric)', 'School Bonafide Certificate', 'MeeSeva Income & Caste Certificate', 'Student Bank Passbook'], 'https://scholarships.gov.in', '2027-01-31'),

('nsp_post_matric', 'NSP Post-Matric & Central Sector College Scholarship', 'Ministry of Education, Govt. of India', 'education', 'central', 'All India',
 '₹12,000 – ₹20,000 / year merit-cum-means college & degree stipend', 'scholarships.gov.in',
 'Financial assistance for Intermediate, Polytechnic, B.Sc. Agriculture, Engineering, and Degree students from rural households.',
 ARRAY['student'], '{"required_roles":["student"],"max_annual_income_inr":450000}'::jsonb,
 ARRAY['Student Aadhaar Card', '10th / Inter Marks Memo', 'College Bonafide Certificate', 'Parental Income Certificate', 'Aadhaar-Linked Bank Account'], 'https://scholarships.gov.in', '2027-01-31'),

('ts_epass', 'Telangana ePASS Post-Matric Tuition Fee Reimbursement (RTF & MTF)', 'Welfare Departments, Govt. of Telangana', 'education', 'state', 'Telangana',
 '100% college tuition reimbursement + monthly mess & maintenance charges', 'telanganaepass.cgg.gov.in / MeeSeva',
 'Covers full tuition fees and hostel maintenance allowances for eligible SC, ST, BC, EBC, and Minority students in Telangana institutions.',
 ARRAY['student'], '{"required_roles":["student"],"states":["Telangana"],"max_annual_income_inr":200000}'::jsonb,
 ARRAY['Student Aadhaar Card', 'MeeSeva Income Certificate', 'Caste / EWS Certificate', 'SSC Memo & CET Allotment Order', 'College Bonafide'], 'https://telanganaepass.cgg.gov.in', '2027-02-15'),

('pm_yasasvi', 'PM-YASASVI Top Class School & Higher Education Scholarship', 'Ministry of Social Justice & Empowerment', 'education', 'central', 'All India',
 'Up to ₹75,000 – ₹1,25,000 / year covering tuition, hostel & books', 'scholarships.gov.in',
 'Supports meritorious OBC, EBC, and DNT rural students studying in notified Class 9–12 schools and premier colleges.',
 ARRAY['student'], '{"required_roles":["student"],"max_annual_income_inr":250000,"requires_income_or_category_proof":true}'::jsonb,
 ARRAY['Student Aadhaar Card', 'OBC / EBC / DNT Certificate', 'Family Income Certificate (<= ₹2.5L)', 'Previous Exam Marksheet'], 'https://scholarships.gov.in', '2027-02-05'),

('stree_nidhi_shg', 'Telangana Stree Nidhi Women SHG Instant Micro-Credit', 'SERP & Stree Nidhi Credit Cooperative, Telangana', 'livelihood', 'state', 'Telangana',
 '₹25,000 – ₹1,00,000 digital micro-enterprise credit within 48 hours', 'Village Organization (VO) / SERP Bookkeeper',
 'Mobile-sanctioned low-interest livelihood credit for rural Self-Help Group women launching dairy, tailoring,kirana, or food processing units.',
 ARRAY['shg_livelihood', 'job_seeker'], '{"required_roles":["shg_livelihood"],"states":["Telangana"]}'::jsonb,
 ARRAY['Aadhaar Card', 'Active SHG Membership ID (SERP)', 'SHG Resolution Copy', 'Bank Passbook'], 'https://streenidhi.telangana.gov.in', NULL),

('lakhpati_didi', 'DAY-NRLM Lakhpati Didi Rural Enterprise & Drone Didi Grant', 'Ministry of Rural Development', 'livelihood', 'central', 'All India',
 'Seed capital + skill training & agricultural drone rental livelihood support', 'Mandal Mahila Samakhya / DRDA',
 'Empowers rural SHG women to achieve >₹1,00,000 sustainable annual household income via agri-input shops, drone spraying services, and grading units.',
 ARRAY['shg_livelihood', 'farmer'], '{"required_roles":["shg_livelihood"]}'::jsonb,
 ARRAY['Aadhaar Card', 'SHG Passbook & Member Code', 'Bank Account Passbook'], 'https://nrlm.gov.in', '2027-03-31'),

('pm_vishwakarma', 'PM Vishwakarma Rural Artisan Toolkit & Enterprise Loan', 'Ministry of Micro, Small & Medium Enterprises (MSME)', 'livelihood', 'central', 'All India',
 '₹15,000 e-voucher toolkit grant + ₹1L–₹2L loan at 5% concessional interest', 'pmvishwakarma.gov.in / CSC Centre',
 'Supports 18 traditional rural trades (blacksmiths, carpenters, masons, tailors, basket makers) with paid skill training (₹500/day stipend) and modern toolkits.',
 ARRAY['shg_livelihood', 'job_seeker'], '{"required_roles":["shg_livelihood","job_seeker"],"requires_income_or_category_proof":true}'::jsonb,
 ARRAY['Aadhaar Card', 'Mobile Linked to Aadhaar', 'Active Bank Account', 'Gram Panchayat Trade Verification'], 'https://pmvishwakarma.gov.in', '2027-03-31'),

('mgnregs_work', 'MGNREGS 100-Day Wage Guarantee & On-Farm Pond / Bunding Works', 'Ministry of Rural Development', 'livelihood', 'central', 'All India',
 '100 days guaranteed wage work (₹300/day) + free farm pond / land leveling for small farmers', 'Gram Panchayat Rozgar Sevak / Field Assistant',
 'Provides statutory rural wage employment and funds individual farm ponds, horticulture pits, and cattle sheds on lands of small and marginal farmers.',
 ARRAY['farmer', 'job_seeker', 'shg_livelihood'], '{"required_roles":["farmer","job_seeker","shg_livelihood"],"max_land_acres":5.0}'::jsonb,
 ARRAY['MGNREGS Job Card', 'Aadhaar Card', 'Post Office / Bank DBT Account', 'Pattadar Passbook (for on-farm works)'], 'https://nrega.nic.in', NULL),

('aarogyasri_ayushman', 'Ayushman Bharat PM-JAY & Telangana Rajiv Aarogyasri Health Cover', 'Ministry of Health & Telangana Health Dept', 'welfare', 'state', 'Telangana',
 'Up to ₹10,00,000 / year cashless tertiary hospital surgery & treatment cover', 'PHC Aarogyamitra / MeeSeva / Ayushman App',
 'Universal cashless hospitalization coverage across empanelled government and private network hospitals for rural families holding Food Security / Ration cards.',
 ARRAY['farmer', 'cattle_owner', 'student', 'shg_livelihood', 'job_seeker'], '{"states":["Telangana","All India"],"requires_income_or_category_proof":true}'::jsonb,
 ARRAY['Aadhaar Card of Family Members', 'Telangana Food Security (Ration) Card'], 'https://aarogyasri.telangana.gov.in', NULL)
ON CONFLICT (scheme_code) DO UPDATE SET
    title = EXCLUDED.title,
    department = EXCLUDED.department,
    category = EXCLUDED.category,
    government_level = EXCLUDED.government_level,
    state = EXCLUDED.state,
    benefit_summary = EXCLUDED.benefit_summary,
    application_mode = EXCLUDED.application_mode,
    description = EXCLUDED.description,
    target_roles = EXCLUDED.target_roles,
    eligibility_criteria = EXCLUDED.eligibility_criteria,
    required_documents = EXCLUDED.required_documents,
    official_portal_url = EXCLUDED.official_portal_url,
    deadline = EXCLUDED.deadline;

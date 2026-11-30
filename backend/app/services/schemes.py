"""
VillageNova Week 16 Government Schemes Catalog & Deterministic Eligibility Engine.

Combines a curated 25-scheme Central & Telangana State registry with a deterministic
Pydantic rule evaluator (checking resident roles, land ceiling, crop, irrigation source,
state residency, and income/category proof requirements) so scheme qualification is never
hallucinated. Also tracks resident bookmarks ("Saved") and per-scheme document checklists.
"""

from datetime import date
from typing import Any, Dict, List, Optional, Set, Tuple

from app.schemas.scheme import (
    RecommendedSchemesOut,
    ResidentEligibilityInput,
    SchemeChecklistResponseOut,
    SchemeEligibilityRules,
    SchemeEvaluatedOut,
    SchemeSaveResponseOut,
)

# Authoritative 25 Central & Telangana State Rural Schemes Catalog
SCHEMES_CATALOG: List[Dict[str, Any]] = [
    {
        "scheme_code": "pm_kisan",
        "title": "PM-KISAN Samman Nidhi (17th Installment)",
        "department": "Ministry of Agriculture & Farmers Welfare",
        "category": "agriculture",
        "government_level": "central",
        "state": "All India",
        "benefit_summary": "₹6,000 / year Direct Benefit Transfer (₹2,000 every 4 months)",
        "estimated_annual_value_inr": 6000,
        "application_mode": "PM-KISAN Portal / MeeSeva / CSC",
        "description": "Direct income support of ₹6,000 per year transferred in three equal installments into Aadhaar-seeded bank accounts of small and marginal landholding farmer families.",
        "target_roles": ["farmer"],
        "eligibility_criteria": {
            "required_roles": ["farmer"],
            "max_land_acres": 5.0,
            "min_land_acres": 0.1,
        },
        "required_documents": [
            "Aadhaar Card (e-KYC Completed)",
            "Pattadar Passbook / RoR Land Record",
            "Aadhaar-Seeded Bank Passbook",
        ],
        "official_portal_url": "https://pmkisan.gov.in",
        "deadline": date(2027, 3, 31),
        "deadline_label": "31 Mar 2027",
    },
    {
        "scheme_code": "rythu_bharosa",
        "title": "Telangana Rythu Bharosa Investment Support",
        "department": "Department of Agriculture, Govt. of Telangana",
        "category": "agriculture",
        "government_level": "state",
        "state": "Telangana",
        "benefit_summary": "₹15,000 / acre / year seasonal crop input grant",
        "estimated_annual_value_inr": 37500,
        "application_mode": "Rythu Bharosa Kendra (RBK) / Mandal Agriculture Officer",
        "description": "Seasonal farm investment assistance for Telangana cultivators to purchase quality seeds, fertilizers, and pest management inputs ahead of Kharif and Rabi sowing.",
        "target_roles": ["farmer"],
        "eligibility_criteria": {
            "required_roles": ["farmer"],
            "min_land_acres": 0.1,
            "states": ["Telangana"],
        },
        "required_documents": [
            "Telangana Pattadar Passbook",
            "Aadhaar Card",
            "DBT Bank Account Details",
            "Crop Sowing Confirmation with AEO",
        ],
        "official_portal_url": "https://rythubharosa.telangana.gov.in",
        "deadline": date(2027, 1, 31),
        "deadline_label": "31 Jan 2027",
    },
    {
        "scheme_code": "pmfby",
        "title": "Pradhan Mantri Fasal Bima Yojana (PMFBY Kharif)",
        "department": "Ministry of Agriculture & Farmers Welfare",
        "category": "agriculture",
        "government_level": "central",
        "state": "All India",
        "benefit_summary": "Full crop yield loss cover at just 2% Kharif farmer premium",
        "estimated_annual_value_inr": 25000,
        "application_mode": "PMFBY Portal / Bank Branch / CSC",
        "description": "Comprehensive yield insurance protecting oilseed, pulse, cotton, and cereal farmers against unseasonal rainfall, hailstorms, dry spells, and post-harvest storm losses.",
        "target_roles": ["farmer"],
        "eligibility_criteria": {
            "required_roles": ["farmer"],
            "min_land_acres": 0.25,
        },
        "required_documents": [
            "Aadhaar Card",
            "Pattadar Passbook / Tenancy Proof",
            "Crop Sowing Certificate",
            "Bank Passbook / Cancelled Cheque",
        ],
        "official_portal_url": "https://pmfby.gov.in",
        "deadline": date(2027, 1, 15),
        "deadline_label": "15 Jan 2027",
    },
    {
        "scheme_code": "kcc",
        "title": "Kisan Credit Card (KCC 4% Interest Subvention)",
        "department": "Department of Financial Services & NABARD",
        "category": "credit",
        "government_level": "central",
        "state": "All India",
        "benefit_summary": "Up to ₹3,00,000 revolving crop loan at 4% effective interest",
        "estimated_annual_value_inr": 9000,
        "application_mode": "Rural Bank Branch / SBI / Telangana Grameena Bank",
        "description": "Flexible working-capital credit limit for seed, fertilizer, irrigation, and post-harvest storage with 3% interest subvention for timely repayment.",
        "target_roles": ["farmer"],
        "eligibility_criteria": {
            "required_roles": ["farmer"],
            "min_land_acres": 0.2,
        },
        "required_documents": [
            "Aadhaar Card",
            "PAN / Voter ID",
            "Pattadar Passbook (1B Extract)",
            "Passport Photo",
        ],
        "official_portal_url": "https://eseva.csccloud.in/kcc",
        "deadline": None,
        "deadline_label": "Open Year-Round",
    },
    {
        "scheme_code": "ts_micro_irrigation",
        "title": "Telangana Micro Irrigation Project (Drip & Sprinkler)",
        "department": "Telangana State Micro Irrigation Project (TSMIP)",
        "category": "irrigation",
        "government_level": "state",
        "state": "Telangana",
        "benefit_summary": "70%–90% capital subsidy on drip & sprinkler irrigation kits",
        "estimated_annual_value_inr": 45000,
        "application_mode": "TSMIP Portal / Mandal Horticulture Officer",
        "description": "Subsidized drip and mini-sprinkler equipment conserving borewell water while increasing Soybean, Cotton, Maize, and vegetable productivity.",
        "target_roles": ["farmer"],
        "eligibility_criteria": {
            "required_roles": ["farmer"],
            "max_land_acres": 12.5,
            "water_sources": ["borewell", "well", "canal"],
            "states": ["Telangana"],
        },
        "required_documents": [
            "Pattadar Passbook",
            "Aadhaar Card",
            "Borewell / Electricity Service Connection Copy",
            "Soil & Water Test Report",
        ],
        "official_portal_url": "https://tsmip.telangana.gov.in",
        "deadline": date(2027, 2, 28),
        "deadline_label": "28 Feb 2027",
    },
    {
        "scheme_code": "pm_kusum",
        "title": "PM-KUSUM Standalone Solar Pump Subsidy",
        "department": "Ministry of New & Renewable Energy (MNRE)",
        "category": "irrigation",
        "government_level": "central",
        "state": "All India",
        "benefit_summary": "60% subsidy on 3 HP – 7.5 HP solar agricultural water pumps",
        "estimated_annual_value_inr": 55000,
        "application_mode": "TGREDCO / PM-KUSUM Portal",
        "description": "Provides 30% Central + 30% State capital subsidy for standalone solar irrigation pumps, eliminating daytime grid-schedule dependence.",
        "target_roles": ["farmer"],
        "eligibility_criteria": {
            "required_roles": ["farmer"],
            "min_land_acres": 1.0,
            "water_sources": ["borewell", "well", "open_well"],
        },
        "required_documents": [
            "Aadhaar Card",
            "Pattadar Passbook",
            "Borewell Ownership Declaration",
            "Bank Passbook",
        ],
        "official_portal_url": "https://pmkusum.mnre.gov.in",
        "deadline": date(2027, 3, 15),
        "deadline_label": "15 Mar 2027",
    },
    {
        "scheme_code": "soil_health_card",
        "title": "National Soil Health Card & Micronutrient Advisory",
        "department": "Ministry of Agriculture & Farmers Welfare",
        "category": "agriculture",
        "government_level": "central",
        "state": "All India",
        "benefit_summary": "Free 12-parameter soil lab test + plot fertilizer dosage card",
        "estimated_annual_value_inr": 2500,
        "application_mode": "Mandal Agriculture Office / Soil Testing Lab",
        "description": "Free laboratory testing of NPK, organic carbon, pH, sulphur, zinc, and boron with crop-specific balanced fertilizer recommendations.",
        "target_roles": ["farmer"],
        "eligibility_criteria": {
            "required_roles": ["farmer"],
            "min_land_acres": 0.1,
        },
        "required_documents": [
            "Aadhaar Card",
            "Survey Number / Passbook Copy",
            "Mobile Number for SMS Card",
        ],
        "official_portal_url": "https://soilhealth.dac.gov.in",
        "deadline": None,
        "deadline_label": "Open Pre-Sowing",
    },
    {
        "scheme_code": "nmeo_oilseeds",
        "title": "National Mission on Edible Oils – Oilseeds (Soybean Seed Grant)",
        "department": "Ministry of Agriculture & Farmers Welfare",
        "category": "agriculture",
        "government_level": "central",
        "state": "All India",
        "benefit_summary": "50% subsidy on certified JS-335 Soybean seeds & bio-inoculants",
        "estimated_annual_value_inr": 4000,
        "application_mode": "Mandal Agriculture Officer / RBK Seed Counter",
        "description": "Supports oilseed growers cultivating Soybean, Groundnut, and Sunflower with subsidized certified seeds, Rhizobium/Trichoderma kits, and IPM traps.",
        "target_roles": ["farmer"],
        "eligibility_criteria": {
            "required_roles": ["farmer"],
            "eligible_crops": ["Soybean", "Groundnut", "Sunflower", "Mustard"],
        },
        "required_documents": [
            "Aadhaar Card",
            "Pattadar Passbook",
            "Mobile OTP Registration at RBK",
        ],
        "official_portal_url": "https://nfsm.gov.in",
        "deadline": date(2027, 2, 10),
        "deadline_label": "10 Feb 2027",
    },
    {
        "scheme_code": "smam_machinery",
        "title": "Sub-Mission on Agricultural Mechanization (SMAM)",
        "department": "Ministry of Agriculture & Farmers Welfare",
        "category": "agriculture",
        "government_level": "central",
        "state": "All India",
        "benefit_summary": "40%–50% subsidy on rotavators, seed drills & battery sprayers",
        "estimated_annual_value_inr": 20000,
        "application_mode": "agrimachinery.nic.in / District Agriculture Officer",
        "description": "Capital grant for small/marginal farmers to procure labor-saving tillage, inter-cultivation weeding, and precision spraying implements.",
        "target_roles": ["farmer"],
        "eligibility_criteria": {
            "required_roles": ["farmer"],
            "min_land_acres": 1.0,
            "requires_income_or_category_proof": True,
        },
        "required_documents": [
            "Aadhaar Card",
            "Pattadar Passbook",
            "Authorized Dealer Quotation",
            "Caste / Small Farmer Certificate (for 50% slab)",
            "Bank Passbook",
        ],
        "official_portal_url": "https://agrimachinery.nic.in",
        "deadline": date(2027, 3, 20),
        "deadline_label": "20 Mar 2027",
    },
    {
        "scheme_code": "rythu_bima",
        "title": "Telangana Rythu Bima Farmers Group Life Insurance",
        "department": "Department of Agriculture, Govt. of Telangana",
        "category": "welfare",
        "government_level": "state",
        "state": "Telangana",
        "benefit_summary": "₹5,00,000 zero-premium LIC life insurance cover for farmers",
        "estimated_annual_value_inr": 5000,
        "application_mode": "Agricultural Extension Officer (AEO)",
        "description": "100% state-paid group life insurance providing ₹5 lakh immediate financial protection to the nominee family of enrolled Telangana pattadar farmers aged 18–59.",
        "target_roles": ["farmer"],
        "eligibility_criteria": {
            "required_roles": ["farmer"],
            "min_land_acres": 0.1,
            "states": ["Telangana"],
        },
        "required_documents": [
            "Pattadar Passbook",
            "Farmer Aadhaar Card (Age 18–59)",
            "Nominee Aadhaar Card",
        ],
        "official_portal_url": "https://rythubima.telangana.gov.in",
        "deadline": None,
        "deadline_label": "Annual Renewal Open",
    },
    {
        "scheme_code": "enam_trade",
        "title": "e-NAM Digital Mandi Assaying & Direct Trade Incentive",
        "department": "Small Farmers Agribusiness Consortium (SFAC)",
        "category": "agriculture",
        "government_level": "central",
        "state": "All India",
        "benefit_summary": "Free mandi lot quality assaying + direct e-auction RTGS payout",
        "estimated_annual_value_inr": 3000,
        "application_mode": "Vikarabad / Tandur APMC e-NAM Gate Counter",
        "description": "Electronic national market access giving farmers moisture/oil grading certificates, competitive multi-buyer bidding, and zero-delay bank settlement.",
        "target_roles": ["farmer"],
        "eligibility_criteria": {
            "required_roles": ["farmer"],
            "min_land_acres": 0.1,
        },
        "required_documents": [
            "Aadhaar Card",
            "Bank Account IFSC & Passbook",
            "Mobile Number Registered at APMC Gate",
        ],
        "official_portal_url": "https://enam.gov.in",
        "deadline": None,
        "deadline_label": "Open Harvest Season",
    },
    {
        "scheme_code": "pkvy_organic",
        "title": "Paramparagat Krishi Vikas Yojana (PKVY Organic Farming)",
        "department": "Ministry of Agriculture & Farmers Welfare",
        "category": "agriculture",
        "government_level": "central",
        "state": "All India",
        "benefit_summary": "₹31,500 / hectare DBT for organic bio-inputs & PGS certification",
        "estimated_annual_value_inr": 12000,
        "application_mode": "District Agriculture Office / Organic Cluster FPO",
        "description": "Supports small farmers adopting chemical-free botanicals, vermicompost, and Participatory Guarantee System (PGS) organic certification.",
        "target_roles": ["farmer"],
        "eligibility_criteria": {
            "required_roles": ["farmer"],
            "max_land_acres": 5.0,
            "requires_income_or_category_proof": True,
        },
        "required_documents": [
            "Aadhaar Card",
            "Pattadar Passbook",
            "Organic Cluster Enrollment Form",
            "Bank Passbook",
        ],
        "official_portal_url": "https://pgsindia-ncof.gov.in",
        "deadline": date(2027, 3, 31),
        "deadline_label": "31 Mar 2027",
    },
    {
        "scheme_code": "nlm_livestock",
        "title": "National Livestock Mission (Fodder, Sheep/Goat & Poultry Grant)",
        "department": "Department of Animal Husbandry & Dairying",
        "category": "livestock",
        "government_level": "central",
        "state": "All India",
        "benefit_summary": "50% capital subsidy on rural sheep/goat, poultry & fodder units",
        "estimated_annual_value_inr": 50000,
        "application_mode": "nlm.udyamimitra.in / Mandal Veterinary Hospital",
        "description": "Entrepreneurship capital grant supporting rural livestock keepers establishing breeding units, backyard poultry hatcheries, and fodder silage blocks.",
        "target_roles": ["cattle_owner", "farmer"],
        "eligibility_criteria": {
            "required_roles": ["cattle_owner"],
        },
        "required_documents": [
            "Aadhaar Card",
            "Bank Loan Sanction / Self-Financing Proof",
            "Land / Shed Availability Proof",
            "Veterinary Training Certificate",
        ],
        "official_portal_url": "https://nlm.udyamimitra.in",
        "deadline": date(2027, 3, 10),
        "deadline_label": "10 Mar 2027",
    },
    {
        "scheme_code": "nadcp_vaccination",
        "title": "National Animal Disease Control Programme (Free FMD & Brucellosis)",
        "department": "Department of Animal Husbandry & Dairying",
        "category": "livestock",
        "government_level": "central",
        "state": "All India",
        "benefit_summary": "100% free doorstep ear-tagging & FMD / Brucellosis vaccination",
        "estimated_annual_value_inr": 2000,
        "application_mode": "Village Veterinary Assistant / 1962 Mobile Vet Unit",
        "description": "Provides free biannual Foot & Mouth Disease and Brucellosis immunization with Bharat Pashudhan digital animal health cards.",
        "target_roles": ["cattle_owner", "farmer"],
        "eligibility_criteria": {
            "required_roles": ["cattle_owner", "farmer"],
            "requires_income_or_category_proof": True,
        },
        "required_documents": [
            "Owner Aadhaar Card",
            "Mobile Number for Bharat Pashudhan Animal UID",
        ],
        "official_portal_url": "https://dahd.nic.in",
        "deadline": None,
        "deadline_label": "Active Camp Window",
    },
    {
        "scheme_code": "pashu_kisan_credit",
        "title": "Pashu Kisan Credit Card (Dairy & Livestock Working Capital)",
        "department": "Department of Animal Husbandry & NABARD",
        "category": "livestock",
        "government_level": "central",
        "state": "All India",
        "benefit_summary": "Up to ₹1,60,000 collateral-free dairy credit at 4% interest",
        "estimated_annual_value_inr": 6500,
        "application_mode": "Telangana Grameena Bank / Veterinary Officer",
        "description": "Revolving low-interest working capital per cow, buffalo, or sheep unit to purchase green fodder, mineral mixtures, and veterinary care.",
        "target_roles": ["cattle_owner"],
        "eligibility_criteria": {
            "required_roles": ["cattle_owner"],
        },
        "required_documents": [
            "Aadhaar Card",
            "Ear-Tagged Animal Health Certificate",
            "Bank Passbook",
            "Passport Photo",
        ],
        "official_portal_url": "https://dahd.nic.in",
        "deadline": None,
        "deadline_label": "Open Year-Round",
    },
    {
        "scheme_code": "ts_dairy_subsidy",
        "title": "Telangana Vijaya Dairy Milch Cattle & Milk Bonus Scheme",
        "department": "Telangana Dairy Development Cooperative Federation",
        "category": "livestock",
        "government_level": "state",
        "state": "Telangana",
        "benefit_summary": "₹4 / liter milk pouring incentive + 50% cattle insurance grant",
        "estimated_annual_value_inr": 14000,
        "application_mode": "Village Milk Producers Cooperative Society",
        "description": "Direct per-liter cash bonus paid to dairy farmers supplying cooperative chilling centers plus subsidized livestock mortality insurance.",
        "target_roles": ["cattle_owner"],
        "eligibility_criteria": {
            "required_roles": ["cattle_owner"],
            "states": ["Telangana"],
        },
        "required_documents": [
            "Aadhaar Card",
            "Milk Cooperative Pourer ID",
            "Bank Passbook",
            "Veterinary Ear-Tag Certificate",
        ],
        "official_portal_url": "https://tgddcf.telangana.gov.in",
        "deadline": date(2027, 2, 28),
        "deadline_label": "28 Feb 2027",
    },
    {
        "scheme_code": "nsp_pre_matric",
        "title": "National Scholarship Portal (NSP) Pre-Matric Scholarship",
        "department": "Ministry of Social Justice / Minority / Tribal Affairs",
        "category": "education",
        "government_level": "central",
        "state": "All India",
        "benefit_summary": "₹3,500 – ₹6,000 annual school stipend + book allowance",
        "estimated_annual_value_inr": 5000,
        "application_mode": "scholarships.gov.in (NSP OTR)",
        "description": "Annual financial scholarship for Class 9 and Class 10 students from rural households to support secondary school completion.",
        "target_roles": ["student"],
        "eligibility_criteria": {
            "required_roles": ["student"],
            "max_annual_income_inr": 250000,
            "requires_income_or_category_proof": True,
        },
        "required_documents": [
            "Student Aadhaar Card (OTR Biometric)",
            "School Bonafide Certificate",
            "MeeSeva Income & Caste Certificate",
            "Student Bank Passbook",
        ],
        "official_portal_url": "https://scholarships.gov.in",
        "deadline": date(2027, 1, 31),
        "deadline_label": "31 Jan 2027",
    },
    {
        "scheme_code": "nsp_post_matric",
        "title": "NSP Post-Matric & Central Sector College Scholarship",
        "department": "Ministry of Education, Govt. of India",
        "category": "education",
        "government_level": "central",
        "state": "All India",
        "benefit_summary": "₹12,000 – ₹20,000 / year Intermediate & Degree merit stipend",
        "estimated_annual_value_inr": 15000,
        "application_mode": "scholarships.gov.in",
        "description": "Supports rural students pursuing Intermediate, Polytechnic, B.Sc. Agriculture, Engineering, Nursing, and undergraduate degrees.",
        "target_roles": ["student"],
        "eligibility_criteria": {
            "required_roles": ["student"],
            "max_annual_income_inr": 450000,
        },
        "required_documents": [
            "Student Aadhaar Card",
            "10th / Inter Marks Memo",
            "College Bonafide Certificate",
            "Parental Income Certificate",
            "Aadhaar-Linked Bank Account",
        ],
        "official_portal_url": "https://scholarships.gov.in",
        "deadline": date(2027, 1, 31),
        "deadline_label": "31 Jan 2027",
    },
    {
        "scheme_code": "ts_epass",
        "title": "Telangana ePASS Post-Matric Tuition Fee Reimbursement (RTF & MTF)",
        "department": "Welfare Departments, Govt. of Telangana",
        "category": "education",
        "government_level": "state",
        "state": "Telangana",
        "benefit_summary": "100% college tuition reimbursement + monthly mess allowance",
        "estimated_annual_value_inr": 35000,
        "application_mode": "telanganaepass.cgg.gov.in / MeeSeva",
        "description": "Reimburses full institutional tuition fees and hostel maintenance charges for eligible Telangana students in post-matric courses.",
        "target_roles": ["student"],
        "eligibility_criteria": {
            "required_roles": ["student"],
            "states": ["Telangana"],
            "max_annual_income_inr": 200000,
        },
        "required_documents": [
            "Student Aadhaar Card",
            "MeeSeva Income Certificate",
            "Caste / EWS Certificate",
            "SSC Memo & CET Allotment Order",
            "College Bonafide Certificate",
        ],
        "official_portal_url": "https://telanganaepass.cgg.gov.in",
        "deadline": date(2027, 2, 15),
        "deadline_label": "15 Feb 2027",
    },
    {
        "scheme_code": "pm_yasasvi",
        "title": "PM-YASASVI Top Class School & College Merit Scholarship",
        "department": "Ministry of Social Justice & Empowerment",
        "category": "education",
        "government_level": "central",
        "state": "All India",
        "benefit_summary": "₹75,000 – ₹1,25,000 / year covering tuition, hostel & books",
        "estimated_annual_value_inr": 75000,
        "application_mode": "scholarships.gov.in",
        "description": "Merit scholarship for OBC, EBC, and DNT students from rural families with annual income up to ₹2.5 lakh.",
        "target_roles": ["student"],
        "eligibility_criteria": {
            "required_roles": ["student"],
            "max_annual_income_inr": 250000,
            "requires_income_or_category_proof": True,
        },
        "required_documents": [
            "Student Aadhaar Card",
            "OBC / EBC / DNT Certificate",
            "Family Income Certificate (<= ₹2.5L)",
            "Previous Exam Marksheet",
        ],
        "official_portal_url": "https://scholarships.gov.in",
        "deadline": date(2027, 2, 5),
        "deadline_label": "05 Feb 2027",
    },
    {
        "scheme_code": "stree_nidhi_shg",
        "title": "Telangana Stree Nidhi Women SHG Instant Micro-Credit",
        "department": "SERP & Stree Nidhi Credit Cooperative, Telangana",
        "category": "livelihood",
        "government_level": "state",
        "state": "Telangana",
        "benefit_summary": "₹25,000 – ₹1,00,000 digital micro-enterprise credit in 48 hours",
        "estimated_annual_value_inr": 25000,
        "application_mode": "Village Organization (VO) / SERP Bookkeeper",
        "description": "Fast low-interest credit for Self-Help Group members setting up rural tailoring, dairy, millet processing, or retail livelihood units.",
        "target_roles": ["shg_livelihood", "job_seeker"],
        "eligibility_criteria": {
            "required_roles": ["shg_livelihood"],
            "states": ["Telangana"],
        },
        "required_documents": [
            "Aadhaar Card",
            "Active SHG Membership ID (SERP)",
            "SHG Resolution Copy",
            "Bank Passbook",
        ],
        "official_portal_url": "https://streenidhi.telangana.gov.in",
        "deadline": None,
        "deadline_label": "Open Year-Round",
    },
    {
        "scheme_code": "lakhpati_didi",
        "title": "DAY-NRLM Lakhpati Didi & Namo Drone Didi Enterprise Grant",
        "department": "Ministry of Rural Development",
        "category": "livelihood",
        "government_level": "central",
        "state": "All India",
        "benefit_summary": "Seed capital + skill certification & agri-drone rental livelihood",
        "estimated_annual_value_inr": 30000,
        "application_mode": "Mandal Mahila Samakhya / DRDA",
        "description": "Supports SHG women entrepreneurs to cross ₹1 lakh annual income through custom agri-drone spraying, seed grading, and value-added enterprises.",
        "target_roles": ["shg_livelihood", "farmer"],
        "eligibility_criteria": {
            "required_roles": ["shg_livelihood"],
        },
        "required_documents": [
            "Aadhaar Card",
            "SHG Passbook & Member Code",
            "Bank Account Passbook",
        ],
        "official_portal_url": "https://nrlm.gov.in",
        "deadline": date(2027, 3, 31),
        "deadline_label": "31 Mar 2027",
    },
    {
        "scheme_code": "pm_vishwakarma",
        "title": "PM Vishwakarma Rural Artisan Toolkit & Enterprise Credit",
        "department": "Ministry of Micro, Small & Medium Enterprises (MSME)",
        "category": "livelihood",
        "government_level": "central",
        "state": "All India",
        "benefit_summary": "₹15,000 toolkit e-voucher + ₹1L–₹2L loan at 5% interest",
        "estimated_annual_value_inr": 15000,
        "application_mode": "pmvishwakarma.gov.in / CSC Centre",
        "description": "Supports rural artisans across 18 traditional trades with ₹500/day training stipend, ₹15,000 modern toolkit grant, and collateral-free enterprise credit.",
        "target_roles": ["shg_livelihood", "job_seeker"],
        "eligibility_criteria": {
            "required_roles": ["shg_livelihood", "job_seeker"],
            "requires_income_or_category_proof": True,
        },
        "required_documents": [
            "Aadhaar Card",
            "Mobile Linked to Aadhaar",
            "Active Bank Account",
            "Gram Panchayat Trade Verification",
        ],
        "official_portal_url": "https://pmvishwakarma.gov.in",
        "deadline": date(2027, 3, 31),
        "deadline_label": "31 Mar 2027",
    },
    {
        "scheme_code": "mgnregs_work",
        "title": "MGNREGS 100-Day Wage Guarantee & On-Farm Pond Works",
        "department": "Ministry of Rural Development",
        "category": "livelihood",
        "government_level": "central",
        "state": "All India",
        "benefit_summary": "100 days guaranteed wage work + free farm pond / bunding for <=5 ac",
        "estimated_annual_value_inr": 30000,
        "application_mode": "Gram Panchayat Rozgar Sevak / Field Assistant",
        "description": "Guarantees 100 days of rural wage employment per household and sanctions individual farm ponds, horticulture pits, and cattle sheds for small farmers.",
        "target_roles": ["farmer", "job_seeker", "shg_livelihood"],
        "eligibility_criteria": {
            "required_roles": ["farmer", "job_seeker", "shg_livelihood"],
            "max_land_acres": 5.0,
        },
        "required_documents": [
            "MGNREGS Job Card",
            "Aadhaar Card",
            "Post Office / Bank DBT Account",
            "Pattadar Passbook (for on-farm works)",
        ],
        "official_portal_url": "https://nrega.nic.in",
        "deadline": None,
        "deadline_label": "Open Year-Round",
    },
    {
        "scheme_code": "aarogyasri_ayushman",
        "title": "Ayushman Bharat PM-JAY & Telangana Rajiv Aarogyasri Cover",
        "department": "Ministry of Health & Telangana Health Department",
        "category": "welfare",
        "government_level": "state",
        "state": "Telangana",
        "benefit_summary": "Up to ₹10,00,000 / year cashless family hospital treatment cover",
        "estimated_annual_value_inr": 10000,
        "application_mode": "PHC Aarogyamitra / MeeSeva / Ayushman App",
        "description": "Cashless surgical and secondary/tertiary medical care across empanelled government and network hospitals for rural Ration / Food Security Card families.",
        "target_roles": ["farmer", "cattle_owner", "student", "shg_livelihood", "job_seeker"],
        "eligibility_criteria": {
            "states": ["Telangana", "All India"],
            "requires_income_or_category_proof": True,
        },
        "required_documents": [
            "Aadhaar Card of Family Members",
            "Telangana Food Security (Ration) Card",
        ],
        "official_portal_url": "https://aarogyasri.telangana.gov.in",
        "deadline": None,
        "deadline_label": "Instant e-Card Enrollment",
    },
]


class SchemeStateStore:
    """In-memory per-resident saved schemes & document checklist tracker."""

    def __init__(self) -> None:
        self._saved: Dict[str, Set[str]] = {}
        self._checklists: Dict[str, Dict[str, Set[str]]] = {}

    def get_saved_codes(self, user_id: str) -> Set[str]:
        key = str(user_id)
        if key not in self._saved:
            # Pre-save PM-KISAN by default so Saved tab showcases an active checklist out of the box
            self._saved[key] = {"pm_kisan"}
        return self._saved[key]

    def toggle_saved(self, user_id: str, scheme_code: str) -> Tuple[bool, int]:
        saved_set = self.get_saved_codes(user_id)
        if scheme_code in saved_set:
            saved_set.remove(scheme_code)
            now_saved = False
        else:
            saved_set.add(scheme_code)
            now_saved = True
        return now_saved, len(saved_set)

    def get_checked_docs(self, user_id: str, scheme_code: str) -> List[str]:
        key = str(user_id)
        user_map = self._checklists.setdefault(
            key,
            {"pm_kisan": {"Aadhaar Card (e-KYC Completed)"}},
        )
        return sorted(user_map.get(scheme_code, set()))

    def set_doc_checked(self, user_id: str, scheme_code: str, doc_name: str, checked: bool) -> List[str]:
        key = str(user_id)
        user_map = self._checklists.setdefault(
            key,
            {"pm_kisan": {"Aadhaar Card (e-KYC Completed)"}},
        )
        doc_set = user_map.setdefault(scheme_code, set())
        if checked:
            doc_set.add(doc_name)
        else:
            doc_set.discard(doc_name)
        return sorted(doc_set)


scheme_state_store = SchemeStateStore()


def evaluate_scheme_for_profile(
    raw_scheme: Dict[str, Any],
    profile: ResidentEligibilityInput,
) -> SchemeEvaluatedOut:
    """
    Deterministic Pydantic rule evaluator:
    Validates roles, land size ceiling/floor, crop match, water source, state residency,
    and optional income/category verification before labeling a scheme as:
      - 'eligible' (all hard rules satisfied and no pending category/income proof)
      - 'potentially_eligible' (domain matches, pending income/category proof or adjacent role)
      - 'not_eligible' (hard rule failed, e.g. land > ceiling or unrelated persona)
    """
    rules = SchemeEligibilityRules(**raw_scheme.get("eligibility_criteria", {}))
    resident_roles = {r.strip().lower() for r in profile.roles if r}
    required_roles = {r.strip().lower() for r in rules.required_roles if r}

    hard_fail = False
    reasons: List[str] = []
    missing: List[str] = []
    score = 55

    # 1. Role check
    if required_roles:
        overlap = resident_roles.intersection(required_roles)
        if overlap:
            matched_role_str = ", ".join(sorted(r.replace("_", " ").title() for r in overlap))
            reasons.append(f"Matches active resident role: {matched_role_str}")
            score += 22
        else:
            hard_fail = True
            missing.append(
                f"Requires role: {', '.join(sorted(r.replace('_', ' ').title() for r in required_roles))}"
            )

    # 2. State residency check
    if rules.states:
        norm_states = {s.lower() for s in rules.states}
        if "all india" in norm_states or profile.state.lower() in norm_states:
            if profile.state.lower() in norm_states and "all india" not in norm_states:
                reasons.append(f"Verified {profile.state} resident ({profile.village})")
                score += 8
        else:
            hard_fail = True
            missing.append(f"Restricted to {', '.join(rules.states)} residents")

    # 3. Landholding ceiling & minimum floor (only evaluated when land criteria exist)
    if not hard_fail and (rules.max_land_acres is not None or rules.min_land_acres is not None):
        if rules.min_land_acres is not None and profile.land_acres < rules.min_land_acres:
            hard_fail = True
            missing.append(f"Requires at least {rules.min_land_acres} acres cultivable land")
        elif rules.max_land_acres is not None and profile.land_acres > rules.max_land_acres:
            hard_fail = True
            missing.append(
                f"Landholding ({profile.land_acres} ac) exceeds {rules.max_land_acres} ac small/marginal ceiling"
            )
        else:
            if rules.max_land_acres is not None:
                reasons.append(
                    f"Landholding {profile.land_acres} acres is within <= {rules.max_land_acres} acre ceiling"
                )
            else:
                reasons.append(f"Cultivating {profile.land_acres} acres agricultural land")
            score += 10

    # 4. Crop specificity check
    if not hard_fail and rules.eligible_crops:
        crop_low = profile.crop_name.strip().lower()
        if any(c.lower() in crop_low or crop_low in c.lower() for c in rules.eligible_crops):
            reasons.append(f"Active crop '{profile.crop_name}' is a notified target crop")
            score += 10
        else:
            missing.append(f"Targeted at {', '.join(rules.eligible_crops)} growers")
            score -= 10

    # 5. Irrigation / water source check
    if not hard_fail and rules.water_sources:
        ws_low = profile.water_source.strip().lower()
        if ws_low in {w.lower() for w in rules.water_sources}:
            reasons.append(f"Registered '{profile.water_source}' irrigation source qualifies")
            score += 8
        else:
            missing.append(f"Requires water source: {', '.join(rules.water_sources)}")

    # 6. Income / social category proof check (never hallucinate eligibility without proof!)
    if not hard_fail and rules.max_annual_income_inr is not None:
        if profile.annual_income_inr is None:
            missing.append(
                f"Verify family annual income <= ₹{rules.max_annual_income_inr:,} via MeeSeva certificate"
            )
        elif profile.annual_income_inr > rules.max_annual_income_inr:
            hard_fail = True
            missing.append(
                f"Annual income exceeds ₹{rules.max_annual_income_inr:,} threshold"
            )
        else:
            reasons.append(f"Income within ₹{rules.max_annual_income_inr:,} ceiling")
            score += 6

    if not hard_fail and rules.requires_income_or_category_proof and not missing:
        missing.append("Subject to MeeSeva Ration / Caste / Cluster document verification at counter")

    if hard_fail:
        status = "not_eligible"
        score = max(15, min(score, 40))
    elif missing:
        status = "potentially_eligible"
        score = max(65, min(score, 84))
    else:
        status = "eligible"
        if raw_scheme["scheme_code"] in {
            "pm_kisan",
            "rythu_bharosa",
            "pmfby",
            "ts_epass",
            "nsp_post_matric",
            "stree_nidhi_shg",
        }:
            score += 12
        score = max(86, min(score, 99))

    if status == "eligible":
        why_text = " • ".join(reasons[:3]) if reasons else f"Matches your {profile.village} profile."
    elif status == "potentially_eligible":
        base = reasons[0] if reasons else f"Available in {profile.village}"
        why_text = f"{base} — {missing[0]}"
    else:
        why_text = missing[0] if missing else "Criteria do not match current profile."

    req_docs = list(raw_scheme.get("required_documents", []))
    checked_docs = [
        d for d in scheme_state_store.get_checked_docs(profile.user_id, raw_scheme["scheme_code"])
        if d in req_docs
    ]
    from app.services.reminders import compute_days_until_deadline, scheme_tracking_service

    is_saved = raw_scheme["scheme_code"] in scheme_state_store.get_saved_codes(profile.user_id)
    tracking_status, tracking_ref, has_rem = scheme_tracking_service.get_tracking_snapshot(
        profile.user_id, raw_scheme["scheme_code"]
    )
    dl = raw_scheme.get("deadline")

    # Dynamic Rythu Bharosa per-acre calculation
    est_val = int(raw_scheme.get("estimated_annual_value_inr", 0))
    benefit_summary = raw_scheme["benefit_summary"]
    if raw_scheme["scheme_code"] == "rythu_bharosa" and profile.land_acres > 0:
        est_val = int(profile.land_acres * 15000)
        benefit_summary = f"₹{est_val:,} / year (₹15,000/acre across {profile.land_acres} acres)"

    return SchemeEvaluatedOut(
        scheme_code=raw_scheme["scheme_code"],
        title=raw_scheme["title"],
        department=raw_scheme["department"],
        category=raw_scheme["category"],
        government_level=raw_scheme["government_level"],
        state=raw_scheme["state"],
        benefit_summary=benefit_summary,
        estimated_annual_value_inr=est_val,
        description=raw_scheme["description"],
        target_roles=list(raw_scheme.get("target_roles", [])),
        eligibility_status=status,
        match_score=score,
        why_recommended=why_text,
        match_reasons=reasons,
        missing_verifications=missing,
        required_documents=req_docs,
        checked_documents=checked_docs,
        documents_ready_count=len(checked_docs),
        documents_total_count=len(req_docs),
        application_mode=raw_scheme.get("application_mode", "Online / MeeSeva"),
        official_portal_url=raw_scheme.get("official_portal_url"),
        deadline=dl,
        deadline_label=raw_scheme.get("deadline_label"),
        days_until_deadline=compute_days_until_deadline(dl),
        is_saved=is_saved,
        tracking_status=tracking_status,
        tracking_reference=tracking_ref,
        has_active_reminder=has_rem,
    )


def get_recommended_schemes(profile: ResidentEligibilityInput) -> RecommendedSchemesOut:
    evaluated = [evaluate_scheme_for_profile(s, profile) for s in SCHEMES_CATALOG]
    matched = [
        s for s in evaluated if s.eligibility_status in ("eligible", "potentially_eligible")
    ]
    matched.sort(
        key=lambda x: (0 if x.eligibility_status == "eligible" else 1, -x.match_score, x.title)
    )

    eligible_items = [s for s in matched if s.eligibility_status == "eligible"]
    potential_items = [s for s in matched if s.eligibility_status == "potentially_eligible"]
    saved_cnt = sum(1 for s in evaluated if s.is_saved)
    direct_annual = sum(s.estimated_annual_value_inr for s in eligible_items[:4])

    return RecommendedSchemesOut(
        resident_name=profile.resident_name,
        village=profile.village,
        roles=profile.roles,
        land_acres=profile.land_acres,
        active_crop=profile.crop_name,
        eligible_count=len(eligible_items),
        potentially_eligible_count=len(potential_items),
        saved_count=saved_cnt,
        total_catalog_count=len(SCHEMES_CATALOG),
        estimated_annual_benefit_inr=direct_annual,
        benefit_headline=(
            f"{len(eligible_items)} Direct Eligible & {len(potential_items)} Potentially Relevant "
            f"(~₹{direct_annual:,}/yr potential support)"
        ),
        recommended=matched,
    )


def explore_all_schemes(
    profile: ResidentEligibilityInput,
    category: Optional[str] = None,
    government_level: Optional[str] = None,
    role: Optional[str] = None,
    q: Optional[str] = None,
) -> List[SchemeEvaluatedOut]:
    evaluated = [evaluate_scheme_for_profile(s, profile) for s in SCHEMES_CATALOG]
    if category and category.lower() != "all":
        cat_low = category.lower()
        evaluated = [s for s in evaluated if s.category.lower() == cat_low]
    if government_level and government_level.lower() != "all":
        lvl_low = government_level.lower()
        evaluated = [s for s in evaluated if s.government_level.lower() == lvl_low]
    if role and role.lower() != "all":
        r_low = role.lower()
        evaluated = [s for s in evaluated if r_low in {t.lower() for t in s.target_roles}]
    if q and q.strip():
        q_low = q.strip().lower()
        evaluated = [
            s
            for s in evaluated
            if q_low in s.title.lower()
            or q_low in s.scheme_code.lower()
            or q_low in s.description.lower()
            or q_low in s.department.lower()
            or q_low in s.category.lower()
        ]
    evaluated.sort(
        key=lambda x: (
            0 if x.eligibility_status == "eligible" else (1 if x.eligibility_status == "potentially_eligible" else 2),
            -x.match_score,
        )
    )
    return evaluated


def get_saved_schemes(profile: ResidentEligibilityInput) -> List[SchemeEvaluatedOut]:
    evaluated = [evaluate_scheme_for_profile(s, profile) for s in SCHEMES_CATALOG]
    return [s for s in evaluated if s.is_saved]


def toggle_save_scheme(user_id: str, scheme_code: str) -> Optional[SchemeSaveResponseOut]:
    target = next((s for s in SCHEMES_CATALOG if s["scheme_code"] == scheme_code), None)
    if not target:
        return None
    is_saved, count = scheme_state_store.toggle_saved(user_id, scheme_code)
    action_word = "Saved to" if is_saved else "Removed from"
    return SchemeSaveResponseOut(
        scheme_code=scheme_code,
        is_saved=is_saved,
        saved_count=count,
        message=f"{action_word} your Saved Schemes checklist.",
    )


def update_document_checklist(
    user_id: str,
    scheme_code: str,
    document_name: str,
    checked: bool,
) -> Optional[SchemeChecklistResponseOut]:
    target = next((s for s in SCHEMES_CATALOG if s["scheme_code"] == scheme_code), None)
    if not target:
        return None
    req_docs = list(target.get("required_documents", []))
    checked_all = scheme_state_store.set_doc_checked(user_id, scheme_code, document_name, checked)
    valid_checked = [d for d in checked_all if d in req_docs]
    return SchemeChecklistResponseOut(
        scheme_code=scheme_code,
        checked_documents=valid_checked,
        documents_ready_count=len(valid_checked),
        documents_total_count=len(req_docs),
        all_documents_ready=len(valid_checked) == len(req_docs) and len(req_docs) > 0,
    )


def evaluate_schemes_for_tool(
    land_acres: float = 2.5,
    crop_name: str = "Soybean",
    village: str = "Ananthagiri",
    roles: Optional[List[str]] = None,
    user_id: str = "tool_eval_user",
) -> Dict[str, Any]:
    profile = ResidentEligibilityInput(
        user_id=user_id,
        village=village,
        state="Telangana",
        roles=roles or ["farmer"],
        land_acres=land_acres,
        crop_name=crop_name,
        water_source="borewell",
    )
    rec = get_recommended_schemes(profile)
    top_schemes = [
        {
            "scheme_id": s.scheme_code,
            "name": s.title,
            "benefit_amount": s.benefit_summary,
            "status": "ELIGIBLE" if s.eligibility_status == "eligible" else "POTENTIALLY_RELEVANT",
            "eligibility_reason": s.why_recommended,
            "required_docs": s.required_documents,
            "deadline": s.deadline_label or "Open Year-Round",
            "official_portal_url": s.official_portal_url,
        }
        for s in rec.recommended[:10]
    ]
    return {
        "total_eligible_schemes": rec.eligible_count,
        "potentially_relevant_schemes": rec.potentially_eligible_count,
        "catalog_size": rec.total_catalog_count,
        "potential_annual_benefit": f"₹{rec.estimated_annual_benefit_inr:,}",
        "resident_criteria_evaluated": {
            "land_acres": land_acres,
            "crop": crop_name,
            "village": village,
            "roles": profile.roles,
        },
        "schemes": top_schemes,
    }

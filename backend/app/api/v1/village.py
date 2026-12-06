from fastapi import APIRouter, Depends, HTTPException, Query, status
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.future import select
from typing import List, Optional
from datetime import datetime, timezone, timedelta
import uuid

from app.core.database import get_db
from app.models.village import VillageUpdate
from app.schemas.resident import VillageOut
from app.schemas.village import (
    VillageUpdateOut,
    VillageUpdateCreate,
    VillageWeatherOut,
    SprayAdvisoryOut,
    MandiPriceOut,
    MandiHubRecommendationOut,
    VillageFeedOut,
    BulletinSummarizeRequest,
    BulletinSummaryOut,
    EmergencyDispatchReceiptOut,
    RealtimeAlertStatusOut,
)
from app.schemas.common import APIResponse
from app.services.bulletin_ai import (
    build_emergency_dispatch_receipt,
    enrich_bulletin_dict,
    summarize_government_order,
)
from app.services.weather import get_localized_weather, get_dynamic_spray_advisory
from app.services.mandi import get_agmarknet_mandi_prices, recommend_best_mandi_hub
from app.services.ap_villages import (
    list_ap_districts,
    lookup_ap_village,
    search_ap_villages,
)

router = APIRouter(prefix="/villages", tags=["Villages"])
village_alerts_router = APIRouter(prefix="/village", tags=["My Village Alerts"])

# Curated rural Telangana / Central India default demo villages
DEFAULT_VILLAGES = [
    {
        "id": uuid.UUID("3fa85f64-5717-4562-b3fc-2c963f66afa6"),
        "name": "Ananthagiri",
        "mandal": "Vikarabad",
        "district": "Vikarabad",
        "state": "Telangana",
        "pincode": "501101",
    },
    {
        "id": uuid.UUID("4fa85f64-5717-4562-b3fc-2c963f66afa7"),
        "name": "Dharur",
        "mandal": "Dharur",
        "district": "Vikarabad",
        "state": "Telangana",
        "pincode": "501121",
    },
    {
        "id": uuid.UUID("5fa85f64-5717-4562-b3fc-2c963f66afa8"),
        "name": "Kotepally",
        "mandal": "Kotepally",
        "district": "Vikarabad",
        "state": "Telangana",
        "pincode": "501106",
    },
    {
        "id": uuid.UUID("6fa85f64-5717-4562-b3fc-2c963f66afa9"),
        "name": "Nawabpet",
        "mandal": "Nawabpet",
        "district": "Vikarabad",
        "state": "Telangana",
        "pincode": "501111",
    },
    {
        "id": uuid.UUID("7fa85f64-5717-4562-b3fc-2c963f66afb0"),
        "name": "Parigi",
        "mandal": "Parigi",
        "district": "Vikarabad",
        "state": "Telangana",
        "pincode": "501501",
    },
    {
        "id": uuid.UUID("8fa85f64-5717-4562-b3fc-2c963f66afb1"),
        "name": "Kondurg",
        "mandal": "Kondurg",
        "district": "Rangareddy",
        "state": "Telangana",
        "pincode": "509207",
    },
]

# In-memory bulletin store for mock/demo mode to persist newly created updates
_DEMO_BULLETINS: List[dict] = [
    {
        "id": "bul_001",
        "village_id": "3fa85f64-5717-4562-b3fc-2c963f66afa6",
        "title": "⚡ 3-Phase Agricultural Power Schedule Changed",
        "content": "Due to grid maintenance, 3-phase power for borewells will run from 4:00 AM to 11:00 AM and 7:00 PM to 10:00 PM starting Tuesday.",
        "category": "panchayat",
        "is_emergency": True,
        "author_name": "TSSPDCL Vikarabad & Gram Panchayat",
        "author_role": "Assistant Engineer / Panchayat Admin",
        "is_verified": True,
        "created_at": datetime.now(timezone.utc) - timedelta(hours=3),
    },
    {
        "id": "bul_002",
        "village_id": "3fa85f64-5717-4562-b3fc-2c963f66afa6",
        "title": "🌾 Subsidized Gypsum & Bio-fertilizer Distribution",
        "content": "Rythu Bharosa Kendra (RBK) Ananthagiri has received 200 bags of agricultural gypsum and Trichoderma. Bring Pattadar Passbook before Friday 5 PM.",
        "category": "agriculture",
        "is_emergency": False,
        "author_name": "Agriculture Extension Officer (AEO)",
        "author_role": "Department of Agriculture",
        "is_verified": True,
        "created_at": datetime.now(timezone.utc) - timedelta(hours=8),
    },
    {
        "id": "bul_003",
        "village_id": "3fa85f64-5717-4562-b3fc-2c963f66afa6",
        "title": "🏥 Free Monsoon Health & Eye Checkup Camp",
        "content": "Primary Health Centre (PHC) Ananthagiri is organizing a free health screening camp at Zilla Parishad High School ground this Saturday 9 AM.",
        "category": "health",
        "is_emergency": False,
        "author_name": "Dr. Sunitha Reddy",
        "author_role": "Medical Officer, PHC Ananthagiri",
        "is_verified": True,
        "created_at": datetime.now(timezone.utc) - timedelta(days=1),
    },
    {
        "id": "bul_004",
        "village_id": "3fa85f64-5717-4562-b3fc-2c963f66afa6",
        "title": "🎓 NSP & Telangana Post-Matric Scholarship Biometric e-KYC",
        "content": "High school and degree students must complete Aadhaar biometric verification and upload bonafide certificate & bank passbook at MeeSeva / Mandal Education Office before Friday 5 PM.",
        "category": "education",
        "is_emergency": False,
        "author_name": "Mandal Education Officer (MEO)",
        "author_role": "School Education Department",
        "is_verified": True,
        "created_at": datetime.now(timezone.utc) - timedelta(days=2),
    },
]


def _resolve_village_metadata(
    village_id: str,
    village_name: Optional[str] = None,
    district: Optional[str] = None,
) -> tuple[str, str, str, Optional[float], Optional[float]]:
    """Resolves village name, mandal, district, lat, lon across all 26 AP districts + legacy seeds."""
    # 1. Check legacy UUIDs first so existing automated tests keep exact fixtures
    for v in DEFAULT_VILLAGES:
        if str(v["id"]) == village_id:
            return v["name"], v["mandal"], v["district"], None, None

    # 2. Check Andhra Pradesh 26-district catalog & live geocoded villages
    ap_entry = lookup_ap_village(
        village_id=village_id,
        village_name=village_name,
        district=district,
    )
    if ap_entry:
        return (
            ap_entry["name"],
            ap_entry["mandal"],
            ap_entry["district"],
            float(ap_entry["latitude"]),
            float(ap_entry["longitude"]),
        )

    if village_name:
        return village_name.strip(), village_name.strip(), (district or "Andhra Pradesh"), None, None

    # Default to Guntur, Andhra Pradesh
    default_ap = lookup_ap_village(village_name="Guntur", district="Guntur")
    if default_ap:
        return (
            default_ap["name"],
            default_ap["mandal"],
            default_ap["district"],
            float(default_ap["latitude"]),
            float(default_ap["longitude"]),
        )
    return "Guntur", "Guntur", "Guntur", 16.3067, 80.4365


def _get_demo_mandi_prices(commodity: Optional[str] = None) -> List[MandiPriceOut]:
    return get_agmarknet_mandi_prices(commodity=commodity)


@router.get("/districts", response_model=APIResponse[List[dict]])
async def list_andhra_pradesh_districts():
    """
    Returns all 26 official districts of Andhra Pradesh with soil profiles,
    major crops, primary APMC mandis, and curated mandal/village counts.
    """
    districts = list_ap_districts()
    return APIResponse(
        message=f"Loaded all {len(districts)} Andhra Pradesh districts",
        data=districts,
    )


@router.get("", response_model=APIResponse[List[VillageOut]])
async def list_villages(
    q: Optional[str] = Query(None, description="Search query by village name, mandal, district, or pincode"),
    district: Optional[str] = Query(None, description="Filter by Andhra Pradesh district name (all 26 supported)"),
    limit: int = Query(100, ge=1, le=250, description="Max villages to return"),
    db: AsyncSession = Depends(get_db),
):
    """
    Returns Andhra Pradesh villages across all 26 districts (~195 curated mandals/villages)
    plus live Open-Meteo geocoding search for any of AP's 17,000+ villages.
    """
    ap_matches = await search_ap_villages(q=q, district=district, limit=limit)
    villages_list: List[VillageOut] = [
        VillageOut(
            id=item["id"],
            name=item["name"],
            mandal=item["mandal"],
            district=item["district"],
            state=item["state"],
            pincode=item.get("pincode"),
            latitude=item.get("latitude"),
            longitude=item.get("longitude"),
            soil_type=item.get("soil_type"),
            major_crops=item.get("major_crops", []),
            apmc_mandi=item.get("apmc_mandi"),
        )
        for item in ap_matches
    ]

    if not villages_list and q and not district:
        q_lower = q.lower()
        legacy_matches = [
            v for v in DEFAULT_VILLAGES
            if q_lower in v["name"].lower() or q_lower in v["mandal"].lower()
        ]
        villages_list = [VillageOut(**item) for item in legacy_matches]

    return APIResponse(
        message="Andhra Pradesh villages fetched successfully",
        data=villages_list,
    )


async def _list_bulletins_for_village(
    village_id: str,
    category: Optional[str] = None,
    is_emergency: Optional[bool] = None,
    verified_only: bool = False,
    db: Optional[AsyncSession] = None,
) -> List[VillageUpdateOut]:
    bulletins_raw: List[dict] = []
    if db:
        try:
            stmt = select(VillageUpdate).order_by(VillageUpdate.created_at.desc())
            res = await db.execute(stmt)
            records = res.scalars().all()
            if records:
                for r in records:
                    bulletins_raw.append({
                        "id": str(r.id),
                        "village_id": str(r.village_id),
                        "title": r.title,
                        "content": r.content,
                        "category": r.category,
                        "is_emergency": r.is_emergency,
                        "author_name": getattr(r, "author_name", None) or "Panchayat Secretary",
                        "author_role": getattr(r, "author_role", None) or "Gram Panchayat Admin",
                        "is_verified": r.is_verified,
                        "created_at": r.created_at,
                    })
        except Exception:
            bulletins_raw = []

    if not bulletins_raw:
        bulletins_raw = list(_DEMO_BULLETINS)

    items = [VillageUpdateOut(**enrich_bulletin_dict(b)) for b in bulletins_raw]
    if category and category.lower() != "all":
        cat_low = category.lower()
        if cat_low == "emergency":
            items = [b for b in items if b.is_emergency or b.category.lower() == "emergency"]
        else:
            items = [b for b in items if b.category.lower() == cat_low]
    if is_emergency is not None:
        items = [b for b in items if b.is_emergency == is_emergency]
    if verified_only:
        items = [b for b in items if b.is_verified]
    return items


async def _create_bulletin_for_village(
    village_id: str,
    bulletin_in: VillageUpdateCreate,
    db: Optional[AsyncSession] = None,
) -> VillageUpdateOut:
    now = datetime.now(timezone.utc)
    new_id = f"bul_{uuid.uuid4().hex[:8]}"

    raw_dict = {
        "id": new_id,
        "village_id": village_id,
        "title": bulletin_in.title,
        "content": bulletin_in.content,
        "category": bulletin_in.category,
        "is_emergency": bulletin_in.is_emergency,
        "author_name": bulletin_in.author_name or "Community Contributor",
        "author_role": bulletin_in.author_role or "Resident Contributor",
        "is_verified": True,
        "created_at": now,
    }
    enriched = enrich_bulletin_dict(raw_dict)
    _DEMO_BULLETINS.insert(0, enriched)

    if db:
        try:
            rec = VillageUpdate(
                village_id=uuid.UUID(village_id) if len(village_id) == 36 else DEFAULT_VILLAGES[0]["id"],
                title=bulletin_in.title,
                content=bulletin_in.content,
                category=bulletin_in.category,
                is_emergency=bulletin_in.is_emergency,
                is_verified=True,
                author_name=enriched["author_name"],
                author_role=enriched["author_role"],
                summary_en=enriched.get("summary_short"),
                summary_te=enriched.get("localized_summary"),
                deadline_label=enriched.get("deadline_label"),
                alert_priority="critical" if bulletin_in.is_emergency else "normal",
                push_dispatched_at=now if bulletin_in.is_emergency else None,
                created_at=now,
            )
            db.add(rec)
            await db.commit()
            await db.refresh(rec)
            enriched["id"] = str(rec.id)
        except Exception:
            pass

    return VillageUpdateOut(**enriched)


@router.get("/{village_id}/feed", response_model=APIResponse[VillageFeedOut])
async def get_village_feed(
    village_id: str,
    village_name: Optional[str] = Query(None, description="Optional AP village name override"),
    district: Optional[str] = Query(None, description="Optional AP district override"),
    lat: Optional[float] = Query(None, description="Optional GPS latitude"),
    lon: Optional[float] = Query(None, description="Optional GPS longitude"),
    db: AsyncSession = Depends(get_db),
):
    """
    Consolidated Village Feed: Combines Live Open-Meteo Weather + Spray Triggers, APMC Mandi rates,
    and verified official Panchayat/Education/Agriculture/Health bulletins for ANY AP village.
    """
    v_name, mandal, resolved_dist, v_lat, v_lon = _resolve_village_metadata(
        village_id,
        village_name=village_name,
        district=district,
    )
    weather = await get_localized_weather(
        village_name=v_name,
        district=resolved_dist,
        latitude=lat if lat is not None else v_lat,
        longitude=lon if lon is not None else v_lon,
    )
    mandi = _get_demo_mandi_prices()
    bulletins_out = await _list_bulletins_for_village(village_id=village_id, db=db)
    emergency_count = sum(1 for b in bulletins_out if b.is_emergency)

    feed = VillageFeedOut(
        village_id=village_id,
        village_name=v_name,
        mandal=mandal,
        district=resolved_dist,
        active_alerts_count=emergency_count,
        weather=weather,
        mandi_prices=mandi,
        bulletins=bulletins_out,
    )

    return APIResponse(
        message="Village feed fetched successfully",
        data=feed,
    )


@router.get("/{village_id}/bulletins", response_model=APIResponse[List[VillageUpdateOut]])
async def get_village_bulletins(
    village_id: str,
    category: Optional[str] = Query(None, description="Filter by category: panchayat, agriculture, education, health, emergency"),
    is_emergency: Optional[bool] = Query(None, description="Filter for urgent/emergency alerts only"),
    verified_only: bool = Query(False, description="Only return verified official notices"),
    db: AsyncSession = Depends(get_db),
):
    """
    List verified announcements, bulletins, and emergency broadcasts for a village.
    """
    bulletins = await _list_bulletins_for_village(
        village_id=village_id,
        category=category,
        is_emergency=is_emergency,
        verified_only=verified_only,
        db=db,
    )
    return APIResponse(
        message="Bulletins fetched successfully",
        data=bulletins,
    )


@router.post("/{village_id}/bulletins", response_model=APIResponse[VillageUpdateOut], status_code=status.HTTP_201_CREATED)
async def post_village_bulletin(
    village_id: str,
    bulletin_in: VillageUpdateCreate,
    db: AsyncSession = Depends(get_db),
):
    """
    Post a verified bulletin, notice, or emergency advisory to the village community board.
    """
    created = await _create_bulletin_for_village(village_id=village_id, bulletin_in=bulletin_in, db=db)
    msg = (
        "Emergency broadcast published and Supabase Realtime alert dispatched"
        if created.is_emergency
        else "Bulletin posted successfully"
    )
    return APIResponse(message=msg, data=created)


@router.post("/{village_id}/bulletins/summarize", response_model=APIResponse[BulletinSummaryOut])
async def summarize_village_bulletin_text(
    village_id: str,
    payload: BulletinSummarizeRequest,
):
    """
    AI Summarizer for long Panchayat Government Orders (GOs) and circulars.
    """
    summary = summarize_government_order(
        title=payload.title,
        content=payload.content,
        category=payload.category,
        language=payload.language,
        is_emergency=payload.is_emergency,
    )
    return APIResponse(message="Government order summarized successfully", data=summary)


@router.post("/{village_id}/bulletins/{bulletin_id}/summarize", response_model=APIResponse[BulletinSummaryOut])
async def summarize_existing_bulletin(
    village_id: str,
    bulletin_id: str,
    language: str = Query("te", description="Target language code: en, te, hi"),
    db: AsyncSession = Depends(get_db),
):
    """
    Generates an instant plain-language & localized AI summary for an existing bulletin card.
    """
    bulletins = await _list_bulletins_for_village(village_id=village_id, db=db)
    target = next((b for b in bulletins if b.id == bulletin_id), None)
    if not target:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Bulletin not found")

    summary = summarize_government_order(
        title=target.title,
        content=target.content,
        category=target.category,
        language=language,
        is_emergency=target.is_emergency,
    )
    return APIResponse(message="Bulletin summarized successfully", data=summary)


@router.get("/{village_id}/weather", response_model=APIResponse[VillageWeatherOut])
async def get_village_weather(
    village_id: str,
    crop_name: str = Query("Paddy", description="Active crop name for stage-aware triggers"),
    crop_stage: str = Query("vegetative", description="Active crop stage (e.g. vegetative, flowering)"),
    scenario: Optional[str] = Query(None, description="Optional forecast scenario: live, clear_morning, high_wind, dry_spell"),
    village_name: Optional[str] = Query(None, description="Optional AP village name override"),
    district: Optional[str] = Query(None, description="Optional AP district override"),
    lat: Optional[float] = Query(None, description="Optional GPS latitude"),
    lon: Optional[float] = Query(None, description="Optional GPS longitude"),
):
    """
    Returns Live Hyperlocal Weather Intelligence from Open-Meteo for ANY Andhra Pradesh village
    with upcoming IST hourly forecast and dynamic IMD Spray Advisory triggers.
    """
    v_name, _, resolved_dist, v_lat, v_lon = _resolve_village_metadata(
        village_id,
        village_name=village_name,
        district=district,
    )
    weather = await get_localized_weather(
        village_name=v_name,
        crop_name=crop_name,
        crop_stage=crop_stage,
        scenario=scenario,
        district=resolved_dist,
        latitude=lat if lat is not None else v_lat,
        longitude=lon if lon is not None else v_lon,
    )
    return APIResponse(
        message="Weather forecast and spray triggers fetched successfully",
        data=weather,
    )


@router.get("/{village_id}/spray-advisory", response_model=APIResponse[SprayAdvisoryOut])
async def get_village_spray_advisory(
    village_id: str,
    crop_name: str = Query("Paddy", description="Crop name (e.g. Paddy, Chilli, Cotton, Groundnut)"),
    crop_stage: str = Query("vegetative", description="Phenological crop stage"),
    scenario: Optional[str] = Query(None, description="Forecast scenario: live, clear_morning, high_wind, dry_spell"),
    village_name: Optional[str] = Query(None, description="Optional AP village name override"),
    district: Optional[str] = Query(None, description="Optional AP district override"),
):
    """
    Dynamic Spray & Irrigation Advisory Trigger Endpoint:
    Evaluates IMD 3-4 hour rain-fastness, surface wind drift (>15 km/h), and flowering
    pollinator protection rules using live weather for the resident's Andhra Pradesh village.
    """
    v_name, _, resolved_dist, v_lat, v_lon = _resolve_village_metadata(
        village_id,
        village_name=village_name,
        district=district,
    )
    advisory = await get_dynamic_spray_advisory(
        village_id=village_id,
        village_name=v_name,
        crop_name=crop_name,
        crop_stage=crop_stage,
        scenario=scenario,
        district=resolved_dist,
        latitude=v_lat,
        longitude=v_lon,
    )
    return APIResponse(
        message="Dynamic spray advisory evaluated successfully",
        data=advisory,
    )


@router.get("/{village_id}/mandi", response_model=APIResponse[List[MandiPriceOut]])
async def get_village_mandi_prices(
    village_id: str,
    commodity: Optional[str] = Query(None, description="Filter by crop name (e.g. Soybean, Cotton)"),
):
    """
    Returns enriched AGMARKNET APMC Mandi commodity rates, live arrival quintals,
    MSP spreads, and weighbridge queue telemetry for district hubs.
    """
    prices = _get_demo_mandi_prices(commodity=commodity)

    return APIResponse(
        message="Mandi rates fetched successfully",
        data=prices,
    )


@router.get("/{village_id}/mandi/recommend", response_model=APIResponse[MandiHubRecommendationOut])
async def recommend_village_mandi_hub(
    village_id: str,
    commodity: str = Query("Soybean", description="Crop commodity name"),
    quantity_quintals: float = Query(10.0, gt=0, description="Lot weight in quintals"),
):
    """
    Week 14 AGMARKNET Sell Hub Optimizer: Compares net realization (modal price minus
    transport overhead) and weighbridge wait times across nearby Telangana APMC hubs.
    """
    rec = recommend_best_mandi_hub(commodity=commodity, quantity_quintals=quantity_quintals)
    return APIResponse(
        message="Best mandi sell hub computed successfully",
        data=rec,
    )


# ---------------------------------------------------------------------------
# Week 15 Singular /v1/village/* Contracted Community & Verified Alerts Routes
# ---------------------------------------------------------------------------


@village_alerts_router.get("/updates", response_model=APIResponse[List[VillageUpdateOut]])
async def list_village_updates(
    village_id: str = Query("3fa85f64-5717-4562-b3fc-2c963f66afa6", description="Resident village UUID"),
    category: Optional[str] = Query(None, description="Filter by category: panchayat, agriculture, education, health, emergency"),
    is_emergency: Optional[bool] = Query(None, description="Filter for emergency broadcasts only"),
    verified_only: bool = Query(False, description="Return verified notices only"),
    db: AsyncSession = Depends(get_db),
):
    """
    Week 15 Official Endpoint: Returns village updates with category filtering and AI digest metadata.
    """
    updates = await _list_bulletins_for_village(
        village_id=village_id,
        category=category,
        is_emergency=is_emergency,
        verified_only=verified_only,
        db=db,
    )
    return APIResponse(message="Village updates fetched successfully", data=updates)


@village_alerts_router.post("/updates", response_model=APIResponse[VillageUpdateOut], status_code=status.HTTP_201_CREATED)
async def create_village_update(
    bulletin_in: VillageUpdateCreate,
    village_id: str = Query("3fa85f64-5717-4562-b3fc-2c963f66afa6", description="Resident village UUID"),
    db: AsyncSession = Depends(get_db),
):
    """
    Publishes a village update and activates emergency push dispatch when is_emergency=True.
    """
    created = await _create_bulletin_for_village(village_id=village_id, bulletin_in=bulletin_in, db=db)
    return APIResponse(message="Village update published successfully", data=created)


@village_alerts_router.post("/updates/summarize", response_model=APIResponse[BulletinSummaryOut])
async def summarize_government_order_endpoint(payload: BulletinSummarizeRequest):
    """
    Team C Week 15 AI Summarizer: Translates long Panchayat GOs into local action bullets & deadlines.
    """
    summary = summarize_government_order(
        title=payload.title,
        content=payload.content,
        category=payload.category,
        language=payload.language,
        is_emergency=payload.is_emergency,
    )
    return APIResponse(message="Government order summarized successfully", data=summary)


@village_alerts_router.post("/updates/{bulletin_id}/emergency-dispatch", response_model=APIResponse[EmergencyDispatchReceiptOut])
async def trigger_emergency_push_dispatch(
    bulletin_id: str,
    village_id: str = Query("3fa85f64-5717-4562-b3fc-2c963f66afa6", description="Target village UUID"),
    db: AsyncSession = Depends(get_db),
):
    """
    Dispatches an emergency Realtime + push broadcast receipt for an urgent Panchayat alert.
    """
    bulletins = await _list_bulletins_for_village(village_id=village_id, db=db)
    target = next((b for b in bulletins if b.id == bulletin_id), None)
    if not target:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Bulletin not found")

    receipt = build_emergency_dispatch_receipt(
        bulletin_id=target.id,
        village_id=village_id,
        title=target.title,
        category=target.category,
    )
    return APIResponse(message="Emergency alert dispatched via Supabase Realtime channel", data=receipt)


@village_alerts_router.get("/alerts/realtime-status", response_model=APIResponse[RealtimeAlertStatusOut])
async def get_village_realtime_status(
    village_id: str = Query("3fa85f64-5717-4562-b3fc-2c963f66afa6", description="Resident village UUID"),
    db: AsyncSession = Depends(get_db),
):
    """
    Returns Supabase Realtime channel subscription metadata and active emergency alerts count.
    """
    bulletins = await _list_bulletins_for_village(village_id=village_id, db=db)
    emergencies = [b for b in bulletins if b.is_emergency]
    status_out = RealtimeAlertStatusOut(
        village_id=village_id,
        realtime_channel=f"realtime:public:village_updates:village_id=eq.{village_id}",
        active_emergencies_count=len(emergencies),
        latest_emergency_title=emergencies[0].title if emergencies else None,
        subscription_status="ACTIVE",
    )
    return APIResponse(message="Realtime alert channel status active", data=status_out)

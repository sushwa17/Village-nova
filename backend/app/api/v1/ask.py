from fastapi import APIRouter, Depends, HTTPException, status
from pydantic import BaseModel, Field
from typing import Optional, Dict, Any, List
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.database import get_db
from app.core.security import get_current_user, AuthenticatedResident
from app.agents.context_builder import build_resident_context
from app.agents.orchestrator import orchestrator, AskResponsePayload
from app.agents.dispatcher import dispatcher
from app.schemas.common import APIResponse
from app.services.cache import semantic_cache, check_ask_rate_limit
from app.services.conversation import conversation_manager, MAX_MESSAGE_CHARACTERS

router = APIRouter(prefix="/ask", tags=["Ask VillageNova AI"])


class AskRequestPayload(BaseModel):
    message: str = Field(min_length=1, max_length=MAX_MESSAGE_CHARACTERS, example="What should I do on my farm today?")
    conversation_id: Optional[str] = None
    language: Optional[str] = Field(default="en", example="en")


class ActionExecutionRequest(BaseModel):
    action_id: str = Field(..., example="act_1")
    action_type: str = Field(..., example="check_soil")
    payload: Dict[str, Any] = Field(default_factory=dict)
    notes: Optional[str] = Field(default=None, example="Soil moisture checked, good for rain")


class ActionExecutionResponse(BaseModel):
    success: bool = True
    action_id: str
    action_type: str
    feedback_message: str
    action_status: str = "completed"
    result_data: Dict[str, Any] = Field(default_factory=dict)


class ToolListResponse(BaseModel):
    total_tools: int
    tools: List[Dict[str, Any]]


class ConversationHistoryResponse(BaseModel):
    conversation_id: str
    total_messages: int
    messages: List[Dict[str, Any]]


class AskStatsResponse(BaseModel):
    cache_stats: Dict[str, Any]
    active_sessions: int
    rate_limiting_enabled: bool = True


@router.post("", response_model=APIResponse[AskResponsePayload], dependencies=[Depends(check_ask_rate_limit)])
async def ask_villagenova(
    payload: AskRequestPayload,
    current_user: AuthenticatedResident = Depends(get_current_user),
    db: AsyncSession = Depends(get_db)
):
    """
    Main conversational AI endpoint (Week 10 Hardened):
    1. Enforces character bounds (max 1000 chars) and sliding-window rate limits (429 Too Many Requests).
    2. Retrieves or provisions conversational session tracking.
    3. Checks sub-50ms semantic query cache.
    4. Runs grounded Gemini 3.8 Flash / agronomic rule engine with verified citations.
    5. Appends turn to conversation history and enforces sliding-window truncation.
    """
    # 1. Message Validation
    conversation_manager.validate_message(payload.message)

    # 2. Context Building & Session Provisions
    context = await build_resident_context(
        current_user.user_id,
        db,
        profile_claims=current_user.profile_claims,
    )
    if payload.language:
        context["language"] = payload.language

    session = conversation_manager.get_or_create_session(
        conversation_id=payload.conversation_id,
        user_id=current_user.user_id
    )

    # 3. Query Processing with Latency & Cache Tracking
    ai_response = await orchestrator.process_query(
        resident_context=context,
        user_message=payload.message,
        conversation_id=session.session_id
    )

    # 4. Record Conversation Turn
    conversation_manager.add_turn(
        conversation_id=session.session_id,
        user_id=current_user.user_id,
        user_message=payload.message,
        model_response=ai_response.message,
        actions=[a.model_dump() for a in ai_response.actions],
        sources=[s.model_dump() for s in ai_response.sources],
        why_advisory=ai_response.why_advisory
    )

    return APIResponse(data=ai_response)


@router.get("/conversations/{conversation_id}", response_model=APIResponse[ConversationHistoryResponse])
async def get_conversation_history(
    conversation_id: str,
    current_user: AuthenticatedResident = Depends(get_current_user)
):
    """
    Fetches full message history for a resident conversation session.
    """
    messages = conversation_manager.get_session_history(
        conversation_id=conversation_id,
        user_id=current_user.user_id
    )
    return APIResponse(
        data=ConversationHistoryResponse(
            conversation_id=conversation_id,
            total_messages=len(messages),
            messages=messages
        )
    )


@router.delete("/conversations/{conversation_id}", response_model=APIResponse[Dict[str, Any]])
async def clear_conversation(
    conversation_id: str,
    current_user: AuthenticatedResident = Depends(get_current_user)
):
    """
    Clears message history for a conversation session ("Clear Chat").
    """
    cleared = conversation_manager.clear_session(
        conversation_id=conversation_id,
        user_id=current_user.user_id
    )
    if not cleared:
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Conversation session not found or unauthorized."
        )
    return APIResponse(
        data={
            "conversation_id": conversation_id,
            "status": "cleared",
            "message": "Conversation history cleared successfully."
        }
    )


@router.get("/stats", response_model=APIResponse[AskStatsResponse])
async def get_orchestrator_stats(
    current_user: AuthenticatedResident = Depends(get_current_user)
):
    """
    Telemetry introspection returning semantic cache hit ratio and session counts.
    """
    stats = semantic_cache.get_stats()
    session_count = conversation_manager.get_all_sessions_count()
    return APIResponse(
        data=AskStatsResponse(
            cache_stats=stats,
            active_sessions=session_count,
            rate_limiting_enabled=True
        )
    )


@router.get("/tools", response_model=APIResponse[ToolListResponse])
async def list_ai_tools(
    current_user: AuthenticatedResident = Depends(get_current_user)
):
    """
    Introspection endpoint returning all registered specialist AI tools,
    parameter schemas, and capabilities for the agent dispatcher.
    """
    tools = dispatcher.list_tools()
    tools_data = [t.model_dump() for t in tools]
    return APIResponse(
        data=ToolListResponse(
            total_tools=len(tools_data),
            tools=tools_data
        )
    )


@router.post("/action", response_model=APIResponse[ActionExecutionResponse])
async def execute_action_card(
    action_req: ActionExecutionRequest,
    current_user: AuthenticatedResident = Depends(get_current_user),
    db: AsyncSession = Depends(get_db)
):
    """
    Interactive Action Card Dispatcher (Week 8):
    Executes or logs the action selected by the resident in the chat UI.
    """
    action_type = action_req.action_type
    payload = action_req.payload

    if action_type in ("check_soil", "inspect_leaves", "irrigation", "task", "farm_activity"):
        notes = action_req.notes or f"Completed '{action_type}' from VillageNova AI recommendation."
        res = await dispatcher.execute_tool(
            "execute_quick_farm_action",
            {
                "user_id": current_user.user_id,
                "action_type": action_type,
                "notes": notes,
            }
        )
        merged_result = dict(res.data or {})
        progress_pct = merged_result.get("progress", {}).get("percentage")
        pct_suffix = f" Weekly progress: {progress_pct}%." if progress_pct is not None else ""
        return APIResponse(
            data=ActionExecutionResponse(
                action_id=action_req.action_id,
                action_type=action_type,
                feedback_message=f"✓ Recorded '{action_type}' in your My Farm activity timeline.{pct_suffix}",
                action_status="completed",
                result_data=merged_result,
            )
        )

    elif action_type == "view_mandi":
        commodity = payload.get("commodity", "Soybean")
        market = payload.get("market", "Vikarabad")
        res = await dispatcher.execute_tool(
            "get_mandi_prices",
            {"commodity": commodity, "market": market}
        )
        return APIResponse(
            data=ActionExecutionResponse(
                action_id=action_req.action_id,
                action_type=action_type,
                feedback_message=f"Fetched live {commodity} rates for {market} APMC.",
                action_status="retrieved",
                result_data=res.data or {}
            )
        )

    elif action_type == "check_scheme":
        res_ctx = await build_resident_context(current_user.user_id, db)
        res = await dispatcher.execute_tool(
            "check_scheme_eligibility",
            {
                "land_acres": float(res_ctx.get("farm", {}).get("land_acres", 2.5)),
                "crop_name": res_ctx.get("crop", {}).get("crop_name", "Soybean"),
                "village": res_ctx.get("village", "Ananthagiri"),
                "roles": res_ctx.get("roles", ["farmer"]),
            },
        )
        return APIResponse(
            data=ActionExecutionResponse(
                action_id=action_req.action_id,
                action_type=action_type,
                feedback_message="Verified eligibility and compiled document requirements for Gram Panchayat.",
                action_status="verified",
                result_data=res.data or {}
            )
        )

    elif action_type == "set_reminder":
        res_ctx = await build_resident_context(current_user.user_id, db)
        scheme_code = payload.get("scheme_code") or payload.get("scheme_id") or "rythu_bharosa"
        days_before = int(payload.get("days_before_deadline", 7))
        lang = str(payload.get("language", "te"))
        channel = str(payload.get("channel", "push_and_voice"))
        res = await dispatcher.execute_tool(
            "schedule_scheme_deadline_reminder",
            {
                "scheme_code": scheme_code,
                "days_before_deadline": days_before,
                "language": lang,
                "channel": channel,
                "user_id": str(current_user.user_id),
                "resident_name": res_ctx.get("resident_name", "Ravi"),
            },
        )
        return APIResponse(
            data=ActionExecutionResponse(
                action_id=action_req.action_id,
                action_type=action_type,
                feedback_message=f"🔔 Voice & push deadline reminder scheduled for '{scheme_code}'.",
                action_status="scheduled",
                result_data=res.data or {},
            )
        )

    elif action_type == "track_scheme":
        from app.schemas.scheme import SchemeTrackRequest
        from app.services.reminders import scheme_tracking_service

        res_ctx = await build_resident_context(current_user.user_id, db)
        scheme_code = payload.get("scheme_code") or payload.get("scheme_id") or "rythu_bharosa"
        next_status = str(payload.get("status", "preparing_docs"))
        tracked = scheme_tracking_service.track_application(
            user_id=str(current_user.user_id),
            scheme_identifier=scheme_code,
            payload=SchemeTrackRequest(status=next_status, notes=payload.get("notes")),
            resident_name=res_ctx.get("resident_name", "Ravi"),
        )
        return APIResponse(
            data=ActionExecutionResponse(
                action_id=action_req.action_id,
                action_type=action_type,
                feedback_message=(
                    f"📋 Started tracking '{tracked.scheme_title}' ({tracked.status_label})."
                    if tracked
                    else f"Scheme '{scheme_code}' not found."
                ),
                action_status="tracked" if tracked else "not_found",
                result_data=tracked.model_dump(mode="json") if tracked else {},
            )
        )

    elif action_type == "cattle_deworming":
        res = await dispatcher.execute_tool(
            "get_deworming_schedule",
            {
                "species": str(payload.get("species", "buffalo")),
                "age_months": int(payload.get("age_months", 36)),
                "lactation_stage": str(payload.get("lactation_stage", "milking")),
                "last_deworming_date": payload.get("last_deworming_date"),
            },
        )
        return APIResponse(
            data=ActionExecutionResponse(
                action_id=action_req.action_id,
                action_type=action_type,
                feedback_message="💊 Compiled ICAR-IVRI species & pregnancy-safe deworming schedule.",
                action_status="retrieved",
                result_data=res.data or {},
            )
        )

    elif action_type == "cattle_feed":
        res = await dispatcher.execute_tool(
            "get_seasonal_feed_guidance",
            {
                "species": str(payload.get("species", "buffalo")),
                "lactation_stage": str(payload.get("lactation_stage", "milking")),
                "daily_milk_liters": float(payload.get("daily_milk_liters", 8.5)),
                "season": str(payload.get("season", "monsoon_kharif")),
                "available_crop_residue": str(payload.get("available_crop_residue", "Soybean")),
            },
        )
        return APIResponse(
            data=ActionExecutionResponse(
                action_id=action_req.action_id,
                action_type=action_type,
                feedback_message="🌾 Calculated ICAR-NDRI balanced daily dairy feed & mineral ration.",
                action_status="retrieved",
                result_data=res.data or {},
            )
        )

    elif action_type == "vet_emergency":
        res_ctx = await build_resident_context(current_user.user_id, db)
        res = await dispatcher.execute_tool(
            "get_veterinary_emergency_contact",
            {
                "village": str(payload.get("village") or res_ctx.get("village", "Ananthagiri")),
                "district": str(payload.get("district") or res_ctx.get("district", "Vikarabad")),
                "symptom": payload.get("symptom"),
            },
        )
        return APIResponse(
            data=ActionExecutionResponse(
                action_id=action_req.action_id,
                action_type=action_type,
                feedback_message="🚑 Loaded 1962 Pashu Sanjeevani MVU emergency helpline & safe first-aid steps.",
                action_status="retrieved",
                result_data=res.data or {},
            )
        )

    elif action_type == "log_milk":
        from app.schemas.livestock import MilkYieldLogRequest
        from app.services.livestock import livestock_service

        entry = livestock_service.log_milk_yield(
            user_id=str(current_user.user_id),
            payload=MilkYieldLogRequest(
                livestock_id=payload.get("livestock_id"),
                milk_liters=float(payload.get("milk_liters", 4.5)),
                milking_session=str(payload.get("milking_session", "morning")),
                fat_percentage=(
                    float(payload["fat_percentage"])
                    if payload.get("fat_percentage") is not None
                    else None
                ),
                notes=action_req.notes or "Quick-logged via Cattle Specialist AI card",
            ),
        )
        return APIResponse(
            data=ActionExecutionResponse(
                action_id=action_req.action_id,
                action_type=action_type,
                feedback_message=(
                    f"🥛 Logged {entry.milk_liters} L ({entry.milking_session}) for {entry.animal_name} "
                    f"— Est. Vijaya Dairy payout: ₹{entry.estimated_payout_inr:.0f}."
                ),
                action_status="completed",
                result_data=entry.model_dump(mode="json"),
            )
        )

    elif action_type == "education_scholarships":
        res = await dispatcher.execute_tool(
            "match_student_scholarships",
            {
                "grade_level": str(payload.get("grade_level", "inter_12")),
                "family_income_inr": int(payload.get("family_income_inr", 150000)),
                "is_girl_student": bool(payload.get("is_girl_student", False)),
            },
        )
        return APIResponse(
            data=ActionExecutionResponse(
                action_id=action_req.action_id,
                action_type=action_type,
                feedback_message="🎓 Matched eligible central & Telangana rural scholarships from NSP & ePASS.",
                action_status="retrieved",
                result_data=res.data or {},
            )
        )

    elif action_type == "education_career_roadmap":
        res = await dispatcher.execute_tool(
            "get_rural_career_roadmap",
            {
                "grade_level": str(payload.get("grade_level", "inter_12")),
                "interest_area": str(payload.get("interest_area", "agriculture")),
            },
        )
        return APIResponse(
            data=ActionExecutionResponse(
                action_id=action_req.action_id,
                action_type=action_type,
                feedback_message="🚀 Loaded rural youth career & skill tracks (Agri-Polytechnic, Drone ITI & Dairy Tech).",
                action_status="retrieved",
                result_data=res.data or {},
            )
        )

    elif action_type == "education_exam_plan":
        res = await dispatcher.execute_tool(
            "get_exam_study_plan",
            {
                "target_exam": str(payload.get("target_exam", "TS POLYCET / Agri-Polytechnic")),
                "days_remaining": int(payload.get("days_remaining", 45)),
            },
        )
        return APIResponse(
            data=ActionExecutionResponse(
                action_id=action_req.action_id,
                action_type=action_type,
                feedback_message="📚 Built a practical daily rural study schedule and exam document checklist.",
                action_status="retrieved",
                result_data=res.data or {},
            )
        )

    elif action_type == "education_scholarship_remind":
        from app.schemas.education import ScholarshipReminderRequest
        from app.services.education import education_service

        res_ctx = await build_resident_context(current_user.user_id, db)
        code = str(payload.get("scholarship_code", "ts_epass_postmatric"))
        rem = education_service.schedule_scholarship_reminder(
            user_id=str(current_user.user_id),
            scholarship_code=code,
            payload=ScholarshipReminderRequest(
                days_before_deadline=int(payload.get("days_before_deadline", 7)),
                language=str(payload.get("language", "te")),
            ),
            resident_name=res_ctx.get("resident_name", "Ravi"),
        )
        return APIResponse(
            data=ActionExecutionResponse(
                action_id=action_req.action_id,
                action_type=action_type,
                feedback_message=f"🔊 Scheduled localized voice deadline reminder for '{rem.scholarship_title}'.",
                action_status="scheduled",
                result_data=rem.model_dump(mode="json"),
            )
        )

    elif action_type == "play_voice_response":
        res = await dispatcher.execute_tool(
            "synthesize_voice_advisory",
            {
                "text": str(payload.get("text") or "Namaskaram! Your VillageNova update is ready."),
                "language": str(payload.get("language", "te")),
                "speaker": str(payload.get("speaker", "auto")),
            },
        )
        return APIResponse(
            data=ActionExecutionResponse(
                action_id=action_req.action_id,
                action_type=action_type,
                feedback_message="🔊 Synthesized localized voice response via Bhashini / WAV TTS.",
                action_status="synthesized",
                result_data=res.data or {},
            )
        )

    elif action_type == "view_bulletin":
        cat = payload.get("category")
        res = await dispatcher.execute_tool(
            "get_village_updates",
            {"category": cat, "language": "en"}
        )
        return APIResponse(
            data=ActionExecutionResponse(
                action_id=action_req.action_id,
                action_type=action_type,
                feedback_message="Fetched verified Gram Panchayat & community broadcasts.",
                action_status="retrieved",
                result_data=res.data or {}
            )
        )

    elif action_type == "photo_observation":
        return APIResponse(
            data=ActionExecutionResponse(
                action_id=action_req.action_id,
                action_type=action_type,
                feedback_message="Camera diagnostic session initialized. Ready for leaf snapshot.",
                action_status="ready_for_capture",
                result_data={
                    "session_id": f"obs_sess_{action_req.action_id}",
                    "diagnostic_target": "Soybean Leaf Canopy (Yellow Mosaic / Whitefly)",
                    "guide": "Align leaf squarely in frame with good natural daylight."
                }
            )
        )

    else:
        # Generic action fallback
        return APIResponse(
            data=ActionExecutionResponse(
                action_id=action_req.action_id,
                action_type=action_type,
                feedback_message=f"Acknowledged action '{action_type}'.",
                action_status="acknowledged",
                result_data=payload
            )
        )

"""
VillageNova Week 20 API Routes:
Multilingual Voice-First Audio Pipeline (Bhashini ASR/TTS, Raju & Lakshmi Voice Studio,
End-to-End Voice Ask Round-Trip, and Audio Pipeline Stress Telemetry).
"""

import time

from fastapi import APIRouter, Depends, HTTPException, status
from sqlalchemy.ext.asyncio import AsyncSession

from app.agents.context_builder import build_resident_context
from app.agents.orchestrator import orchestrator
from app.core.database import get_db
from app.core.security import AuthenticatedResident, get_current_user
from app.schemas.common import APIResponse
from app.schemas.voice import (
    VoiceAskRequest,
    VoiceAskResponse,
    VoiceLanguagesResponse,
    VoiceStageTimingsOut,
    VoiceSynthesizeRequest,
    VoiceSynthesizeResponse,
    VoiceTelemetryResponse,
    VoiceTranscribeRequest,
    VoiceTranscribeResponse,
)
from app.services.bhashini_voice import bhashini_voice_service
from app.services.conversation import conversation_manager

router = APIRouter(prefix="/voice", tags=["Multilingual Voice & Bhashini Speech"])


@router.get("/languages", response_model=APIResponse[VoiceLanguagesResponse])
async def get_supported_voice_languages(
    current_user: AuthenticatedResident = Depends(get_current_user),
):
    """Lists supported Bhashini Indian languages, Raju/Lakshmi voice personas & demo phrases."""
    return APIResponse(data=bhashini_voice_service.get_languages())


@router.post("/transcribe", response_model=APIResponse[VoiceTranscribeResponse])
async def transcribe_voice_audio(
    payload: VoiceTranscribeRequest,
    current_user: AuthenticatedResident = Depends(get_current_user),
):
    """Transcribes resident speech audio via Bhashini ULCA ASR with regional fallback."""
    try:
        result = await bhashini_voice_service.transcribe(
            audio_base64=payload.audio_base64,
            language=payload.language,
            sample_transcript_hint=payload.sample_transcript_hint,
        )
    except ValueError as exc:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail=str(exc))
    return APIResponse(data=result)


@router.post("/synthesize", response_model=APIResponse[VoiceSynthesizeResponse])
async def synthesize_voice_speech(
    payload: VoiceSynthesizeRequest,
    current_user: AuthenticatedResident = Depends(get_current_user),
):
    """Synthesizes Raju or Lakshmi spoken guidance into playable WAV audio (cached)."""
    result = await bhashini_voice_service.synthesize(
        text=payload.text,
        language=payload.language,
        speaker=payload.speaker,
        speed=payload.speed,
    )
    return APIResponse(data=result)


@router.post("/ask", response_model=APIResponse[VoiceAskResponse])
async def voice_ask_roundtrip(
    payload: VoiceAskRequest,
    current_user: AuthenticatedResident = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    """
    Full Audio-In -> ASR -> Ask VillageNova AI Orchestrator -> Audio-Out (TTS) pipeline.
    Returns transcript, grounded AI advisory, executable action cards, and synthesized
    Raju/Lakshmi audio with per-stage latency profiling.
    """
    pipeline_start = time.perf_counter()

    # 1. ASR Transcription Stage
    try:
        asr_res = await bhashini_voice_service.transcribe(
            audio_base64=payload.audio_base64,
            language=payload.language,
            sample_transcript_hint=payload.transcript_override,
        )
    except ValueError as exc:
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail=str(exc))

    # 2. Context + AI Orchestrator Stage
    ai_start = time.perf_counter()
    context = await build_resident_context(
        current_user.user_id,
        db,
        profile_claims=current_user.profile_claims,
    )
    context["language"] = asr_res.detected_language

    session = conversation_manager.get_or_create_session(
        conversation_id=payload.conversation_id,
        user_id=current_user.user_id,
    )
    ai_response = await orchestrator.process_query(
        resident_context=context,
        user_message=asr_res.transcript,
        conversation_id=session.session_id,
    )
    conversation_manager.add_turn(
        conversation_id=session.session_id,
        user_id=current_user.user_id,
        user_message=asr_res.transcript,
        model_response=ai_response.message,
        actions=[a.model_dump() for a in ai_response.actions],
        sources=[s.model_dump() for s in ai_response.sources],
        why_advisory=ai_response.why_advisory,
    )
    ai_ms = max(1, int((time.perf_counter() - ai_start) * 1000))

    # 3. TTS Synthesis Stage (Auto-selects Raju or Lakshmi based on domain!)
    tts_res = await bhashini_voice_service.synthesize(
        text=ai_response.message,
        language=asr_res.detected_language,
        speaker=payload.speaker,
    )

    total_ms = max(1, int((time.perf_counter() - pipeline_start) * 1000))
    bhashini_voice_service.record_voice_ask_turn(total_ms)

    return APIResponse(
        data=VoiceAskResponse(
            conversation_id=session.session_id,
            transcript=asr_res.transcript,
            detected_language=asr_res.detected_language,
            asr_provider=asr_res.provider,
            speaker=tts_res.speaker,
            speaker_display_name=tts_res.speaker_display_name,
            spoken_summary=tts_res.localized_script,
            audio_base64=tts_res.audio_base64,
            audio_mime_type=tts_res.mime_type,
            audio_duration_ms=tts_res.duration_ms,
            tts_provider=tts_res.provider,
            tts_cached=tts_res.cached,
            ai_message=ai_response.message,
            why_advisory=ai_response.why_advisory,
            actions=[a.model_dump() for a in ai_response.actions],
            sources=[s.model_dump() for s in ai_response.sources],
            follow_up_questions=ai_response.follow_up_questions,
            stage_timings_ms=VoiceStageTimingsOut(
                asr_ms=asr_res.latency_ms,
                ai_ms=ai_ms,
                tts_ms=tts_res.latency_ms,
                total_ms=total_ms,
            ),
        )
    )


@router.get("/stats", response_model=APIResponse[VoiceTelemetryResponse])
async def get_voice_pipeline_stats(
    current_user: AuthenticatedResident = Depends(get_current_user),
):
    """Returns audio endpoint telemetry, TTS cache hit ratio, and p50/p95 latency metrics."""
    return APIResponse(data=bhashini_voice_service.get_telemetry())

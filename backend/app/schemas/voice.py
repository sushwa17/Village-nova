"""
VillageNova Week 20 Pydantic v2 Schemas:
Multilingual Voice-First Audio Pipeline (Bhashini ASR/TTS, Raju & Lakshmi Voice Personas,
End-to-End Voice Ask Round-Trip, and Audio Pipeline Latency Telemetry).
"""

from typing import Any, Dict, List, Optional
from pydantic import BaseModel, Field


class VoiceLanguageOptionOut(BaseModel):
    code: str
    name: str
    native_name: str
    bhashini_source_code: str
    asr_supported: bool = True
    tts_supported: bool = True
    raju_voice_label: str
    lakshmi_voice_label: str
    sample_prompts: List[str] = Field(default_factory=list)


class VoiceLanguagesResponse(BaseModel):
    default_language: str = "te"
    bhashini_live_configured: bool = False
    supported_languages: List[VoiceLanguageOptionOut] = Field(default_factory=list)


class VoiceTranscribeRequest(BaseModel):
    audio_base64: Optional[str] = Field(
        default=None,
        description="Base64-encoded audio payload (WAV/WebM/M4A/PCM)",
    )
    mime_type: str = Field(default="audio/wav", max_length=64)
    language: str = Field(default="te", max_length=16)
    duration_ms: int = Field(default=2400, ge=0, le=120000)
    sample_transcript_hint: Optional[str] = Field(
        default=None,
        max_length=500,
        description="Optional client Web Speech transcript or demo phrase hint",
    )


class VoiceTranscribeResponse(BaseModel):
    transcript: str
    detected_language: str
    confidence: float
    provider: str
    audio_bytes_received: int
    latency_ms: int


class VoiceSynthesizeRequest(BaseModel):
    text: str = Field(..., min_length=1, max_length=1200)
    language: str = Field(default="te", max_length=16)
    speaker: str = Field(
        default="auto",
        description="auto | raju | lakshmi",
    )
    speed: float = Field(default=1.0, ge=0.75, le=1.35)


class VoiceSynthesizeResponse(BaseModel):
    audio_base64: str
    mime_type: str = "audio/wav"
    duration_ms: int
    speaker: str
    speaker_display_name: str
    language: str
    localized_script: str
    provider: str
    cached: bool = False
    latency_ms: int


class VoiceAskRequest(BaseModel):
    audio_base64: Optional[str] = Field(default=None)
    mime_type: str = Field(default="audio/wav", max_length=64)
    transcript_override: Optional[str] = Field(default=None, max_length=1000)
    language: str = Field(default="te", max_length=16)
    speaker: str = Field(default="auto", description="auto | raju | lakshmi")
    conversation_id: Optional[str] = None
    duration_ms: int = Field(default=2500, ge=0, le=120000)


class VoiceStageTimingsOut(BaseModel):
    asr_ms: int
    ai_ms: int
    tts_ms: int
    total_ms: int


class VoiceAskResponse(BaseModel):
    conversation_id: str
    transcript: str
    detected_language: str
    asr_provider: str
    speaker: str
    speaker_display_name: str
    spoken_summary: str
    audio_base64: str
    audio_mime_type: str = "audio/wav"
    audio_duration_ms: int
    tts_provider: str
    tts_cached: bool = False
    ai_message: str
    why_advisory: Optional[str] = None
    actions: List[Dict[str, Any]] = Field(default_factory=list)
    sources: List[Dict[str, Any]] = Field(default_factory=list)
    follow_up_questions: List[str] = Field(default_factory=list)
    stage_timings_ms: VoiceStageTimingsOut


class VoiceTelemetryResponse(BaseModel):
    bhashini_live_configured: bool
    total_transcriptions: int
    total_syntheses: int
    total_voice_asks: int
    tts_cache_entries: int
    tts_cache_hits: int
    tts_cache_hit_rate_pct: float
    p50_latency_ms: float
    p95_latency_ms: float
    supported_languages_count: int

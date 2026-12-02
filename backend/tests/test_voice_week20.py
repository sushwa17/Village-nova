"""
VillageNova Week 20 Unit, Integration & Concurrent Audio Stress Tests:
Multilingual Voice-First Audio Pipeline (Bhashini ASR/TTS), Raju & Lakshmi Persona Routing,
Playable WAV PCM Binary Validation, AI Voice Tools, RLS Migration & 50-Request Stress Test.
"""

import asyncio
import base64
import os

import pytest
from httpx import ASGITransport, AsyncClient

from app.agents.dispatcher import dispatcher
from app.main import app
from app.services.bhashini_voice import (
    build_spoken_summary,
    select_voice_speaker,
    synthesize_pcm_wav_bytes,
)

HEADERS = {"Authorization": "Bearer demo-token-week20-voice"}


def test_week20_voice_migration_and_phase6_indexes_exist():
    migration_path = os.path.abspath(
        os.path.join(
            os.path.dirname(__file__),
            "..",
            "..",
            "supabase",
            "migrations",
            "20261222000000_week20_voice_bhashini_pipeline.sql",
        )
    )
    assert os.path.exists(migration_path), f"Missing Week 20 SQL migration at {migration_path}"
    with open(migration_path, "r", encoding="utf-8") as f:
        sql = f.read()
    for token in [
        "voice_sessions",
        "voice_audio_logs",
        "idx_voice_audio_logs_resident_created",
        "idx_notifications_resident_unread_created",
        "idx_tasks_resident_completed_created",
        "ENABLE ROW LEVEL SECURITY",
        "auth.uid() = resident_id",
    ]:
        assert token in sql


def test_voice_speaker_routing_and_wav_pcm_header_validity():
    sp_farm, _ = select_voice_speaker("Check Soybean moisture and FMD buffalo vaccination")
    assert sp_farm == "raju"

    sp_edu, _ = select_voice_speaker("Telangana ePASS scholarship deadline and Panchayat notice")
    assert sp_edu == "lakshmi"

    script_te = build_spoken_summary("Irrigate Soybean lightly tomorrow morning.", "te", "raju")
    assert script_te.startswith("నమస్కారం! రాజు")

    wav_raju, dur_raju = synthesize_pcm_wav_bytes(script_te, speaker="raju")
    wav_lakshmi, dur_lakshmi = synthesize_pcm_wav_bytes("PM-KISAN scholarship ready", speaker="lakshmi")
    assert wav_raju[:4] == b"RIFF" and wav_raju[8:12] == b"WAVE"
    assert wav_lakshmi[:4] == b"RIFF" and wav_lakshmi[8:12] == b"WAVE"
    assert dur_raju >= 500 and dur_lakshmi >= 500


@pytest.mark.asyncio
async def test_voice_languages_transcribe_synthesize_and_roundtrip_ask():
    sample_wav, _ = synthesize_pcm_wav_bytes("soybean check", speaker="raju")
    sample_b64 = base64.b64encode(sample_wav).decode("ascii")

    transport = ASGITransport(app=app)
    async with AsyncClient(transport=transport, base_url="http://test") as client:
        # 1. Supported Bhashini Languages
        lang_resp = await client.get("/v1/voice/languages", headers=HEADERS)
        assert lang_resp.status_code == 200
        langs = lang_resp.json()["data"]["supported_languages"]
        assert {item["code"] for item in langs} == {"te", "hi", "en", "kn", "mr", "ta"}

        # 2. Transcribe Audio (valid WAV + transcript hint)
        tr_resp = await client.post(
            "/v1/voice/transcribe",
            headers=HEADERS,
            json={
                "audio_base64": sample_b64,
                "language": "te",
                "sample_transcript_hint": "Which scholarships can a girl student in Inter apply for?",
            },
        )
        assert tr_resp.status_code == 200
        tr_data = tr_resp.json()["data"]
        assert tr_data["detected_language"] == "te"
        assert tr_data["audio_bytes_received"] == len(sample_wav)
        assert "scholarships" in tr_data["transcript"].lower()

        # 3. Invalid base64 returns 400 cleanly
        bad_tr = await client.post(
            "/v1/voice/transcribe",
            headers=HEADERS,
            json={"audio_base64": "!!!not-valid-base64!!!", "language": "te"},
        )
        assert bad_tr.status_code == 400

        # 4. Synthesize Speech + Verify LRU Cache Hit on Repeat
        synth_payload = {
            "text": "Telangana ePASS scholarship deadline closes on December 31.",
            "language": "te",
            "speaker": "auto",
        }
        s1 = await client.post("/v1/voice/synthesize", headers=HEADERS, json=synth_payload)
        assert s1.status_code == 200
        s1_data = s1.json()["data"]
        assert s1_data["speaker"] == "lakshmi"
        assert "లక్ష్మి" in s1_data["localized_script"]
        decoded_wav = base64.b64decode(s1_data["audio_base64"])
        assert decoded_wav[:4] == b"RIFF" and decoded_wav[8:12] == b"WAVE"

        s2 = await client.post("/v1/voice/synthesize", headers=HEADERS, json=synth_payload)
        assert s2.status_code == 200
        assert s2.json()["data"]["cached"] is True

        # 5. Full Audio-In -> ASR -> AI Orchestrator -> Audio-Out Round-Trip
        vask = await client.post(
            "/v1/voice/ask",
            headers=HEADERS,
            json={
                "audio_base64": sample_b64,
                "transcript_override": "Which scholarships can a girl student in Inter apply for?",
                "language": "te",
                "speaker": "auto",
            },
        )
        assert vask.status_code == 200
        vdata = vask.json()["data"]
        assert vdata["speaker"] == "lakshmi"
        assert "scholarship" in vdata["ai_message"].lower()
        assert len(vdata["actions"]) >= 2
        assert vdata["stage_timings_ms"]["total_ms"] >= 1
        assert base64.b64decode(vdata["audio_base64"])[:4] == b"RIFF"


@pytest.mark.asyncio
async def test_voice_ai_tools_and_concurrent_audio_stress_test():
    # 1. Verify Voice tools are registered in ToolDispatcher
    tool_names = {t.name for t in dispatcher.list_tools()}
    assert {"get_bhashini_voice_capabilities", "synthesize_voice_advisory"}.issubset(tool_names)

    synth_tool = await dispatcher.execute_tool(
        "synthesize_voice_advisory",
        {"text": "Check soybean soil moisture today.", "language": "hi", "speaker": "raju"},
    )
    assert synth_tool.success is True
    assert synth_tool.data["speaker"] == "raju"
    assert "राजू" in synth_tool.data["localized_script"]

    # 2. Execute play_voice_response Action Card via /v1/ask/action
    transport = ASGITransport(app=app)
    async with AsyncClient(transport=transport, base_url="http://test") as client:
        act_resp = await client.post(
            "/v1/ask/action",
            headers=HEADERS,
            json={
                "action_id": "voice_act_1",
                "action_type": "play_voice_response",
                "payload": {
                    "text": "Today's soybean mandi rate is 4850 per quintal.",
                    "language": "te",
                    "speaker": "raju",
                },
            },
        )
        assert act_resp.status_code == 200
        assert act_resp.json()["data"]["action_status"] == "synthesized"

        # 3. Phase 6 Audio Endpoint Stress Test: 50 Concurrent Requests
        prompts = [
            ("Check soybean leaves for yellow mosaic spots", "te", "raju"),
            ("Telangana ePASS scholarship documents checklist", "te", "lakshmi"),
            ("Buffalo FMD vaccination reminder", "hi", "raju"),
            ("PM-KISAN installment status check", "en", "lakshmi"),
            ("Agri-Drone Pilot ITI training details", "en", "lakshmi"),
        ]

        async def _hit_synth(idx: int):
            txt, lang, spk = prompts[idx % len(prompts)]
            r = await client.post(
                "/v1/voice/synthesize",
                headers=HEADERS,
                json={"text": txt, "language": lang, "speaker": spk},
            )
            return r.status_code

        statuses = await asyncio.gather(*[_hit_synth(i) for i in range(50)])
        assert all(code == 200 for code in statuses)

        # 4. Verify Audio Telemetry & p95 Latency
        stats_resp = await client.get("/v1/voice/stats", headers=HEADERS)
        assert stats_resp.status_code == 200
        stats = stats_resp.json()["data"]
        assert stats["total_syntheses"] >= 50
        assert stats["tts_cache_hits"] >= 40
        assert stats["tts_cache_hit_rate_pct"] >= 60.0
        assert stats["p95_latency_ms"] < 500.0

class VoiceLanguageModel {
  final String code;
  final String name;
  final String nativeName;
  final String rajuVoiceLabel;
  final String lakshmiVoiceLabel;
  final List<String> samplePrompts;

  const VoiceLanguageModel({
    required this.code,
    required this.name,
    required this.nativeName,
    required this.rajuVoiceLabel,
    required this.lakshmiVoiceLabel,
    required this.samplePrompts,
  });

  factory VoiceLanguageModel.fromJson(Map<String, dynamic> json) {
    return VoiceLanguageModel(
      code: json['code'] as String? ?? 'te',
      name: json['name'] as String? ?? 'Telugu',
      nativeName: json['native_name'] as String? ?? 'తెలుగు',
      rajuVoiceLabel: json['raju_voice_label'] as String? ?? 'Raju',
      lakshmiVoiceLabel: json['lakshmi_voice_label'] as String? ?? 'Lakshmi',
      samplePrompts: (json['sample_prompts'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
    );
  }
}

class VoiceStageTimingsModel {
  final int asrMs;
  final int aiMs;
  final int ttsMs;
  final int totalMs;

  const VoiceStageTimingsModel({
    required this.asrMs,
    required this.aiMs,
    required this.ttsMs,
    required this.totalMs,
  });

  factory VoiceStageTimingsModel.fromJson(Map<String, dynamic> json) {
    return VoiceStageTimingsModel(
      asrMs: (json['asr_ms'] as num?)?.toInt() ?? 12,
      aiMs: (json['ai_ms'] as num?)?.toInt() ?? 18,
      ttsMs: (json['tts_ms'] as num?)?.toInt() ?? 9,
      totalMs: (json['total_ms'] as num?)?.toInt() ?? 39,
    );
  }
}

class VoiceSynthesizeResultModel {
  final String audioBase64;
  final String mimeType;
  final int durationMs;
  final String speaker;
  final String speakerDisplayName;
  final String language;
  final String localizedScript;
  final String provider;
  final bool cached;
  final int latencyMs;

  const VoiceSynthesizeResultModel({
    required this.audioBase64,
    required this.mimeType,
    required this.durationMs,
    required this.speaker,
    required this.speakerDisplayName,
    required this.language,
    required this.localizedScript,
    required this.provider,
    required this.cached,
    required this.latencyMs,
  });

  factory VoiceSynthesizeResultModel.fromJson(Map<String, dynamic> json) {
    return VoiceSynthesizeResultModel(
      audioBase64: json['audio_base64'] as String? ?? '',
      mimeType: json['mime_type'] as String? ?? 'audio/wav',
      durationMs: (json['duration_ms'] as num?)?.toInt() ?? 900,
      speaker: json['speaker'] as String? ?? 'raju',
      speakerDisplayName:
          json['speaker_display_name'] as String? ?? 'Raju • రాజు',
      language: json['language'] as String? ?? 'te',
      localizedScript: json['localized_script'] as String? ?? '',
      provider: json['provider'] as String? ?? 'villagenova-pcm-wav-tts',
      cached: json['cached'] as bool? ?? false,
      latencyMs: (json['latency_ms'] as num?)?.toInt() ?? 10,
    );
  }
}

class VoiceAskResultModel {
  final String conversationId;
  final String transcript;
  final String detectedLanguage;
  final String asrProvider;
  final String speaker;
  final String speakerDisplayName;
  final String spokenSummary;
  final String audioBase64;
  final int audioDurationMs;
  final String ttsProvider;
  final bool ttsCached;
  final String aiMessage;
  final String? whyAdvisory;
  final VoiceStageTimingsModel timings;

  const VoiceAskResultModel({
    required this.conversationId,
    required this.transcript,
    required this.detectedLanguage,
    required this.asrProvider,
    required this.speaker,
    required this.speakerDisplayName,
    required this.spokenSummary,
    required this.audioBase64,
    required this.audioDurationMs,
    required this.ttsProvider,
    required this.ttsCached,
    required this.aiMessage,
    this.whyAdvisory,
    required this.timings,
  });

  factory VoiceAskResultModel.fromJson(Map<String, dynamic> json) {
    return VoiceAskResultModel(
      conversationId: json['conversation_id'] as String? ?? '',
      transcript: json['transcript'] as String? ?? '',
      detectedLanguage: json['detected_language'] as String? ?? 'te',
      asrProvider: json['asr_provider'] as String? ?? 'bhashini-regional-fallback',
      speaker: json['speaker'] as String? ?? 'raju',
      speakerDisplayName:
          json['speaker_display_name'] as String? ?? 'Raju • రాజు',
      spokenSummary: json['spoken_summary'] as String? ?? '',
      audioBase64: json['audio_base64'] as String? ?? '',
      audioDurationMs: (json['audio_duration_ms'] as num?)?.toInt() ?? 900,
      ttsProvider: json['tts_provider'] as String? ?? 'villagenova-pcm-wav-tts',
      ttsCached: json['tts_cached'] as bool? ?? false,
      aiMessage: json['ai_message'] as String? ?? '',
      whyAdvisory: json['why_advisory'] as String?,
      timings: VoiceStageTimingsModel.fromJson(
        Map<String, dynamic>.from(json['stage_timings_ms'] as Map? ?? {}),
      ),
    );
  }
}

import 'dart:convert';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:villagenova/core/network/api_client.dart';
import 'package:villagenova/models/voice_model.dart';
import 'package:villagenova/providers/auth_provider.dart';

class VoiceState {
  final List<VoiceLanguageModel> languages;
  final String selectedLanguage;
  final String selectedSpeaker; // auto, raju, lakshmi
  final bool isRecording;
  final bool isProcessing;
  final bool isPlayingAudio;
  final String? playingMessageId;
  final VoiceAskResultModel? lastVoiceTurn;
  final String? errorMessage;

  const VoiceState({
    this.languages = const [],
    this.selectedLanguage = 'te',
    this.selectedSpeaker = 'auto',
    this.isRecording = false,
    this.isProcessing = false,
    this.isPlayingAudio = false,
    this.playingMessageId,
    this.lastVoiceTurn,
    this.errorMessage,
  });

  VoiceState copyWith({
    List<VoiceLanguageModel>? languages,
    String? selectedLanguage,
    String? selectedSpeaker,
    bool? isRecording,
    bool? isProcessing,
    bool? isPlayingAudio,
    String? playingMessageId,
    bool clearPlayingMessageId = false,
    VoiceAskResultModel? lastVoiceTurn,
    String? errorMessage,
    bool clearError = false,
  }) {
    return VoiceState(
      languages: languages ?? this.languages,
      selectedLanguage: selectedLanguage ?? this.selectedLanguage,
      selectedSpeaker: selectedSpeaker ?? this.selectedSpeaker,
      isRecording: isRecording ?? this.isRecording,
      isProcessing: isProcessing ?? this.isProcessing,
      isPlayingAudio: isPlayingAudio ?? this.isPlayingAudio,
      playingMessageId: clearPlayingMessageId
          ? null
          : (playingMessageId ?? this.playingMessageId),
      lastVoiceTurn: lastVoiceTurn ?? this.lastVoiceTurn,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class VoiceNotifier extends StateNotifier<VoiceState> {
  final ApiClient apiClient;
  final AudioPlayer _player = AudioPlayer();

  VoiceNotifier(this.apiClient)
      : super(const VoiceState(languages: _defaultLanguages)) {
    _player.onPlayerComplete.listen((_) {
      if (mounted) {
        state = state.copyWith(
          isPlayingAudio: false,
          clearPlayingMessageId: true,
        );
      }
    });
    fetchLanguages();
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  static const List<VoiceLanguageModel> _defaultLanguages = [
    VoiceLanguageModel(
      code: 'te',
      name: 'Telugu',
      nativeName: 'తెలుగు',
      rajuVoiceLabel: 'రాజు (పొలం మిత్రుడు)',
      lakshmiVoiceLabel: 'లక్ష్మి (గ్రామ సహాయకురాలు)',
      samplePrompts: [
        'ఈరోజు నా సోయాబీన్ పొలంలో ఏమి చేయాలి?',
        '10వ తరగతి & ఇంటర్ విద్యార్థులకు స్కాలర్‌షిప్‌లు చెప్పండి',
        'గేదెకు FMD టీకా ఎప్పుడు వేయించాలి?',
      ],
    ),
    VoiceLanguageModel(
      code: 'hi',
      name: 'Hindi',
      nativeName: 'हिन्दी',
      rajuVoiceLabel: 'राजू (खेती साथी)',
      lakshmiVoiceLabel: 'लक्ष्मी (योजना साथी)',
      samplePrompts: [
        'आज मेरे सोयाबीन खेत में क्या काम करना चाहिए?',
        'छात्रवृत्ति और एग्री-पॉलिटेक्निक की जानकारी दें',
        'भैंस का दूध बढ़ाने के लिए चारा क्या दें?',
      ],
    ),
    VoiceLanguageModel(
      code: 'en',
      name: 'English',
      nativeName: 'English',
      rajuVoiceLabel: 'Raju (Farm & Dairy)',
      lakshmiVoiceLabel: 'Lakshmi (Schemes & Learning)',
      samplePrompts: [
        'What should I do on my soybean farm today?',
        'Which scholarships can a girl student in Inter apply for?',
        'Check today\'s mandi prices and spray window',
      ],
    ),
    VoiceLanguageModel(
      code: 'kn',
      name: 'Kannada',
      nativeName: 'ಕನ್ನಡ',
      rajuVoiceLabel: 'ರಾಜು (ಕೃಷಿ ಮಿತ್ರ)',
      lakshmiVoiceLabel: 'ಲಕ್ಷ್ಮಿ (ಗ್ರಾಮ ಮಾರ್ಗದರ್ಶಿ)',
      samplePrompts: [
        'ಇಂದು ನನ್ನ ಹೊಲದಲ್ಲಿ ಯಾವ ಕೆಲಸ ಮಾಡಬೇಕು?',
        'ರೈತ ವಿದ್ಯಾರ್ಥಿಗಳಿಗೆ ವಿದ್ಯಾರ್ಥಿವೇತನ ಮಾಹಿತಿ ನೀಡಿ',
      ],
    ),
    VoiceLanguageModel(
      code: 'mr',
      name: 'Marathi',
      nativeName: 'मराठी',
      rajuVoiceLabel: 'राजू (शेती मित्र)',
      lakshmiVoiceLabel: 'लक्ष्मी (योजना मार्गदर्शक)',
      samplePrompts: [
        'आज माझ्या सोयाबीन शेतात काय काम करावे?',
        'विद्यार्थ्यांसाठी शिष्यवृत्ती माहिती सांगा',
      ],
    ),
    VoiceLanguageModel(
      code: 'ta',
      name: 'Tamil',
      nativeName: 'தமிழ்',
      rajuVoiceLabel: 'ராஜு (விவசாய நண்பர்)',
      lakshmiVoiceLabel: 'லட்சுமி (திட்ட வழிகாட்டி)',
      samplePrompts: [
        'இன்று என் வயலில் என்ன வேலை செய்ய வேண்டும்?',
        'மாணவர்களுக்கான கல்வி உதவித்தொகை விவரங்கள்',
      ],
    ),
  ];

  Future<void> fetchLanguages() async {
    try {
      final resp = await apiClient.dio.get('/voice/languages');
      if (resp.statusCode == 200 && resp.data['data'] != null) {
        final rawList =
            resp.data['data']['supported_languages'] as List<dynamic>? ?? [];
        if (rawList.isNotEmpty) {
          final parsed = rawList
              .map(
                (e) => VoiceLanguageModel.fromJson(
                  Map<String, dynamic>.from(e as Map),
                ),
              )
              .toList();
          state = state.copyWith(languages: parsed);
        }
      }
    } catch (_) {
      // Keep default languages cleanly offline
    }
  }

  void setLanguage(String code) {
    state = state.copyWith(selectedLanguage: code, clearError: true);
  }

  void setSpeaker(String speaker) {
    state = state.copyWith(selectedSpeaker: speaker, clearError: true);
  }

  void setRecording(bool recording) {
    state = state.copyWith(isRecording: recording, clearError: true);
  }

  Future<void> stopAudio() async {
    try {
      await _player.stop();
    } catch (_) {
      // Safe on web/headless
    }
    state = state.copyWith(isPlayingAudio: false, clearPlayingMessageId: true);
  }

  Future<void> playBase64Wav(String audioBase64, {String? messageId}) async {
    if (audioBase64.isEmpty) return;
    state = state.copyWith(
      isPlayingAudio: true,
      playingMessageId: messageId,
    );
    try {
      final bytes = base64Decode(audioBase64);
      await _player.stop();
      await _player.play(BytesSource(bytes));
      // Auto-reset indicator gracefully if browser blocks autoplay
      Future.delayed(const Duration(milliseconds: 1800), () {
        if (mounted && state.playingMessageId == messageId) {
          state = state.copyWith(
            isPlayingAudio: false,
            clearPlayingMessageId: true,
          );
        }
      });
    } catch (_) {
      if (mounted) {
        state = state.copyWith(
          isPlayingAudio: false,
          clearPlayingMessageId: true,
        );
      }
    }
  }

  Future<VoiceAskResultModel?> sendVoiceQuery({
    String? transcriptOverride,
    String? audioBase64,
    int durationMs = 2400,
  }) async {
    state = state.copyWith(
      isRecording: false,
      isProcessing: true,
      clearError: true,
    );
    try {
      final resp = await apiClient.dio.post(
        '/voice/ask',
        data: {
          if (audioBase64 != null) 'audio_base64': audioBase64,
          if (transcriptOverride != null && transcriptOverride.trim().isNotEmpty)
            'transcript_override': transcriptOverride.trim(),
          'language': state.selectedLanguage,
          'speaker': state.selectedSpeaker,
          'duration_ms': durationMs,
        },
      );
      if (resp.statusCode == 200 && resp.data['data'] != null) {
        final turn = VoiceAskResultModel.fromJson(
          Map<String, dynamic>.from(resp.data['data'] as Map),
        );
        state = state.copyWith(
          isProcessing: false,
          lastVoiceTurn: turn,
        );
        await playBase64Wav(turn.audioBase64, messageId: 'studio_last');
        return turn;
      }
    } catch (_) {
      // Resilient offline voice response fallback
    }

    final fallbackSpeaker =
        state.selectedSpeaker == 'lakshmi' ? 'lakshmi' : 'raju';
    final fallbackTurn = VoiceAskResultModel(
      conversationId: 'offline_voice',
      transcript:
          transcriptOverride ?? 'What should I do on my soybean farm today?',
      detectedLanguage: state.selectedLanguage,
      asrProvider: 'offline-fallback',
      speaker: fallbackSpeaker,
      speakerDisplayName:
          fallbackSpeaker == 'lakshmi' ? 'Lakshmi • లక్ష్మి' : 'Raju • రాజు',
      spokenSummary: fallbackSpeaker == 'lakshmi'
          ? 'నమస్కారం! లక్ష్మి చెప్తున్నాను: మీ స్కాలర్‌షిప్ మరియు పథకాల వివరాలు సిద్ధంగా ఉన్నాయి.'
          : 'నమస్కారం! రాజు చెప్తున్నాను: ఈరోజు సాయంత్రం వర్షం సూచన ఉంది — మందు పిచికారీ ఉదయమే పూర్తి చేయండి.',
      audioBase64: '',
      audioDurationMs: 1100,
      ttsProvider: 'offline-voice-script',
      ttsCached: false,
      aiMessage:
          'Check soil moisture before evening rain and inspect soybean leaves for yellow mosaic spots.',
      whyAdvisory: 'Offline voice fallback active — reconnect for live Bhashini audio.',
      timings: const VoiceStageTimingsModel(
        asrMs: 12,
        aiMs: 15,
        ttsMs: 8,
        totalMs: 35,
      ),
    );
    state = state.copyWith(isProcessing: false, lastVoiceTurn: fallbackTurn);
    return fallbackTurn;
  }

  Future<void> speakChatMessage({
    required String messageId,
    required String text,
  }) async {
    if (state.isPlayingAudio && state.playingMessageId == messageId) {
      await stopAudio();
      return;
    }
    state = state.copyWith(
      isPlayingAudio: true,
      playingMessageId: messageId,
    );
    try {
      final resp = await apiClient.dio.post(
        '/voice/synthesize',
        data: {
          'text': text,
          'language': state.selectedLanguage,
          'speaker': state.selectedSpeaker,
        },
      );
      if (resp.statusCode == 200 && resp.data['data'] != null) {
        final synth = VoiceSynthesizeResultModel.fromJson(
          Map<String, dynamic>.from(resp.data['data'] as Map),
        );
        await playBase64Wav(synth.audioBase64, messageId: messageId);
        return;
      }
    } catch (_) {
      // Safe fallback
    }
    if (mounted) {
      state = state.copyWith(
        isPlayingAudio: false,
        clearPlayingMessageId: true,
      );
    }
  }
}

final voiceProvider = StateNotifierProvider<VoiceNotifier, VoiceState>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return VoiceNotifier(apiClient);
});

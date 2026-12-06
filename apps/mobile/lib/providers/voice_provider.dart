import 'dart:convert';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:villagenova/core/network/api_client.dart';
import 'package:villagenova/core/voice/speech_bridge.dart';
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
  final String liveTranscript;
  final VoiceAskResultModel? lastVoiceTurn;
  final String? errorMessage;

  const VoiceState({
    this.languages = const [],
    this.selectedLanguage = 'en',
    this.selectedSpeaker = 'auto',
    this.isRecording = false,
    this.isProcessing = false,
    this.isPlayingAudio = false,
    this.playingMessageId,
    this.liveTranscript = '',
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
    String? liveTranscript,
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
      liveTranscript: liveTranscript ?? this.liveTranscript,
      lastVoiceTurn: lastVoiceTurn ?? this.lastVoiceTurn,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class VoiceNotifier extends StateNotifier<VoiceState> {
  final ApiClient apiClient;
  final AudioPlayer _player = AudioPlayer();

  VoiceNotifier(this.apiClient)
      : super(const VoiceState(languages: _defaultLanguages, selectedLanguage: 'en')) {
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
    PlatformSpeechBridge.stopListening();
    PlatformSpeechBridge.stopSpeaking();
    _player.dispose();
    super.dispose();
  }

  // English prioritized FIRST, followed by Telugu, Hindi, Tamil, Kannada, Marathi
  static const List<VoiceLanguageModel> _defaultLanguages = [
    VoiceLanguageModel(
      code: 'en',
      name: 'English',
      nativeName: 'English',
      rajuVoiceLabel: 'Raju (Farm & Weather)',
      lakshmiVoiceLabel: 'Lakshmi (Schemes & Learning)',
      samplePrompts: [
        'What is the live weather and spray advice for my village?',
        'Which Andhra Pradesh farmer schemes am I eligible for?',
        'How do I manage Black Thrips on Chilli or Blast on Paddy?',
      ],
    ),
    VoiceLanguageModel(
      code: 'te',
      name: 'Telugu',
      nativeName: 'తెలుగు',
      rajuVoiceLabel: 'రాజు (పొలం మిత్రుడు)',
      lakshmiVoiceLabel: 'లక్ష్మి (గ్రామ సహాయకురాలు)',
      samplePrompts: [
        'ఈరోజు నా గ్రామంలో వాతావరణం మరియు పంట పనులు ఏమిటి?',
        'ఆంధ్రప్రదేశ్ రైతు పథకాలు మరియు స్కాలర్‌షిప్‌లు చెప్పండి',
        'వరి మరియు మిరప ఆకుల మచ్చలకు పరిష్కారం ఏమిటి?',
      ],
    ),
    VoiceLanguageModel(
      code: 'hi',
      name: 'Hindi',
      nativeName: 'हिन्दी',
      rajuVoiceLabel: 'राजू (खेती साथी)',
      lakshmiVoiceLabel: 'लक्ष्मी (योजना साथी)',
      samplePrompts: [
        'आज मेरे गाँव का मौसम और फसल सलाह क्या है?',
        'किसान योजनाओं और छात्रवृत्ति की जानकारी दें',
        'धान और मिर्च के पत्तों पर धब्बों का इलाज क्या है?',
      ],
    ),
    VoiceLanguageModel(
      code: 'ta',
      name: 'Tamil',
      nativeName: 'தமிழ்',
      rajuVoiceLabel: 'ராஜு (விவசாய நண்பர்)',
      lakshmiVoiceLabel: 'லட்சுமி (திட்ட வழிகாட்டி)',
      samplePrompts: [
        'இன்று என் கிராமத்தின் வானிலை மற்றும் விவசாய ஆலோசனை என்ன?',
        'மாணவர்களுக்கான கல்வி உதவித்தொகை விவரங்கள்',
      ],
    ),
    VoiceLanguageModel(
      code: 'kn',
      name: 'Kannada',
      nativeName: 'ಕನ್ನಡ',
      rajuVoiceLabel: 'ರಾಜು (ಕೃಷಿ ಮಿತ್ರ)',
      lakshmiVoiceLabel: 'ಲಕ್ಷ್ಮಿ (ಗ್ರಾಮ ಮಾರ್ಗದರ್ಶಿ)',
      samplePrompts: [
        'ಇಂದು ನನ್ನ ಗ್ರಾಮದ ಹವಾಮಾನ ಮತ್ತು ಬೆಳೆ ಸಲಹೆ ಏನು?',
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
        'आज माझ्या गावातील हवामान आणि पीक सल्ला काय आहे?',
        'विद्यार्थ्यांसाठी शिष्यवृत्ती माहिती सांगा',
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
    } catch (_) {}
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

  /// Starts REAL live browser Web Speech Recognition in the selected language (English default).
  void startRealVoiceListening() {
    stopAudio();
    state = state.copyWith(
      isRecording: true,
      liveTranscript: '',
      clearError: true,
    );

    final started = PlatformSpeechBridge.startListening(
      languageCode: state.selectedLanguage,
      onResult: (transcript, isFinal) {
        if (!mounted) return;
        state = state.copyWith(liveTranscript: transcript, clearError: true);
        if (isFinal && transcript.trim().isNotEmpty) {
          PlatformSpeechBridge.stopListening();
          sendVoiceQuery(transcriptOverride: transcript.trim());
        }
      },
      onError: (err) {
        if (!mounted) return;
        state = state.copyWith(
          isRecording: false,
          errorMessage: err,
        );
      },
      onEnd: () {
        if (!mounted) return;
        final captured = state.liveTranscript.trim();
        if (state.isRecording && !state.isProcessing) {
          if (captured.isNotEmpty) {
            sendVoiceQuery(transcriptOverride: captured);
          } else {
            state = state.copyWith(isRecording: false);
          }
        }
      },
    );

    if (!started && mounted) {
      state = state.copyWith(isRecording: false);
    }
  }

  void stopRealVoiceListening() {
    PlatformSpeechBridge.stopListening();
    final captured = state.liveTranscript.trim();
    if (captured.isNotEmpty && !state.isProcessing) {
      sendVoiceQuery(transcriptOverride: captured);
    } else {
      state = state.copyWith(isRecording: false);
    }
  }

  Future<void> stopAudio() async {
    PlatformSpeechBridge.stopSpeaking();
    try {
      await _player.stop();
    } catch (_) {}
    state = state.copyWith(isPlayingAudio: false, clearPlayingMessageId: true);
  }

  Future<void> speakTextAloud(
    String text, {
    String? audioBase64Fallback,
    String? messageId,
  }) async {
    if (text.trim().isEmpty) return;
    state = state.copyWith(
      isPlayingAudio: true,
      playingMessageId: messageId,
    );

    // 1. Prefer real browser SpeechSynthesis so actual spoken words are heard!
    if (PlatformSpeechBridge.isSpeechSynthesisSupported) {
      final spoke = PlatformSpeechBridge.speak(
        text: text,
        languageCode: state.selectedLanguage,
        onDone: () {
          if (mounted && state.playingMessageId == messageId) {
            state = state.copyWith(
              isPlayingAudio: false,
              clearPlayingMessageId: true,
            );
          }
        },
      );
      if (spoke) return;
    }

    // 2. Fallback to WAV audio bytes if SpeechSynthesis isn't available
    if (audioBase64Fallback != null && audioBase64Fallback.isNotEmpty) {
      await playBase64Wav(audioBase64Fallback, messageId: messageId);
    } else if (mounted) {
      state = state.copyWith(isPlayingAudio: false, clearPlayingMessageId: true);
    }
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
      Future.delayed(const Duration(milliseconds: 2200), () {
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
    final effectiveTranscript = (transcriptOverride ?? state.liveTranscript).trim();
    if (effectiveTranscript.isEmpty && (audioBase64 == null || audioBase64.isEmpty)) {
      state = state.copyWith(
        isRecording: false,
        isProcessing: false,
        errorMessage: 'Please speak into the microphone or type your question below.',
      );
      return null;
    }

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
          if (effectiveTranscript.isNotEmpty) 'transcript_override': effectiveTranscript,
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
          liveTranscript: turn.transcript,
          lastVoiceTurn: turn,
        );
        await speakTextAloud(
          turn.aiMessage,
          audioBase64Fallback: turn.audioBase64,
          messageId: 'studio_last',
        );
        return turn;
      }
    } catch (e) {
      state = state.copyWith(
        isProcessing: false,
        errorMessage: 'Could not reach VillageNova AI. Please check your connection and try again.',
      );
      return null;
    }

    state = state.copyWith(isProcessing: false);
    return null;
  }

  Future<void> speakChatMessage({
    required String messageId,
    required String text,
  }) async {
    if (state.isPlayingAudio && state.playingMessageId == messageId) {
      await stopAudio();
      return;
    }
    await speakTextAloud(text, messageId: messageId);
  }
}

final voiceProvider = StateNotifierProvider<VoiceNotifier, VoiceState>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return VoiceNotifier(apiClient);
});

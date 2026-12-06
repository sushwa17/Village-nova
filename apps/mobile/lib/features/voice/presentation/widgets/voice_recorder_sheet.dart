import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:villagenova/core/theme/app_colors.dart';
import 'package:villagenova/core/voice/speech_bridge.dart';
import 'package:villagenova/providers/voice_provider.dart';
import 'package:villagenova/widgets/stitch_button.dart';

/// Clean, English-first Live Voice Assistant powered by real browser Web Speech Recognition,
/// Web Speech Synthesis, and the trained VillageNova AI backend.
Future<void> showRajuLakshmiVoiceStudio(
  BuildContext context, {
  Future<void> Function()? onOpenFullChat,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _VoiceAssistantSheet(onOpenFullChat: onOpenFullChat),
  );
}

class _VoiceAssistantSheet extends ConsumerStatefulWidget {
  final Future<void> Function()? onOpenFullChat;

  const _VoiceAssistantSheet({this.onOpenFullChat});

  @override
  ConsumerState<_VoiceAssistantSheet> createState() => _VoiceAssistantSheetState();
}

class _VoiceAssistantSheetState extends ConsumerState<_VoiceAssistantSheet> {
  final TextEditingController _manualController = TextEditingController();

  @override
  void dispose() {
    PlatformSpeechBridge.stopListening();
    _manualController.dispose();
    super.dispose();
  }

  void _toggleMic() {
    final notifier = ref.read(voiceProvider.notifier);
    final voiceState = ref.read(voiceProvider);
    if (voiceState.isRecording) {
      notifier.stopRealVoiceListening();
    } else {
      notifier.startRealVoiceListening();
    }
  }

  void _sendManual() {
    final txt = _manualController.text.trim();
    if (txt.isEmpty) return;
    _manualController.clear();
    ref.read(voiceProvider.notifier).sendVoiceQuery(transcriptOverride: txt);
  }

  @override
  Widget build(BuildContext context) {
    final voiceState = ref.watch(voiceProvider);
    final selectedLangObj = voiceState.languages.firstWhere(
      (l) => l.code == voiceState.selectedLanguage,
      orElse: () => voiceState.languages.first,
    );
    final lastTurn = voiceState.lastVoiceTurn;
    final maxHeight = MediaQuery.of(context).size.height * 0.88;

    return Container(
      constraints: BoxConstraints(maxHeight: maxHeight),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 10),
          Container(
            width: 42,
            height: 4,
            decoration: BoxDecoration(
              color: const Color(0xFFD1D5DB),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 12, 8),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE9F6EE),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.mic_rounded, color: AppColors.primaryGreen, size: 22),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Voice Assistant',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        'Live speech recognition — English first, plus Telugu & Indian languages',
                        style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () {
                    ref.read(voiceProvider.notifier).stopAudio();
                    PlatformSpeechBridge.stopListening();
                    Navigator.of(context).pop();
                  },
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Flexible(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                20,
                16,
                20,
                MediaQuery.of(context).viewInsets.bottom + 20,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Language Chips (English First!)
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: voiceState.languages.map((lang) {
                      final active = voiceState.selectedLanguage == lang.code;
                      return ChoiceChip(
                        label: Text(lang.code == 'en' ? 'English' : '${lang.name} (${lang.nativeName})'),
                        selected: active,
                        selectedColor: const Color(0xFFE9F6EE),
                        onSelected: (_) => ref.read(voiceProvider.notifier).setLanguage(lang.code),
                      );
                    }).toList(),
                  ),

                  const SizedBox(height: 18),

                  // Clean Live Microphone Console
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: voiceState.isRecording
                            ? const Color(0xFFEF4444)
                            : const Color(0xFFE2E8F0),
                        width: 1.5,
                      ),
                    ),
                    child: Column(
                      children: [
                        GestureDetector(
                          onTap: voiceState.isProcessing ? null : _toggleMic,
                          child: Container(
                            width: 76,
                            height: 76,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: voiceState.isRecording
                                  ? const Color(0xFFDC2626)
                                  : AppColors.primaryGreen,
                              boxShadow: [
                                BoxShadow(
                                  color: (voiceState.isRecording
                                          ? const Color(0xFFDC2626)
                                          : AppColors.primaryGreen)
                                      .withOpacity(0.28),
                                  blurRadius: 16,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: Center(
                              child: voiceState.isProcessing
                                  ? const SizedBox(
                                      width: 26,
                                      height: 26,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.6,
                                        color: Colors.white,
                                      ),
                                    )
                                  : Icon(
                                      voiceState.isRecording
                                          ? Icons.stop_rounded
                                          : Icons.mic_rounded,
                                      color: Colors.white,
                                      size: 34,
                                    ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          voiceState.isRecording
                              ? 'Listening in ${selectedLangObj.name}... Speak now (tap Stop when done)'
                              : voiceState.isProcessing
                                  ? 'Getting personalized answer...'
                                  : 'Tap Microphone to Speak (${selectedLangObj.name})',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        if (voiceState.liveTranscript.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: const Color(0xFFE5E7EB)),
                            ),
                            child: Text(
                              'Heard: "${voiceState.liveTranscript}"',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                        ],
                        if (voiceState.errorMessage != null) ...[
                          const SizedBox(height: 10),
                          Text(
                            voiceState.errorMessage!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFFB91C1C),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),

                  const SizedBox(height: 14),

                  // Direct Voice/Text Input Fallback
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _manualController,
                          onSubmitted: (_) => _sendManual(),
                          decoration: InputDecoration(
                            hintText: 'Or type any question here...',
                            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton.filled(
                        style: IconButton.styleFrom(backgroundColor: AppColors.primaryGreen),
                        onPressed: voiceState.isProcessing ? null : _sendManual,
                        icon: const Icon(Icons.send_rounded, color: Colors.white, size: 20),
                      ),
                    ],
                  ),

                  const SizedBox(height: 14),

                  // Quick Sample Questions
                  const Text(
                    'Quick Questions',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: selectedLangObj.samplePrompts.map((phrase) {
                      return ActionChip(
                        label: Text(phrase, style: const TextStyle(fontSize: 12)),
                        backgroundColor: const Color(0xFFF3F4F6),
                        onPressed: voiceState.isProcessing
                            ? null
                            : () => ref
                                .read(voiceProvider.notifier)
                                .sendVoiceQuery(transcriptOverride: phrase),
                      );
                    }).toList(),
                  ),

                  // AI Answer Card + Spoken Playback
                  if (lastTurn != null) ...[
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF0FDF4),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFBBF7D0)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.auto_awesome, size: 16, color: AppColors.primaryGreen),
                              const SizedBox(width: 6),
                              const Expanded(
                                child: Text(
                                  'VillageNova AI Answer',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.primaryGreenDark,
                                  ),
                                ),
                              ),
                              TextButton.icon(
                                onPressed: () {
                                  final notifier = ref.read(voiceProvider.notifier);
                                  if (voiceState.isPlayingAudio) {
                                    notifier.stopAudio();
                                  } else {
                                    notifier.speakTextAloud(
                                      lastTurn.aiMessage,
                                      audioBase64Fallback: lastTurn.audioBase64,
                                      messageId: 'studio_last',
                                    );
                                  }
                                },
                                icon: Icon(
                                  voiceState.isPlayingAudio
                                      ? Icons.stop_rounded
                                      : Icons.volume_up_rounded,
                                  size: 16,
                                ),
                                label: Text(voiceState.isPlayingAudio ? 'Stop' : 'Speak'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            lastTurn.aiMessage,
                            style: const TextStyle(
                              fontSize: 14,
                              height: 1.45,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  if (widget.onOpenFullChat != null) ...[
                    const SizedBox(height: 16),
                    StitchButton(
                      text: 'Open Full AI Chat',
                      icon: Icons.chat_bubble_outline_rounded,
                      height: 46,
                      onPressed: () {
                        ref.read(voiceProvider.notifier).stopAudio();
                        Navigator.of(context).pop();
                        widget.onOpenFullChat!();
                      },
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

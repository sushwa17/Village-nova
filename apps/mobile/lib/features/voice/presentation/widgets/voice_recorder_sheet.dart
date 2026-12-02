import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:villagenova/core/theme/app_colors.dart';
import 'package:villagenova/features/story_guide/raju_lakshmi_widgets.dart';
import 'package:villagenova/features/story_guide/story_guide_data.dart';
import 'package:villagenova/providers/voice_provider.dart';
import 'package:villagenova/widgets/depth_3d_widgets.dart';
import 'package:villagenova/widgets/stitch_button.dart';
import 'package:villagenova/widgets/stitch_chip.dart';

/// Launches the Week 20 Tactile 3D Raju & Lakshmi Multilingual Voice Studio
/// powered by the Bhashini ASR / TTS Audio Pipeline (/v1/voice/ask).
Future<void> showRajuLakshmiVoiceStudio(
  BuildContext context, {
  Future<void> Function()? onOpenFullChat,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _RajuLakshmiVoiceStudioSheet(
      onOpenFullChat: onOpenFullChat,
    ),
  );
}

class _RajuLakshmiVoiceStudioSheet extends ConsumerStatefulWidget {
  final Future<void> Function()? onOpenFullChat;

  const _RajuLakshmiVoiceStudioSheet({this.onOpenFullChat});

  @override
  ConsumerState<_RajuLakshmiVoiceStudioSheet> createState() =>
      _RajuLakshmiVoiceStudioSheetState();
}

class _RajuLakshmiVoiceStudioSheetState
    extends ConsumerState<_RajuLakshmiVoiceStudioSheet>
    with SingleTickerProviderStateMixin {
  late final AnimationController _waveController;
  Timer? _recordTimer;
  int _recordSeconds = 0;

  @override
  void initState() {
    super.initState();
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat();
  }

  @override
  void dispose() {
    _recordTimer?.cancel();
    _waveController.dispose();
    super.dispose();
  }

  void _toggleRecording() async {
    final notifier = ref.read(voiceProvider.notifier);
    final voiceState = ref.read(voiceProvider);

    if (voiceState.isRecording) {
      _recordTimer?.cancel();
      final elapsedMs = math.max(1200, _recordSeconds * 1000);
      _recordSeconds = 0;
      await notifier.sendVoiceQuery(durationMs: elapsedMs);
    } else {
      await notifier.stopAudio();
      setState(() => _recordSeconds = 0);
      notifier.setRecording(true);
      _recordTimer?.cancel();
      _recordTimer = Timer.periodic(const Duration(seconds: 1), (t) {
        if (!mounted) {
          t.cancel();
          return;
        }
        setState(() => _recordSeconds++);
        if (_recordSeconds >= 8) {
          t.cancel();
          notifier.sendVoiceQuery(durationMs: 8000);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final voiceState = ref.watch(voiceProvider);
    final selectedLangObj = voiceState.languages.firstWhere(
      (l) => l.code == voiceState.selectedLanguage,
      orElse: () => voiceState.languages.first,
    );
    final lastTurn = voiceState.lastVoiceTurn;
    final activeSpeaker = lastTurn?.speaker ??
        (voiceState.selectedSpeaker == 'lakshmi' ? 'lakshmi' : 'raju');
    final isRajuActive =
        voiceState.isRecording || activeSpeaker == 'raju' || lastTurn == null;
    final isLakshmiActive =
        voiceState.isRecording || activeSpeaker == 'lakshmi' || lastTurn == null;

    final maxHeight = MediaQuery.of(context).size.height * 0.90;

    return Container(
      constraints: BoxConstraints(maxHeight: maxHeight),
      decoration: const BoxDecoration(
        color: AppColors.backgroundLight,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(
          top: BorderSide(color: AppColors.secondaryGold, width: 2.5),
        ),
        boxShadow: [
          BoxShadow(
            color: Color(0x452A180C),
            blurRadius: 28,
            offset: Offset(0, -6),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle + Title Header
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 10, 12, 8),
            child: Column(
              children: [
                Container(
                  width: 44,
                  height: 4.5,
                  decoration: BoxDecoration(
                    color: AppColors.warmLip,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Tactile3DIconTile(
                      icon: Icons.graphic_eq_rounded,
                      size: 34,
                      iconSize: 18,
                      gradientColors: [Color(0xFF288250), Color(0xFF144B2D)],
                      lipColor: Color(0xFF0B301B),
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Bhashini Voice Companion',
                            style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w900,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Text(
                            'Speak in Telugu, Hindi, English & Regional Languages',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () {
                        ref.read(voiceProvider.notifier).stopAudio();
                        Navigator.of(context).pop();
                      },
                      icon: const Icon(Icons.close_rounded, size: 22),
                      color: AppColors.textSecondary,
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Scrollable Voice Studio Body
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. 3D Village Courtyard Stage with Animated Raju & Lakshmi
                  Container(
                    height: 182,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                        color: voiceState.isRecording
                            ? AppColors.terracotta
                            : const Color(0xFFDAB067),
                        width: 2,
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0xFFC29855),
                          offset: Offset(0, 4),
                          blurRadius: 0,
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.asset(
                            'assets/images/village_story_scene.png',
                            fit: BoxFit.cover,
                          ),
                          Container(
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Color(0x20FFF8E5),
                                  Color(0x18FBF1DA),
                                  Color(0x98F6E8CB),
                                ],
                              ),
                            ),
                          ),
                          // Live Status Pill cleanly in sky above characters
                          Positioned(
                            top: 8,
                            left: 0,
                            right: 0,
                            child: Center(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 11,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: voiceState.isRecording
                                      ? AppColors.emergencyAlert
                                      : voiceState.isPlayingAudio
                                          ? AppColors.primaryGreenDark
                                          : const Color(0xDC241B14),
                                  borderRadius: BorderRadius.circular(18),
                                ),
                                child: Text(
                                  voiceState.isRecording
                                      ? '● Listening (${selectedLangObj.nativeName}) • ${_recordSeconds}s'
                                      : voiceState.isProcessing
                                          ? 'Bhashini ASR + AI thinking...'
                                          : voiceState.isPlayingAudio
                                              ? '🔊 Speaking: ${lastTurn?.speakerDisplayName ?? "Raju & Lakshmi"}'
                                              : 'Tap Mic or a Phrase to Speak!',
                                  style: const TextStyle(
                                    color: Color(0xFFFFF4D1),
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            left: 12,
                            right: 12,
                            bottom: 6,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                AnimatedCharacterAvatar(
                                  character: StorySpeaker.raju,
                                  height: 106,
                                  isSpeaking: isRajuActive,
                                  showNameTag: true,
                                  lang: StoryGuideCatalog.normalizeLang(
                                    voiceState.selectedLanguage,
                                  ),
                                  onTap: () => ref
                                      .read(voiceProvider.notifier)
                                      .setSpeaker('raju'),
                                ),
                                AnimatedCharacterAvatar(
                                  character: StorySpeaker.lakshmi,
                                  height: 106,
                                  isSpeaking: isLakshmiActive,
                                  showNameTag: true,
                                  lang: StoryGuideCatalog.normalizeLang(
                                    voiceState.selectedLanguage,
                                  ),
                                  onTap: () => ref
                                      .read(voiceProvider.notifier)
                                      .setSpeaker('lakshmi'),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  // 2. Bhashini Language Selector (all 6 languages visible) + Voice Persona Selector
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: voiceState.languages.map((lang) {
                      return StitchSelectableChip(
                        label: '${lang.nativeName} (${lang.code.toUpperCase()})',
                        isSelected: voiceState.selectedLanguage == lang.code,
                        onSelected: () => ref
                            .read(voiceProvider.notifier)
                            .setLanguage(lang.code),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Text(
                        'Voice:',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            _personaPill('auto', 'Auto', voiceState.selectedSpeaker),
                            _personaPill('raju', 'Raju', voiceState.selectedSpeaker),
                            _personaPill('lakshmi', 'Lakshmi', voiceState.selectedSpeaker),
                          ],
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 14),

                  // 3. 3D Interactive Microphone + Animated Waveform Console
                  Depth3DCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    borderRadius: 20,
                    lipDepth: 4,
                    enableHoverTilt: false,
                    child: Column(
                      children: [
                        // 12-Bar Live Animated Audio Waveform
                        AnimatedBuilder(
                          animation: _waveController,
                          builder: (context, _) {
                            final active = voiceState.isRecording ||
                                voiceState.isPlayingAudio;
                            return SizedBox(
                              height: 36,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: List.generate(12, (idx) {
                                  final phase =
                                      (_waveController.value * 2 * math.pi) +
                                          (idx * 0.55);
                                  final h = active
                                      ? 10.0 + ((math.sin(phase) + 1) * 12.0)
                                      : 6.0 + (idx % 3) * 3.0;
                                  return Container(
                                    width: 5,
                                    height: h,
                                    margin: const EdgeInsets.symmetric(
                                      horizontal: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: voiceState.isRecording
                                          ? AppColors.terracotta
                                          : voiceState.isPlayingAudio
                                              ? AppColors.primaryGreen
                                              : AppColors.warmLip,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                  );
                                }),
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 12),
                        // Sculpted 3D Tap-to-Speak Mic Button
                        GestureDetector(
                          onTap:
                              voiceState.isProcessing ? null : _toggleRecording,
                          child: MouseRegion(
                            cursor: SystemMouseCursors.click,
                            child: Container(
                              width: 72,
                              height: 72,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: voiceState.isRecording
                                      ? const [
                                          Color(0xFFE04848),
                                          Color(0xFFB91C1C),
                                        ]
                                      : const [
                                          Color(0xFF288250),
                                          Color(0xFF144B2D),
                                        ],
                                ),
                                border: Border.all(
                                  color: const Color(0xFFF5C96B),
                                  width: 2.5,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: voiceState.isRecording
                                        ? const Color(0xFF7F1212)
                                        : const Color(0xFF0C331D),
                                    offset: const Offset(0, 4),
                                    blurRadius: 0,
                                  ),
                                ],
                              ),
                              child: Center(
                                child: voiceState.isProcessing
                                    ? const SizedBox(
                                        width: 26,
                                        height: 26,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.8,
                                          color: Colors.white,
                                        ),
                                      )
                                    : Icon(
                                        voiceState.isRecording
                                            ? Icons.stop_rounded
                                            : Icons.mic_rounded,
                                        color: Colors.white,
                                        size: 32,
                                      ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          voiceState.isRecording
                              ? 'Tap to Stop & Send Audio'
                              : voiceState.isProcessing
                                  ? 'Processing Bhashini Voice Pipeline...'
                                  : 'Tap Microphone to Speak (${selectedLangObj.nativeName})',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 12),

                  // 4. One-Tap Multilingual Spoken Demo Phrases
                  const Text(
                    'Or tap a quick spoken question:',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: selectedLangObj.samplePrompts.map((phrase) {
                      return GestureDetector(
                        onTap: voiceState.isProcessing
                            ? null
                            : () => ref
                                .read(voiceProvider.notifier)
                                .sendVoiceQuery(transcriptOverride: phrase),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.cardSurface,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.warmBorder),
                            boxShadow: const [
                              BoxShadow(
                                color: AppColors.warmLip,
                                offset: Offset(0, 2),
                                blurRadius: 0,
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.record_voice_over_rounded,
                                size: 14,
                                color: AppColors.primaryGreen,
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  phrase,
                                  style: const TextStyle(
                                    fontSize: 11.8,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),

                  // 5. Live Voice Response Card (ASR -> AI -> TTS Audio Playback + Timings)
                  if (lastTurn != null) ...[
                    const SizedBox(height: 14),
                    Depth3DCard(
                      padding: const EdgeInsets.all(14),
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFFEEF7F2), Color(0xFFDFEFE6)],
                      ),
                      borderColor: const Color(0xFFA2D2B6),
                      lipColor: const Color(0xFF79B492),
                      lipDepth: 4,
                      enableHoverTilt: false,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '🎙 Heard: "${lastTurn.transcript}"',
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              CircleAvatar(
                                radius: 13,
                                backgroundImage: AssetImage(
                                  lastTurn.speaker == 'lakshmi'
                                      ? 'assets/images/lakshmi_portrait.png'
                                      : 'assets/images/raju_portrait.png',
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  lastTurn.speakerDisplayName,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w900,
                                    color: AppColors.primaryGreenDark,
                                  ),
                                ),
                              ),
                              GestureDetector(
                                onTap: () {
                                  final notifier =
                                      ref.read(voiceProvider.notifier);
                                  if (voiceState.isPlayingAudio) {
                                    notifier.stopAudio();
                                  } else {
                                    notifier.playBase64Wav(
                                      lastTurn.audioBase64,
                                      messageId: 'studio_last',
                                    );
                                  }
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.primaryGreen,
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        voiceState.isPlayingAudio
                                            ? Icons.stop_rounded
                                            : Icons.volume_up_rounded,
                                        size: 14,
                                        color: Colors.white,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        voiceState.isPlayingAudio
                                            ? 'Stop'
                                            : 'Listen',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            lastTurn.spokenSummary,
                            style: const TextStyle(
                              fontSize: 13,
                              height: 1.42,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              _timingBadge('ASR ${lastTurn.timings.asrMs}ms'),
                              _timingBadge('AI ${lastTurn.timings.aiMs}ms'),
                              _timingBadge(
                                'TTS ${lastTurn.timings.ttsMs}ms${lastTurn.ttsCached ? " ⚡" : ""}',
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],

                  if (widget.onOpenFullChat != null) ...[
                    const SizedBox(height: 14),
                    StitchButton(
                      text: 'Open Full Chat with Raju & Lakshmi',
                      icon: Icons.chat_bubble_rounded,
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

  Widget _personaPill(String value, String label, String current) {
    final active = current == value;
    return GestureDetector(
      onTap: () => ref.read(voiceProvider.notifier).setSpeaker(value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: active ? AppColors.primaryGreen : AppColors.cardSurface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: active ? AppColors.primaryGreen : AppColors.warmBorder,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w800,
            color: active ? Colors.white : AppColors.textPrimary,
          ),
        ),
      ),
    );
  }

  Widget _timingBadge(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFB3DFC2)),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          color: AppColors.primaryGreenDark,
        ),
      ),
    );
  }
}

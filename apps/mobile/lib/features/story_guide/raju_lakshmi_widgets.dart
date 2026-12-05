import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:villagenova/core/theme/app_colors.dart';
import 'package:villagenova/features/story_guide/story_guide_data.dart';
import 'package:villagenova/widgets/depth_3d_widgets.dart';
import 'package:villagenova/widgets/stitch_button.dart';

/// Animated transparent character sprite for Raju (రాజు) or Lakshmi (లక్ష్మి).
/// Features continuous organic breathing float, subtle 3D perspective conversational sway,
/// warm speaking aura halo, and interactive tap-to-wave spring bounce!
class AnimatedCharacterAvatar extends StatefulWidget {
  final StorySpeaker character; // raju or lakshmi
  final double height;
  final bool isSpeaking;
  final bool showNameTag;
  final String lang;
  final VoidCallback? onTap;

  const AnimatedCharacterAvatar({
    super.key,
    required this.character,
    this.height = 128,
    this.isSpeaking = true,
    this.showNameTag = false,
    this.lang = 'en',
    this.onTap,
  });

  @override
  State<AnimatedCharacterAvatar> createState() =>
      _AnimatedCharacterAvatarState();
}

class _AnimatedCharacterAvatarState extends State<AnimatedCharacterAvatar>
    with TickerProviderStateMixin {
  late final AnimationController _idleController;
  late final AnimationController _tapController;

  @override
  void initState() {
    super.initState();
    // Slightly different period for Raju vs Lakshmi so they feel organically alive together
    final isRaju = widget.character == StorySpeaker.raju;
    _idleController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: isRaju ? 2700 : 3050),
    )..repeat();

    _tapController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );
  }

  @override
  void dispose() {
    _idleController.dispose();
    _tapController.dispose();
    super.dispose();
  }

  void _triggerBounce() {
    _tapController.forward(from: 0.0);
    widget.onTap?.call();
  }

  @override
  Widget build(BuildContext context) {
    final isRaju = widget.character == StorySpeaker.raju;
    final assetPath = isRaju
        ? 'assets/images/raju_guide.png'
        : 'assets/images/lakshmi_guide.png';
    final haloColor = isRaju
        ? const Color(0xFF2E8B57)
        : const Color(0xFFC6532D);

    return GestureDetector(
      onTap: _triggerBounce,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: AnimatedBuilder(
          animation: Listenable.merge([_idleController, _tapController]),
          builder: (context, child) {
            final t = _idleController.value * 2 * math.pi;
            final speakingAmp = widget.isSpeaking ? 1.0 : 0.45;
            final floatY = math.sin(t) * (widget.isSpeaking ? 4.5 : 2.2);
            final tiltZ = math.sin(t * 0.85) * 0.028 * speakingAmp;
            final tiltY = math.cos(t * 0.7) * 0.075 * speakingAmp;

            // Spring wave reaction on tap
            final tapT = _tapController.value;
            final tapBounce = math.sin(tapT * math.pi) * 0.10;
            final tapHop = -math.sin(tapT * math.pi) * 8.0;
            final tapWiggle = math.sin(tapT * 4 * math.pi) * (1 - tapT) * 0.08;

            final baseScale = widget.isSpeaking ? 1.03 : 0.92;
            final scale = baseScale + tapBounce;

            final matrix = Matrix4.identity()
              ..setEntry(3, 2, 0.0014)
              ..translate(0.0, floatY + tapHop)
              ..rotateY(tiltY)
              ..rotateZ(tiltZ + tapWiggle)
              ..scale(scale, scale);

            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Stack(
                  alignment: Alignment.bottomCenter,
                  clipBehavior: Clip.none,
                  children: [
                    // Warm 3D ground ellipse & speaking halo glow
                    Positioned(
                      bottom: 2,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 260),
                        width: widget.height * (widget.isSpeaking ? 0.76 : 0.60),
                        height: widget.height * 0.16,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(100),
                          color: widget.isSpeaking
                              ? haloColor.withOpacity(0.24)
                              : const Color(0x223B2412),
                          boxShadow: widget.isSpeaking
                              ? [
                                  BoxShadow(
                                    color: AppColors.secondaryAmber
                                        .withOpacity(0.45),
                                    blurRadius: 16,
                                    spreadRadius: 2,
                                  ),
                                ]
                              : null,
                        ),
                      ),
                    ),
                    // Animated character sprite
                    AnimatedOpacity(
                      duration: const Duration(milliseconds: 240),
                      opacity: widget.isSpeaking ? 1.0 : 0.80,
                      child: Transform(
                        alignment: Alignment.bottomCenter,
                        transform: matrix,
                        child: Image.asset(
                          assetPath,
                          height: widget.height,
                          fit: BoxFit.contain,
                          filterQuality: FilterQuality.medium,
                        ),
                      ),
                    ),
                  ],
                ),
                if (widget.showNameTag) ...[
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 2.5,
                    ),
                    decoration: BoxDecoration(
                      color: widget.isSpeaking
                          ? haloColor
                          : AppColors.cardSurface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: widget.isSpeaking
                            ? const Color(0xFFFFE08C)
                            : AppColors.warmBorder,
                        width: 1.2,
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x243B2412),
                          offset: Offset(0, 2),
                          blurRadius: 4,
                        ),
                      ],
                    ),
                    child: Text(
                      StoryGuideCatalog.shortSpeakerName(
                        widget.character,
                        widget.lang,
                      ),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: widget.isSpeaking
                            ? Colors.white
                            : AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Sleek dual-portrait interactive pill for AppBars ("Raju & Lakshmi").
/// Tapping opens the full interactive animated storytelling guide for the current screen.
class StoryGuideAppBarButton extends StatefulWidget {
  final StoryGuideScreenId screenId;
  final String lang;
  final Map<String, VoidCallback>? actionHandlers;
  final bool compact;

  const StoryGuideAppBarButton({
    super.key,
    required this.screenId,
    this.lang = 'en',
    this.actionHandlers,
    this.compact = false,
  });

  @override
  State<StoryGuideAppBarButton> createState() => _StoryGuideAppBarButtonState();
}

class _StoryGuideAppBarButtonState extends State<StoryGuideAppBarButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final normLang = StoryGuideCatalog.normalizeLang(widget.lang);
    final label = normLang == 'te'
        ? 'సహాయం'
        : normLang == 'hi'
            ? 'मदद'
            : 'Guide';

    return AnimatedBuilder(
      animation: _pulse,
      builder: (context, _) {
        final glow = 0.25 + (_pulse.value * 0.25);
        return Semantics(
          button: true,
          label: 'Open Raju and Lakshmi interactive guide',
          hint: 'Double tap to hear guided help for this screen',
          excludeSemantics: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => showRajuLakshmiStorySheet(
              context,
              screenId: widget.screenId,
              initialLang: normLang,
              actionHandlers: widget.actionHandlers,
            ),
            child: MouseRegion(
              cursor: SystemMouseCursors.click,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
                child: Center(
                  widthFactor: 1.0,
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: widget.compact ? 8 : 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFFFFF7E1), Color(0xFFFBE6B8)],
                      ),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: AppColors.secondaryGold,
                        width: 1.3,
                      ),
                      boxShadow: [
                        const BoxShadow(
                          color: Color(0xFFC88B2E),
                          offset: Offset(0, 2.5),
                          blurRadius: 0,
                        ),
                        BoxShadow(
                          color: AppColors.secondaryGold.withOpacity(glow),
                          offset: const Offset(0, 4),
                          blurRadius: 10,
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 38,
                          height: 24,
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Positioned(
                                left: 0,
                                child: _miniPortrait('assets/images/raju_portrait.png', AppColors.primaryGreen),
                              ),
                              Positioned(
                                left: 14,
                                child: _miniPortrait('assets/images/lakshmi_portrait.png', AppColors.terracotta),
                              ),
                            ],
                          ),
                        ),
                        if (!widget.compact) ...[
                          const SizedBox(width: 5),
                          Text(
                            label,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _miniPortrait(String asset, Color rim) {
    return Container(
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: rim, width: 1.5),
        color: AppColors.cardSurface,
      ),
      child: ClipOval(
        child: Image.asset(asset, fit: BoxFit.cover),
      ),
    );
  }
}

/// Inline 3D Storybook Companion Banner showing animated Raju or Lakshmi with a warm
/// speech bubble, language toggle (EN / తె / हि), tap-to-next tip, and "Full Story" button.
class StoryCompanionBanner extends StatefulWidget {
  final StoryGuideScreenId screenId;
  final String initialLang;
  final int initialStepIndex;
  final Map<String, VoidCallback>? actionHandlers;
  final bool showOpenGuideButton;

  const StoryCompanionBanner({
    super.key,
    required this.screenId,
    this.initialLang = 'en',
    this.initialStepIndex = 0,
    this.actionHandlers,
    this.showOpenGuideButton = true,
  });

  @override
  State<StoryCompanionBanner> createState() => _StoryCompanionBannerState();
}

class _StoryCompanionBannerState extends State<StoryCompanionBanner> {
  late String _lang;
  late int _stepIndex;

  @override
  void initState() {
    super.initState();
    _lang = StoryGuideCatalog.normalizeLang(widget.initialLang);
    _stepIndex = widget.initialStepIndex;
  }

  @override
  void didUpdateWidget(covariant StoryCompanionBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialStepIndex != widget.initialStepIndex) {
      _stepIndex = widget.initialStepIndex;
    }
    if (oldWidget.initialLang != widget.initialLang) {
      _lang = StoryGuideCatalog.normalizeLang(widget.initialLang);
    }
  }

  @override
  Widget build(BuildContext context) {
    final steps = StoryGuideCatalog.stepsFor(widget.screenId);
    final safeIdx = _stepIndex.clamp(0, steps.length - 1);
    final step = steps[safeIdx];
    final activeChar = step.speaker == StorySpeaker.lakshmi
        ? StorySpeaker.lakshmi
        : StorySpeaker.raju;
    final isRaju = activeChar == StorySpeaker.raju;

    final accentColor = isRaju ? AppColors.primaryGreen : AppColors.terracotta;
    final accentLip = isRaju ? AppColors.primaryGreenDark : AppColors.terracottaDark;
    final cardGradient = isRaju
        ? const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFF6FBF6), Color(0xFFE9F4EB)],
          )
        : const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFFF8F2), Color(0xFFFBECE0)],
          );

    return Depth3DCard(
      padding: const EdgeInsets.fromLTRB(12, 12, 14, 12),
      gradient: cardGradient,
      borderColor: accentColor.withOpacity(0.32),
      lipColor: accentLip.withOpacity(0.32),
      borderRadius: 20,
      lipDepth: 4,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Animated character popping smoothly on the left
              AnimatedCharacterAvatar(
                character: activeChar,
                height: 92,
                isSpeaking: true,
                lang: _lang,
                onTap: () {
                  if (steps.length > 1) {
                    setState(() => _stepIndex = (_stepIndex + 1) % steps.length);
                  }
                },
              ),
              const SizedBox(width: 10),
              // Warm illustrated speech bubble
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: accentColor,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              StoryGuideCatalog.speakerName(step.speaker, _lang),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        _LangMiniSwitcher(
                          selected: _lang,
                          onSelect: (l) => setState(() => _lang = l),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 240),
                      child: Column(
                        key: ValueKey('${widget.screenId}_${safeIdx}_$_lang'),
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            step.title(_lang),
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w900,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            step.message(_lang),
                            style: const TextStyle(
                              fontSize: 12,
                              height: 1.38,
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          // Bottom action bar: step dots + Next tip + Interactive Story Modal (Week 24 Wrap & >=48dp touch targets)
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            alignment: WrapAlignment.spaceBetween,
            children: [
              if (steps.length > 1)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ExcludeSemantics(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (int i = 0; i < steps.length; i++)
                            Container(
                              width: i == safeIdx ? 16 : 6,
                              height: 6,
                              margin: const EdgeInsets.only(right: 4),
                              decoration: BoxDecoration(
                                color: i == safeIdx
                                    ? accentColor
                                    : accentColor.withOpacity(0.28),
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    Semantics(
                      button: true,
                      label: 'Next story tip, ${safeIdx + 1} of ${steps.length}',
                      excludeSemantics: true,
                      child: InkWell(
                        onTap: () => setState(
                          () => _stepIndex = (_stepIndex + 1) % steps.length,
                        ),
                        borderRadius: BorderRadius.circular(12),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 44, minWidth: 48),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 10,
                            ),
                            child: Center(
                              widthFactor: 1.0,
                              child: Text(
                                _lang == 'te'
                                    ? 'తదుపరి చిట్కా →'
                                    : _lang == 'hi'
                                        ? 'अगला टिप →'
                                        : 'Next Tip →',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
                                  color: isRaju
                                      ? AppColors.primaryGreenDark
                                      : AppColors.terracottaDark,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              if (widget.showOpenGuideButton)
                Semantics(
                  button: true,
                  label: 'Open full Raju and Lakshmi story guide',
                  excludeSemantics: true,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => showRajuLakshmiStorySheet(
                      context,
                      screenId: widget.screenId,
                      initialLang: _lang,
                      actionHandlers: widget.actionHandlers,
                    ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 44, minWidth: 48),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.cardSurface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: accentColor.withOpacity(0.55),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ExcludeSemantics(
                              child: Icon(
                                Icons.menu_book_rounded,
                                size: 15,
                                color: isRaju
                                    ? AppColors.primaryGreenDark
                                    : AppColors.terracottaDark,
                              ),
                            ),
                            const SizedBox(width: 5),
                            Text(
                              _lang == 'te'
                                  ? 'పూర్తి కథ'
                                  : _lang == 'hi'
                                      ? 'पूरी कहानी'
                                      : 'Story Guide',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                                color: isRaju
                                    ? AppColors.primaryGreenDark
                                    : AppColors.terracottaDark,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Full-featured 3D Interactive Storytelling Modal Sheet featuring both animated
/// Raju and Lakshmi on a sunlit village stage, step-by-step explanations,
/// multilingual switcher (EN / తెలుగు / हिन्दी), and interactive "Ask a Quick Question" chips!
Future<void> showRajuLakshmiStorySheet(
  BuildContext context, {
  required StoryGuideScreenId screenId,
  String initialLang = 'en',
  Map<String, VoidCallback>? actionHandlers,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      return _RajuLakshmiStoryModal(
        screenId: screenId,
        initialLang: StoryGuideCatalog.normalizeLang(initialLang),
        actionHandlers: actionHandlers,
      );
    },
  );
}

class _RajuLakshmiStoryModal extends StatefulWidget {
  final StoryGuideScreenId screenId;
  final String initialLang;
  final Map<String, VoidCallback>? actionHandlers;

  const _RajuLakshmiStoryModal({
    required this.screenId,
    required this.initialLang,
    this.actionHandlers,
  });

  @override
  State<_RajuLakshmiStoryModal> createState() => _RajuLakshmiStoryModalState();
}

class _RajuLakshmiStoryModalState extends State<_RajuLakshmiStoryModal> {
  late String _lang;
  int _stepIdx = 0;
  QuickStoryTopic? _activeQuickTopic;

  @override
  void initState() {
    super.initState();
    _lang = widget.initialLang;
  }

  @override
  Widget build(BuildContext context) {
    final steps = StoryGuideCatalog.stepsFor(widget.screenId);
    final currentStep = _activeQuickTopic?.step ?? steps[_stepIdx];
    final rajuActive = currentStep.speaker == StorySpeaker.raju ||
        currentStep.speaker == StorySpeaker.both;
    final lakshmiActive = currentStep.speaker == StorySpeaker.lakshmi ||
        currentStep.speaker == StorySpeaker.both;
    final accent = currentStep.speaker == StorySpeaker.lakshmi
        ? AppColors.terracotta
        : AppColors.primaryGreen;

    final maxHeight = MediaQuery.of(context).size.height * 0.88;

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
          // Handle + Top Header
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 10, 14, 8),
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
                    const Icon(
                      Icons.auto_stories_rounded,
                      color: AppColors.terracotta,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _lang == 'te'
                            ? 'రాజు & లక్ష్మి కథా మార్గదర్శి'
                            : _lang == 'hi'
                                ? 'राजू और लक्ष्मी की कहानी गाइड'
                                : 'Raju & Lakshmi • Interactive Guide',
                        style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w900,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    _LangMiniSwitcher(
                      selected: _lang,
                      onSelect: (l) => setState(() => _lang = l),
                    ),
                    const SizedBox(width: 4),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      tooltip: 'Close Raju and Lakshmi guide',
                      icon: const Icon(Icons.close_rounded, size: 22),
                      color: AppColors.textSecondary,
                      constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Scrollable Stage + Dialogue + Interactive Topics
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 3D Sunlit Village Diorama Stage with BOTH Animated Raju & Lakshmi!
                  Container(
                    height: 204,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                        color: const Color(0xFFDAB067),
                        width: 2,
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0xFFC29855),
                          offset: Offset(0, 4),
                          blurRadius: 0,
                        ),
                        BoxShadow(
                          color: Color(0x283B2412),
                          offset: Offset(0, 10),
                          blurRadius: 16,
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          // Warm clean village courtyard backdrop
                          Image.asset(
                            'assets/images/village_story_scene.png',
                            fit: BoxFit.cover,
                            alignment: Alignment.center,
                          ),
                          // Subtle warm dawn glow vignette
                          Container(
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Color(0x28FFF9E6),
                                  Color(0x18FAF1DC),
                                  Color(0x99F4E4C3),
                                ],
                              ),
                            ),
                          ),
                          // Interactive Stage Hint Pill cleanly above heads
                          Positioned(
                            top: 8,
                            left: 0,
                            right: 0,
                            child: Center(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 3.5,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xDC241B14),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  _lang == 'te'
                                      ? 'రాజు లేదా లక్ష్మిని నొక్కి పలకరించండి!'
                                      : _lang == 'hi'
                                          ? 'राजू या लक्ष्मी पर टैप करें!'
                                          : 'Tap Raju or Lakshmi to wave!',
                                  style: const TextStyle(
                                    color: Color(0xFFFFF4D1),
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          // Animated Raju (left) & Animated Lakshmi (right)
                          Positioned(
                            left: 14,
                            right: 14,
                            bottom: 8,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                AnimatedCharacterAvatar(
                                  character: StorySpeaker.raju,
                                  height: 118,
                                  isSpeaking: rajuActive,
                                  showNameTag: true,
                                  lang: _lang,
                                ),
                                AnimatedCharacterAvatar(
                                  character: StorySpeaker.lakshmi,
                                  height: 118,
                                  isSpeaking: lakshmiActive,
                                  showNameTag: true,
                                  lang: _lang,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 14),

                  // 3D Speech Bubble Card
                  Depth3DCard(
                    padding: const EdgeInsets.all(16),
                    backgroundColor: AppColors.cardSurface,
                    borderColor: accent.withOpacity(0.45),
                    lipColor: accent.withOpacity(0.32),
                    borderRadius: 20,
                    lipDepth: 4,
                    enableHoverTilt: false,
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 220),
                      child: Column(
                        key: ValueKey(
                          '${_activeQuickTopic?.id ?? _stepIdx}_$_lang',
                        ),
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: accent,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Text(
                                  StoryGuideCatalog.speakerName(
                                    currentStep.speaker,
                                    _lang,
                                  ),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              const Spacer(),
                              if (_activeQuickTopic == null)
                                Semantics(
                                  label: 'Step ${_stepIdx + 1} of ${steps.length}',
                                  excludeSemantics: true,
                                  child: Text(
                                    '${_stepIdx + 1} / ${steps.length}',
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                )
                              else
                                Semantics(
                                  button: true,
                                  label: 'Back to story steps',
                                  excludeSemantics: true,
                                  child: InkWell(
                                    onTap: () =>
                                        setState(() => _activeQuickTopic = null),
                                    borderRadius: BorderRadius.circular(10),
                                    child: ConstrainedBox(
                                      constraints: const BoxConstraints(minHeight: 44, minWidth: 48),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                                        child: Center(
                                          widthFactor: 1.0,
                                          child: Text(
                                            _lang == 'te'
                                                ? '← కథకు తిరిగి'
                                                : _lang == 'hi'
                                                    ? '← कहानी पर लौटें'
                                                    : '← Back to Story',
                                            style: const TextStyle(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w800,
                                              color: AppColors.terracottaDark,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            currentStep.title(_lang),
                            style: const TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w900,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            currentStep.message(_lang),
                            style: const TextStyle(
                              fontSize: 13.5,
                              height: 1.48,
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 10),
                          // Highlighted practical tip pill
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFF7E5),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: const Color(0xFFE7CC93),
                              ),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(
                                  Icons.lightbulb_rounded,
                                  size: 16,
                                  color: AppColors.secondaryGold,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    currentStep.tip(_lang),
                                    style: const TextStyle(
                                      fontSize: 12,
                                      height: 1.38,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),

                          // Optional direct jump button ("Try This Now")
                          if (currentStep.actionKey != null &&
                              widget.actionHandlers != null &&
                              widget.actionHandlers![currentStep.actionKey!] !=
                                  null) ...[
                            const SizedBox(height: 12),
                            StitchButton(
                              text: currentStep.actionLabel(_lang) ?? 'Open',
                              icon: Icons.arrow_forward_rounded,
                              height: 46,
                              onPressed: () {
                                Navigator.of(context).pop();
                                widget
                                    .actionHandlers![currentStep.actionKey!]!();
                              },
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Step Navigation Buttons
                  if (_activeQuickTopic == null && steps.length > 1)
                    Row(
                      children: [
                        if (_stepIdx > 0)
                          Expanded(
                            child: StitchButton(
                              text: _lang == 'te'
                                  ? '← వెనుకకు'
                                  : _lang == 'hi'
                                      ? '← पिछला'
                                      : '← Back',
                              isSecondary: true,
                              height: 46,
                              onPressed: () => setState(() => _stepIdx--),
                            ),
                          ),
                        if (_stepIdx > 0) const SizedBox(width: 10),
                        Expanded(
                          flex: 2,
                          child: StitchButton(
                            text: _stepIdx < steps.length - 1
                                ? (_lang == 'te'
                                    ? 'తదుపరి అడుగు →'
                                    : _lang == 'hi'
                                        ? 'अगला कदम →'
                                        : 'Next Step →')
                                : (_lang == 'te'
                                    ? 'అర్థమైంది! ✓'
                                    : _lang == 'hi'
                                        ? 'समझ गया! ✓'
                                        : 'Got It, Let\'s Go! ✓'),
                            height: 46,
                            onPressed: () {
                              if (_stepIdx < steps.length - 1) {
                                setState(() => _stepIdx++);
                              } else {
                                Navigator.of(context).pop();
                              }
                            },
                          ),
                        ),
                      ],
                    )
                  else if (steps.length == 1 && _activeQuickTopic == null)
                    StitchButton(
                      text: _lang == 'te'
                          ? 'ధన్యవాదాలు, అర్థమైంది ✓'
                          : _lang == 'hi'
                              ? 'धन्यवाद, समझ गया ✓'
                              : 'Thanks Raju & Lakshmi ✓',
                      height: 46,
                      onPressed: () => Navigator.of(context).pop(),
                    ),

                  const SizedBox(height: 16),

                  // Interactive Quick Questions Section
                  Text(
                    _lang == 'te'
                        ? 'లేదా రాజు & లక్ష్మిని తక్షణమే అడగండి:'
                        : _lang == 'hi'
                            ? 'या राजू और लक्ष्मी से तुरंत पूछें:'
                            : 'Or Tap a Quick Question for Raju & Lakshmi:',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: StoryGuideCatalog.quickTopics.map((topic) {
                      final isSelected = _activeQuickTopic?.id == topic.id;
                      final isRajuTopic = topic.speaker == StorySpeaker.raju;
                      final color = isRajuTopic
                          ? AppColors.primaryGreen
                          : AppColors.terracottaDark;
                      return Semantics(
                        button: true,
                        selected: isSelected,
                        label: topic.chip(_lang),
                        excludeSemantics: true,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => setState(() {
                            _activeQuickTopic = isSelected ? null : topic;
                          }),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 11,
                              ),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? color
                                    : AppColors.cardSurface,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: isSelected ? color : AppColors.warmBorder,
                                  width: 1.3,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: isSelected
                                        ? color.withOpacity(0.4)
                                        : AppColors.warmLip,
                                    offset: const Offset(0, 2.5),
                                    blurRadius: 0,
                                  ),
                                ],
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  ExcludeSemantics(
                                    child: CircleAvatar(
                                      radius: 10,
                                      backgroundImage: AssetImage(
                                        isRajuTopic
                                            ? 'assets/images/raju_portrait.png'
                                            : 'assets/images/lakshmi_portrait.png',
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 7),
                                  Text(
                                    topic.chip(_lang),
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w800,
                                      color: isSelected
                                          ? Colors.white
                                          : AppColors.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LangMiniSwitcher extends StatelessWidget {
  final String selected;
  final ValueChanged<String> onSelect;

  const _LangMiniSwitcher({
    required this.selected,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    const items = [
      ('en', 'EN', 'English'),
      ('te', 'తె', 'Telugu'),
      ('hi', 'हि', 'Hindi'),
    ];
    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.warmBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: items.map((item) {
          final isSel = selected == item.$1;
          return Semantics(
            button: true,
            selected: isSel,
            label: 'Switch language to ${item.$3}',
            excludeSemantics: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onSelect(item.$1),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                child: Container(
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: isSel ? AppColors.primaryGreen : Colors.transparent,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Text(
                    item.$2,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: isSel ? Colors.white : AppColors.textPrimary,
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

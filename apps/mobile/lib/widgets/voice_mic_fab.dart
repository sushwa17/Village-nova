import 'package:flutter/material.dart';
import 'package:villagenova/core/theme/app_colors.dart';

/// Tactile 3D Floating Voice Companion Medallion (Week 23 Accessibility Hardened).
/// Supports TalkBack/VoiceOver double-tap, keyboard activation, live recording state labels,
/// and honors OS Reduce Motion preferences.
class VoiceMicFAB extends StatefulWidget {
  final VoidCallback onTap;
  final bool isRecording;

  const VoiceMicFAB({
    super.key,
    required this.onTap,
    this.isRecording = false,
  });

  @override
  State<VoiceMicFAB> createState() => _VoiceMicFABState();
}

class _VoiceMicFABState extends State<VoiceMicFAB>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;
  bool _pressed = false;
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _pulse.stop();
      _pulse.value = 0.0;
    } else if (!_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  void _activate() {
    if (_pressed) setState(() => _pressed = false);
    widget.onTap();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      button: true,
      toggled: widget.isRecording,
      label: widget.isRecording
          ? 'Stop voice recording'
          : 'Ask VillageNova by voice',
      hint: widget.isRecording
          ? 'Double tap to stop recording'
          : 'Double tap to speak your question in Telugu, Hindi, or English',
      excludeSemantics: true,
      child: FocusableActionDetector(
        onShowFocusHighlight: (v) => setState(() => _focused = v),
        actions: <Type, Action<Intent>>{
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              _activate();
              return null;
            },
          ),
        },
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _activate,
            onTapDown: (_) => setState(() => _pressed = true),
            onTapUp: (_) => setState(() => _pressed = false),
            onTapCancel: () => setState(() => _pressed = false),
            child: AnimatedBuilder(
              animation: _pulse,
              builder: (context, child) {
                final ringExpand = reduceMotion ? 0.0 : _pulse.value * 5.0;
                return AnimatedContainer(
                  duration: reduceMotion
                      ? Duration.zero
                      : const Duration(milliseconds: 100),
                  transform: Matrix4.translationValues(
                    0,
                    (_pressed && !reduceMotion) ? 3.0 : 0.0,
                    0,
                  ),
                  height: 66,
                  width: 66,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: widget.isRecording
                          ? const [Color(0xFFC81E1E), Color(0xFF991B1B)]
                          : const [Color(0xFF288250), Color(0xFF144B2D)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    border: Border.all(
                      color: _focused ? Colors.white : const Color(0xFFF5C96B),
                      width: _focused ? 3.2 : 2.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: widget.isRecording
                            ? const Color(0xFF6B1010)
                            : const Color(0xFF0C331D),
                        offset: Offset(0, _pressed ? 1.5 : 4.5),
                        blurRadius: 0,
                      ),
                      BoxShadow(
                        color: AppColors.primaryGreen.withOpacity(0.28),
                        blurRadius: 14 + ringExpand,
                        spreadRadius: reduceMotion ? 0.0 : _pulse.value * 1.5,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: child,
                );
              },
              child: Center(
                child: Icon(
                  widget.isRecording ? Icons.stop_rounded : Icons.mic_rounded,
                  color: Colors.white,
                  size: 30,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

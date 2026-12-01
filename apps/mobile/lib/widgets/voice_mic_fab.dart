import 'package:flutter/material.dart';
import 'package:villagenova/core/theme/app_colors.dart';

/// Tactile 3D Floating Voice Companion Medallion with warm brass-bevel ring and gentle breathing pulse.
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
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) {
          setState(() => _pressed = false);
          widget.onTap();
        },
        onTapCancel: () => setState(() => _pressed = false),
        child: AnimatedBuilder(
          animation: _pulse,
          builder: (context, child) {
            final ringExpand = _pulse.value * 5.0;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 100),
              transform: Matrix4.translationValues(0, _pressed ? 3.0 : 0.0, 0),
              height: 66,
              width: 66,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: widget.isRecording
                      ? const [Color(0xFFE04848), Color(0xFFB91C1C)]
                      : const [Color(0xFF288250), Color(0xFF144B2D)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                border: Border.all(
                  color: const Color(0xFFF5C96B),
                  width: 2.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: widget.isRecording
                        ? const Color(0xFF7F1212)
                        : const Color(0xFF0C331D),
                    offset: Offset(0, _pressed ? 1.5 : 4.5),
                    blurRadius: 0,
                  ),
                  BoxShadow(
                    color: AppColors.primaryGreen.withOpacity(0.28),
                    blurRadius: 14 + ringExpand,
                    spreadRadius: _pulse.value * 1.5,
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
    );
  }
}

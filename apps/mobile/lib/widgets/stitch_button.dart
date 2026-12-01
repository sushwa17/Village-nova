import 'package:flutter/material.dart';
import 'package:villagenova/core/theme/app_colors.dart';
import 'package:villagenova/core/theme/stitch_tokens.dart';

enum StitchButtonVariant {
  primary,
  secondary,
  gold,
  alert,
}

/// Tactile 3D Extruded Action Button.
/// Features a sculpted 3D bottom bevel lip, warm top specular gleam, and physical
/// push-down animation when pressed.
class StitchButton extends StatefulWidget {
  final String text;
  final VoidCallback? onPressed;
  final bool isLoading;
  final bool isSecondary;
  final StitchButtonVariant variant;
  final IconData? icon;
  final double height;

  const StitchButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.isLoading = false,
    this.isSecondary = false,
    this.variant = StitchButtonVariant.primary,
    this.icon,
    this.height = 52.0,
  });

  @override
  State<StitchButton> createState() => _StitchButtonState();
}

class _StitchButtonState extends State<StitchButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final enabled = !widget.isLoading && widget.onPressed != null;
    final isSec = widget.isSecondary || widget.variant == StitchButtonVariant.secondary;

    List<Color> grad;
    Color lipColor;
    Color borderColor;
    Color textColor;

    if (isSec) {
      grad = const [Color(0xFFFFFDF8), Color(0xFFF6EFE1)];
      lipColor = const Color(0xFFCBBBA2);
      borderColor = AppColors.primaryGreen;
      textColor = AppColors.primaryGreenDark;
    } else if (widget.variant == StitchButtonVariant.gold) {
      grad = const [Color(0xFFF8C54F), Color(0xFFD98A16)];
      lipColor = const Color(0xFF965B08);
      borderColor = const Color(0xFFFFE08C);
      textColor = AppColors.textPrimary;
    } else if (widget.variant == StitchButtonVariant.alert) {
      grad = const [Color(0xFFE04848), Color(0xFFB91C1C)];
      lipColor = const Color(0xFF7F1212);
      borderColor = const Color(0xFFFCA5A5);
      textColor = Colors.white;
    } else {
      grad = const [Color(0xFF288250), Color(0xFF175835)];
      lipColor = const Color(0xFF0E3921);
      borderColor = const Color(0xFF53B47E);
      textColor = Colors.white;
    }

    const lipDepth = 4.5;
    final dy = _pressed ? 3.5 : 0.0;
    final activeLip = _pressed ? 1.0 : lipDepth;

    return MouseRegion(
      cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      child: GestureDetector(
        onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
        onTapUp: enabled
            ? (_) {
                setState(() => _pressed = false);
                widget.onPressed?.call();
              }
            : null,
        onTapCancel: enabled ? () => setState(() => _pressed = false) : null,
        child: Padding(
          padding: const EdgeInsets.only(bottom: lipDepth),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 95),
            curve: Curves.easeOut,
            height: widget.height,
            width: double.infinity,
            transform: Matrix4.translationValues(0, dy, 0),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: enabled
                    ? grad
                    : const [Color(0xFFD1CFC9), Color(0xFFB8B4AC)],
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: enabled ? borderColor : const Color(0xFFB0ACA4),
                width: isSec ? 1.6 : 1.0,
              ),
              boxShadow: [
                BoxShadow(
                  color: enabled ? lipColor : const Color(0xFF9A968E),
                  offset: Offset(0, activeLip),
                  blurRadius: 0,
                ),
                BoxShadow(
                  color: enabled
                      ? lipColor.withOpacity(0.28)
                      : const Color(0x14000000),
                  offset: Offset(0, _pressed ? 3 : 8),
                  blurRadius: _pressed ? 6 : 16,
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Center(child: _buildChild(textColor)),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildChild(Color textColor) {
    if (widget.isLoading) {
      return SizedBox(
        height: 22,
        width: 22,
        child: CircularProgressIndicator(
          strokeWidth: 2.5,
          valueColor: AlwaysStoppedAnimation<Color>(textColor),
        ),
      );
    }

    if (widget.icon != null) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(widget.icon, size: 20, color: textColor),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              widget.text,
              overflow: TextOverflow.ellipsis,
              style: StitchTokens.bodyMedium.copyWith(
                fontSize: 15.5,
                fontWeight: FontWeight.w800,
                color: textColor,
                letterSpacing: 0.1,
              ),
            ),
          ),
        ],
      );
    }

    return Text(
      widget.text,
      overflow: TextOverflow.ellipsis,
      style: StitchTokens.bodyMedium.copyWith(
        fontSize: 15.5,
        fontWeight: FontWeight.w800,
        color: textColor,
        letterSpacing: 0.1,
      ),
    );
  }
}

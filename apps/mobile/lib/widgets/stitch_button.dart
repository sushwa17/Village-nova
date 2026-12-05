import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:villagenova/core/theme/app_colors.dart';
import 'package:villagenova/core/theme/stitch_tokens.dart';

enum StitchButtonVariant {
  primary,
  secondary,
  gold,
  alert,
}

/// Tactile 3D Extruded Action Button (Week 23 WCAG 2.1 AA / TalkBack / VoiceOver hardened).
/// Features a sculpted 3D bottom bevel lip, keyboard/switch focus support, >=48dp touch target,
/// and physical push-down animation when pressed.
class StitchButton extends StatefulWidget {
  final String text;
  final VoidCallback? onPressed;
  final bool isLoading;
  final bool isSecondary;
  final StitchButtonVariant variant;
  final IconData? icon;
  final double height;
  final String? semanticLabel;

  const StitchButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.isLoading = false,
    this.isSecondary = false,
    this.variant = StitchButtonVariant.primary,
    this.icon,
    this.height = 52.0,
    this.semanticLabel,
  });

  @override
  State<StitchButton> createState() => _StitchButtonState();
}

class _StitchButtonState extends State<StitchButton> {
  bool _pressed = false;
  bool _focused = false;

  void _triggerPress() {
    if (!widget.isLoading && widget.onPressed != null) {
      if (_pressed) setState(() => _pressed = false);
      widget.onPressed?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    final enabled = !widget.isLoading && widget.onPressed != null;
    final isSec = widget.isSecondary || widget.variant == StitchButtonVariant.secondary;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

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
      // WCAG AA >= 5.74:1 white text contrast on deep crimson gradient
      grad = const [Color(0xFFC81E1E), Color(0xFF991B1B)];
      lipColor = const Color(0xFF6B1010);
      borderColor = const Color(0xFFFCA5A5);
      textColor = Colors.white;
    } else {
      grad = const [Color(0xFF288250), Color(0xFF175835)];
      lipColor = const Color(0xFF0E3921);
      borderColor = const Color(0xFF53B47E);
      textColor = Colors.white;
    }

    // High-contrast ink when disabled so text/spinner remains >= 8:1 readable
    final effectiveTextColor = enabled ? textColor : AppColors.textPrimary;

    const lipDepth = 4.5;
    final dy = (_pressed && !reduceMotion) ? 3.5 : 0.0;
    final activeLip = _pressed ? 1.0 : lipDepth;
    final minHeight = math.max(48.0, widget.height);
    final label = widget.semanticLabel ??
        (widget.isLoading ? '${widget.text}, loading' : widget.text);

    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      child: FocusableActionDetector(
        enabled: enabled,
        onShowFocusHighlight: (v) => setState(() => _focused = v),
        actions: <Type, Action<Intent>>{
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              _triggerPress();
              return null;
            },
          ),
          ButtonActivateIntent: CallbackAction<ButtonActivateIntent>(
            onInvoke: (_) {
              _triggerPress();
              return null;
            },
          ),
        },
        child: MouseRegion(
          cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: enabled ? _triggerPress : null,
            onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
            onTapUp: enabled ? (_) => setState(() => _pressed = false) : null,
            onTapCancel: enabled ? () => setState(() => _pressed = false) : null,
            child: Padding(
              padding: const EdgeInsets.only(bottom: lipDepth),
              child: AnimatedContainer(
                duration: reduceMotion
                    ? Duration.zero
                    : const Duration(milliseconds: 95),
                curve: Curves.easeOut,
                constraints: BoxConstraints(minHeight: minHeight, minWidth: 48.0),
                width: double.infinity,
                transform: Matrix4.translationValues(0, dy, 0),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: enabled
                        ? grad
                        : const [Color(0xFFE0DDD6), Color(0xFFCBC7BE)],
                  ),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: _focused
                        ? AppColors.secondaryGold
                        : (enabled ? borderColor : const Color(0xFF9A958B)),
                    width: _focused ? 2.6 : (isSec ? 1.6 : 1.0),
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
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  child: Center(child: _buildChild(effectiveTextColor)),
                ),
              ),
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
          semanticsLabel: 'Loading ${widget.text}',
          valueColor: AlwaysStoppedAnimation<Color>(textColor),
        ),
      );
    }

    if (widget.icon != null) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          ExcludeSemantics(
            child: Icon(widget.icon, size: 20, color: textColor),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              widget.text,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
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
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      textAlign: TextAlign.center,
      style: StitchTokens.bodyMedium.copyWith(
        fontSize: 15.5,
        fontWeight: FontWeight.w800,
        color: textColor,
        letterSpacing: 0.1,
      ),
    );
  }
}

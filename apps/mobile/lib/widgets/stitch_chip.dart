import 'package:flutter/material.dart';
import 'package:villagenova/core/theme/app_colors.dart';

/// Tactile 3D Selectable Chip (Week 23 Accessibility Hardened).
/// Enforces >= 48x48dp touch targets, screen-reader `selected` state, and keyboard focus.
class StitchSelectableChip extends StatefulWidget {
  final String label;
  final String? emoji;
  final bool isSelected;
  final VoidCallback onSelected;

  const StitchSelectableChip({
    super.key,
    required this.label,
    this.emoji,
    required this.isSelected,
    required this.onSelected,
  });

  @override
  State<StitchSelectableChip> createState() => _StitchSelectableChipState();
}

class _StitchSelectableChipState extends State<StitchSelectableChip> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      button: true,
      selected: widget.isSelected,
      label: widget.label,
      excludeSemantics: true,
      child: FocusableActionDetector(
        onShowFocusHighlight: (v) => setState(() => _focused = v),
        actions: <Type, Action<Intent>>{
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              widget.onSelected();
              return null;
            },
          ),
        },
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.onSelected,
            child: AnimatedContainer(
              duration: reduceMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 160),
              curve: Curves.easeOutCubic,
              constraints: const BoxConstraints(minHeight: 48.0, minWidth: 48.0),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: widget.isSelected
                    ? const Color(0xFFDFF4E6)
                    : AppColors.cardSurface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: _focused
                      ? AppColors.secondaryGold
                      : (widget.isSelected
                          ? AppColors.primaryGreen
                          : AppColors.warmBorder),
                  width: _focused ? 2.2 : (widget.isSelected ? 1.8 : 1.2),
                ),
                boxShadow: [
                  BoxShadow(
                    color: widget.isSelected
                        ? const Color(0xFF1A5B36)
                        : AppColors.warmLip,
                    offset: Offset(0, widget.isSelected ? 3.0 : 2.5),
                    blurRadius: 0,
                  ),
                  const BoxShadow(
                    color: Color(0x163B2412),
                    offset: Offset(0, 5),
                    blurRadius: 8,
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (widget.emoji != null) ...[
                    ExcludeSemantics(
                      child: MediaQuery.withNoTextScaling(
                        child: Text(widget.emoji!, style: const TextStyle(fontSize: 16)),
                      ),
                    ),
                    const SizedBox(width: 6),
                  ],
                  Text(
                    widget.label,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: widget.isSelected ? FontWeight.w800 : FontWeight.w600,
                      color: widget.isSelected
                          ? AppColors.primaryGreenDark
                          : AppColors.textPrimary,
                    ),
                  ),
                  if (widget.isSelected) ...[
                    const SizedBox(width: 6),
                    const ExcludeSemantics(
                      child: Icon(
                        Icons.check_circle,
                        size: 16,
                        color: AppColors.primaryGreen,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

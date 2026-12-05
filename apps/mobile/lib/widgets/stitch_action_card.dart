import 'package:flutter/material.dart';
import 'package:villagenova/core/theme/stitch_tokens.dart';
import 'package:villagenova/widgets/stitch_badge.dart';

/// Google Stitch Action Card (Week 23 Accessibility & WCAG AA Contrast Hardened).
/// Tactile card component representing an actionable recommendation,
/// task trigger, or direct action button in Ask VillageNova and My Farm.
class StitchActionCard extends StatelessWidget {
  final String title;
  final String? subtitle;
  final String? icon;
  final String? badgeLabel;
  final StitchBadgeVariant badgeVariant;
  final VoidCallback? onTap;
  final bool isCompleted;

  const StitchActionCard({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.badgeLabel,
    this.badgeVariant = StitchBadgeVariant.neutral,
    this.onTap,
    this.isCompleted = false,
  });

  @override
  Widget build(BuildContext context) {
    final semanticSummary = [
      title,
      if (subtitle != null) subtitle!,
      if (badgeLabel != null) badgeLabel!,
      isCompleted ? 'Completed' : 'Pending',
    ].join(', ');

    return Semantics(
      button: onTap != null,
      checked: isCompleted,
      label: semanticSummary,
      excludeSemantics: true,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8.0),
        decoration: BoxDecoration(
          color: isCompleted ? StitchTokens.slate50 : Colors.white,
          borderRadius: BorderRadius.circular(StitchTokens.radiusMd),
          border: Border.all(
            color: isCompleted ? StitchTokens.slate200 : const Color(0xFFE2E8F0),
            width: 1.2,
          ),
          boxShadow: isCompleted ? null : StitchTokens.shadow2xs,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(StitchTokens.radiusMd),
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48.0),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 10.0),
                child: Row(
                  children: [
                    if (icon != null) ...[
                      ExcludeSemantics(
                        child: SizedBox(
                          width: 36,
                          height: 36,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: isCompleted
                                  ? StitchTokens.slate200
                                  : StitchTokens.slate100,
                              borderRadius: BorderRadius.circular(StitchTokens.radiusSm),
                              border: Border.all(color: StitchTokens.slate200),
                            ),
                            child: Center(
                              child: MediaQuery.withNoTextScaling(
                                child: Text(
                                  icon!,
                                  style: const TextStyle(fontSize: 18),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            title,
                            style: StitchTokens.bodyMedium.copyWith(
                              fontSize: 13.5,
                              decoration: isCompleted ? TextDecoration.lineThrough : null,
                              // WCAG AA >= 7.24:1 on slate50 even when completed
                              color: isCompleted
                                  ? StitchTokens.slate600
                                  : StitchTokens.slate900,
                            ),
                          ),
                          if (subtitle != null) ...[
                            const SizedBox(height: 2),
                            Text(
                              subtitle!,
                              style: StitchTokens.caption.copyWith(
                                color: StitchTokens.slate600,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (badgeLabel != null) ...[
                      StitchBadge(
                        label: badgeLabel!,
                        variant: badgeVariant,
                      ),
                      const SizedBox(width: 6),
                    ],
                    ExcludeSemantics(
                      child: Icon(
                        isCompleted ? Icons.check_circle : Icons.arrow_forward_ios,
                        size: isCompleted ? 18 : 12,
                        color: StitchTokens.green700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

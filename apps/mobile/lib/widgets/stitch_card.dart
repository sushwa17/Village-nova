import 'package:flutter/material.dart';
import 'package:villagenova/core/theme/app_colors.dart';
import 'package:villagenova/core/theme/stitch_tokens.dart';
import 'package:villagenova/widgets/depth_3d_widgets.dart';

enum StitchCardVariant {
  surface,
  green,
  gold,
  sky,
  alert,
  subtle,
}

/// Tactile 3D Surface Card used across Home, My Farm, My Livestock, My Village, Schemes, and Ask.
/// Upgrades all existing screens with warm sculpted 3D bevel lips, soft ambient shadows,
/// and subtle perspective press/hover response while remaining 100% API-compatible.
class StitchCard extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final Color? backgroundColor;
  final Color? borderColor;
  final double? borderRadius;
  final StitchCardVariant variant;
  final bool hasShadow;

  const StitchCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(16.0),
    this.backgroundColor,
    this.borderColor,
    this.borderRadius,
    this.variant = StitchCardVariant.surface,
    this.hasShadow = true,
  });

  Color _deriveLipColor(Color border) {
    final hsl = HSLColor.fromColor(border);
    return hsl.withLightness((hsl.lightness - 0.12).clamp(0.18, 0.82)).toColor();
  }

  @override
  Widget build(BuildContext context) {
    Color bg;
    Color border;
    Color lip;

    switch (variant) {
      case StitchCardVariant.green:
        bg = const Color(0xFFF1FBF4);
        border = const Color(0xFFB3DFC2);
        lip = const Color(0xFF8CCAA2);
        break;
      case StitchCardVariant.gold:
        bg = const Color(0xFFFFFBEB);
        border = const Color(0xFFF0D58B);
        lip = const Color(0xFFDAB659);
        break;
      case StitchCardVariant.sky:
        bg = const Color(0xFFF0F8FF);
        border = const Color(0xFFB5DCF5);
        lip = const Color(0xFF8EC5E8);
        break;
      case StitchCardVariant.alert:
        bg = StitchTokens.rose50;
        border = StitchTokens.rose200;
        lip = const Color(0xFFE5A4AE);
        break;
      case StitchCardVariant.subtle:
        bg = const Color(0xFFF7F1E5);
        border = AppColors.warmBorder;
        lip = AppColors.warmLip;
        break;
      case StitchCardVariant.surface:
        bg = AppColors.cardSurface;
        border = AppColors.warmBorder;
        lip = AppColors.warmLip;
    }

    final effectiveBg = backgroundColor ?? bg;
    final effectiveBorder = borderColor ?? border;
    final effectiveLip = borderColor != null ? _deriveLipColor(borderColor!) : lip;
    final radius = borderRadius ?? 20.0;

    if (!hasShadow) {
      return Container(
        decoration: BoxDecoration(
          color: effectiveBg,
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(color: effectiveBorder, width: 1.2),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(radius),
            onTap: onTap,
            child: Padding(padding: padding, child: child),
          ),
        ),
      );
    }

    return Depth3DCard(
      onTap: onTap,
      padding: padding,
      backgroundColor: effectiveBg,
      borderColor: effectiveBorder,
      lipColor: effectiveLip,
      borderRadius: radius,
      lipDepth: onTap != null ? 4.0 : 3.0,
      enableHoverTilt: onTap != null,
      child: child,
    );
  }
}

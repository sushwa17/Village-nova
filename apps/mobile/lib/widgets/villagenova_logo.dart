import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:villagenova/core/theme/app_colors.dart';

/// Hand-crafted VillageNova Heritage Crest Logo (CustomPainter).
/// Depicts a sculpted terracotta-and-brass medallion with a rising Deccan harvest sun,
/// traditional tiled Penkutillu village roof, contoured paddy terraces, and golden pathway —
/// crafted to feel authentically rural & timeless rather than a generic AI-sparkle icon.
class VillageNovaCrest extends StatefulWidget {
  final double size;
  final bool animateSun;

  const VillageNovaCrest({
    super.key,
    this.size = 86,
    this.animateSun = true,
  });

  @override
  State<VillageNovaCrest> createState() => _VillageNovaCrestState();
}

class _VillageNovaCrestState extends State<VillageNovaCrest>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!widget.animateSun || MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          return CustomPaint(
            painter: _VillageNovaCrestPainter(phase: _controller.value),
            size: Size.square(widget.size),
          );
        },
      ),
    );
  }
}

class _VillageNovaCrestPainter extends CustomPainter {
  final double phase;

  _VillageNovaCrestPainter({required this.phase});

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final center = Offset(size.width / 2, size.height / 2);
    final outerR = s * 0.47;
    final brassR = s * 0.425;
    final innerR = s * 0.375;

    // 1. 3D Sculpted Ground Shadow + Terracotta Pedestal Lip
    canvas.drawCircle(
      center.translate(0, s * 0.055),
      outerR,
      Paint()
        ..color = const Color(0x384A2410)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.06),
    );
    canvas.drawCircle(
      center.translate(0, s * 0.032),
      outerR,
      Paint()..color = const Color(0xFF7D2A10),
    );

    // 2. Sculpted Terracotta Outer Medallion Ring
    final terracottaPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color(0xFFDF6F42),
          Color(0xFFC24F2A),
          Color(0xFF8F3316),
        ],
      ).createShader(Rect.fromCircle(center: center, radius: outerR));
    canvas.drawCircle(center, outerR, terracottaPaint);

    // 3. Antique Brass Beveled Ring
    final brassPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color(0xFFFFE18C),
          Color(0xFFD99528),
          Color(0xFF986012),
        ],
      ).createShader(Rect.fromCircle(center: center, radius: brassR));
    canvas.drawCircle(center, brassR, brassPaint);

    // 4. Inner Sunlit Dawn Sky & Village Emblem (clipped inside medallion)
    final innerRect = Rect.fromCircle(center: center, radius: innerR);
    final innerClip = Path()..addOval(innerRect);

    canvas.save();
    canvas.clipPath(innerClip);

    // Warm morning sky gradient
    final skyPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFFFFF5D1),
          Color(0xFFFDE09B),
          Color(0xFFF5C16C),
        ],
      ).createShader(innerRect);
    canvas.drawRect(innerRect, skyPaint);

    // Subtle rotating harvest sun rays
    final sunCenter = Offset(center.dx, center.dy - s * 0.075);
    final rayPaint = Paint()
      ..color = const Color(0x55FFF7D6)
      ..strokeWidth = s * 0.024
      ..strokeCap = StrokeCap.round;
    const rayCount = 12;
    for (int i = 0; i < rayCount; i++) {
      final angle = (i * 2 * math.pi / rayCount) + (phase * 2 * math.pi);
      final p1 = sunCenter + Offset(math.cos(angle) * s * 0.145, math.sin(angle) * s * 0.145);
      final p2 = sunCenter + Offset(math.cos(angle) * s * 0.25, math.sin(angle) * s * 0.25);
      canvas.drawLine(p1, p2, rayPaint);
    }

    // Golden rising sun orb
    final sunPaint = Paint()
      ..shader = const RadialGradient(
        center: Alignment(-0.25, -0.25),
        colors: [Color(0xFFFFF4B8), Color(0xFFF5A623), Color(0xFFD97706)],
      ).createShader(Rect.fromCircle(center: sunCenter, radius: s * 0.135));
    canvas.drawCircle(sunCenter, s * 0.125, sunPaint);

    // Distant lush hill silhouette
    final farHill = Path()
      ..moveTo(center.dx - innerR, center.dy + s * 0.11)
      ..quadraticBezierTo(center.dx - s * 0.12, center.dy + s * 0.01, center.dx + innerR, center.dy + s * 0.12)
      ..lineTo(center.dx + innerR, center.dy + innerR)
      ..lineTo(center.dx - innerR, center.dy + innerR)
      ..close();
    canvas.drawPath(farHill, Paint()..color = const Color(0xFF43955E));

    // Traditional Penkutillu Terracotta-Tiled Homestead
    final roofBaseY = center.dy + s * 0.045;
    final roofPeakY = center.dy - s * 0.075;
    final roofHalfW = s * 0.205;

    // Cottage whitewashed walls
    final wallRect = Rect.fromLTRB(
      center.dx - s * 0.14,
      roofBaseY - s * 0.01,
      center.dx + s * 0.14,
      roofBaseY + s * 0.125,
    );
    canvas.drawRect(wallRect, Paint()..color = const Color(0xFFF8EEDB));

    // Doorway
    final doorRect = RRect.fromRectAndCorners(
      Rect.fromLTRB(
        center.dx - s * 0.042,
        roofBaseY + s * 0.025,
        center.dx + s * 0.042,
        roofBaseY + s * 0.125,
      ),
      topLeft: Radius.circular(s * 0.02),
      topRight: Radius.circular(s * 0.02),
    );
    canvas.drawRRect(doorRect, Paint()..color = const Color(0xFF703A1E));

    // Terracotta pitched tiled roof
    final roofPath = Path()
      ..moveTo(center.dx - roofHalfW, roofBaseY)
      ..lineTo(center.dx, roofPeakY)
      ..lineTo(center.dx + roofHalfW, roofBaseY)
      ..close();
    final roofPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFD96436), Color(0xFFA93B18)],
      ).createShader(Rect.fromLTRB(center.dx - roofHalfW, roofPeakY, center.dx + roofHalfW, roofBaseY));
    canvas.drawPath(roofPath, roofPaint);

    // Subtle tile ridge lines on roof
    final ridgePaint = Paint()
      ..color = const Color(0x555E1E0B)
      ..strokeWidth = math.max(1.0, s * 0.012);
    canvas.drawLine(
      Offset(center.dx - roofHalfW * 0.65, roofBaseY - s * 0.04),
      Offset(center.dx + roofHalfW * 0.65, roofBaseY - s * 0.04),
      ridgePaint,
    );
    canvas.drawLine(
      Offset(center.dx - roofHalfW * 0.34, roofBaseY - s * 0.08),
      Offset(center.dx + roofHalfW * 0.34, roofBaseY - s * 0.08),
      ridgePaint,
    );

    // Foreground contoured paddy fields (Left & Right terraces)
    final leftField = Path()
      ..moveTo(center.dx - innerR, center.dy + s * 0.105)
      ..quadraticBezierTo(center.dx - s * 0.06, center.dy + s * 0.085, center.dx + s * 0.05, center.dy + innerR)
      ..lineTo(center.dx - innerR, center.dy + innerR)
      ..close();
    canvas.drawPath(leftField, Paint()..color = const Color(0xFF2B7A4B));

    final rightField = Path()
      ..moveTo(center.dx + innerR, center.dy + s * 0.095)
      ..quadraticBezierTo(center.dx + s * 0.05, center.dy + s * 0.095, center.dx - s * 0.04, center.dy + innerR)
      ..lineTo(center.dx + innerR, center.dy + innerR)
      ..close();
    canvas.drawPath(rightField, Paint()..color = const Color(0xFF195834));

    // Warm golden dirt footpath curving toward village doorstep
    final pathWay = Path()
      ..moveTo(center.dx - s * 0.025, roofBaseY + s * 0.115)
      ..quadraticBezierTo(center.dx - s * 0.035, center.dy + s * 0.24, center.dx - s * 0.095, center.dy + innerR)
      ..lineTo(center.dx + s * 0.095, center.dy + innerR)
      ..quadraticBezierTo(center.dx + s * 0.035, center.dy + s * 0.24, center.dx + s * 0.025, roofBaseY + s * 0.115)
      ..close();
    canvas.drawPath(pathWay, Paint()..color = const Color(0xFFE7B662));

    // Hand-carved top-left specular gleam inside the glass/enamel crest
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: innerR * 0.92),
      -math.pi * 0.85,
      math.pi * 0.45,
      false,
      Paint()
        ..color = const Color(0x66FFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.026
        ..strokeCap = StrokeCap.round,
    );

    canvas.restore();

    // 5. Crisp Inner Engraved Brass Rim
    canvas.drawCircle(
      center,
      innerR,
      Paint()
        ..color = const Color(0xFF7A4B12)
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.4, s * 0.018),
    );
  }

  @override
  bool shouldRepaint(covariant _VillageNovaCrestPainter oldDelegate) {
    return oldDelegate.phase != phase;
  }
}

/// Editorial brand lockup pairing the sculpted VillageNova Heritage Crest
/// with warm hand-crafted typography (compact or hero layout).
class VillageNovaBrandLockup extends StatelessWidget {
  final bool compact;
  final bool showTeluguSubtitle;

  const VillageNovaBrandLockup({
    super.key,
    this.compact = false,
    this.showTeluguSubtitle = true,
  });

  @override
  Widget build(BuildContext context) {
    if (compact) {
      return Semantics(
        label: showTeluguSubtitle ? 'VillageNova, Grama Nova' : 'VillageNova',
        excludeSemantics: true,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const VillageNovaCrest(size: 38, animateSun: false),
            const SizedBox(width: 9),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: 'Village',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                          color: AppColors.textPrimary,
                          letterSpacing: -0.4,
                        ),
                      ),
                      TextSpan(
                        text: 'Nova',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                          color: AppColors.terracottaDark,
                          letterSpacing: -0.4,
                        ),
                      ),
                    ],
                  ),
                ),
                if (showTeluguSubtitle)
                  const Text(
                    'గ్రామ నోవా',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primaryGreenDark,
                      letterSpacing: 0.4,
                    ),
                  ),
              ],
            ),
          ],
        ),
      );
    }

    return Semantics(
      header: true,
      label: showTeluguSubtitle
          ? 'VillageNova, Rural Companion'
          : 'VillageNova',
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const VillageNovaCrest(size: 86),
          const SizedBox(height: 12),
          const Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: 'Village',
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w900,
                    color: AppColors.textPrimary,
                    letterSpacing: -0.8,
                  ),
                ),
                TextSpan(
                  text: 'Nova',
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w900,
                    color: AppColors.terracottaDark,
                    letterSpacing: -0.8,
                  ),
                ),
              ],
            ),
          ),
          if (showTeluguSubtitle) ...[
            const SizedBox(height: 3),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
              decoration: BoxDecoration(
                color: const Color(0xFFF6E7CC),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFDFC28C)),
              ),
              child: const Text(
                'గ్రామ నోవా • Rural Companion',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primaryGreenDark,
                  letterSpacing: 0.3,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

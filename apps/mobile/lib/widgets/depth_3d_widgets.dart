import 'package:flutter/material.dart';
import 'package:villagenova/core/theme/app_colors.dart';

/// Real Interactive 3D Perspective & Tactile Clay-Bevel Card.
/// - Tilts subtly in 3D space on pointer hover (Matrix4 perspective).
/// - Physically depresses into its sculpted 3D bottom lip on tap.
/// - Uses warm multi-layered ambient ground shadows & top rim specular highlight.
class Depth3DCard extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final Color backgroundColor;
  final Gradient? gradient;
  final Color borderColor;
  final Color lipColor;
  final double borderRadius;
  final double lipDepth;
  final bool enableHoverTilt;

  const Depth3DCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(16.0),
    this.backgroundColor = AppColors.cardSurface,
    this.gradient,
    this.borderColor = AppColors.warmBorder,
    this.lipColor = AppColors.warmLip,
    this.borderRadius = 20.0,
    this.lipDepth = 4.0,
    this.enableHoverTilt = true,
  });

  @override
  State<Depth3DCard> createState() => _Depth3DCardState();
}

class _Depth3DCardState extends State<Depth3DCard> {
  bool _isPressed = false;
  bool _isHovered = false;
  double _tiltX = 0.0;
  double _tiltY = 0.0;

  void _updateHoverTilt(PointerEvent event, BoxConstraints constraints) {
    if (!widget.enableHoverTilt) return;
    final w = constraints.maxWidth <= 0 ? 1.0 : constraints.maxWidth;
    final h = constraints.maxHeight <= 0 ? 1.0 : constraints.maxHeight;
    final dx = ((event.localPosition.dx / w) - 0.5).clamp(-0.5, 0.5);
    final dy = ((event.localPosition.dy / h) - 0.5).clamp(-0.5, 0.5);
    setState(() {
      _isHovered = true;
      _tiltY = dx * 0.085;
      _tiltX = -dy * 0.065;
    });
  }

  void _resetTilt() {
    if (!_isHovered && _tiltX == 0 && _tiltY == 0) return;
    setState(() {
      _isHovered = false;
      _tiltX = 0.0;
      _tiltY = 0.0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final pressOffset = _isPressed ? widget.lipDepth * 0.72 : 0.0;
    final currentLip = _isPressed ? widget.lipDepth * 0.28 : widget.lipDepth;

    final matrix = Matrix4.identity()
      ..setEntry(3, 2, 0.0012)
      ..rotateX(_isPressed ? 0.02 : _tiltX)
      ..rotateY(_isPressed ? 0.0 : _tiltY)
      ..translate(0.0, pressOffset);

    return LayoutBuilder(
      builder: (context, constraints) {
        return MouseRegion(
          cursor: widget.onTap != null
              ? SystemMouseCursors.click
              : SystemMouseCursors.basic,
          onHover: (e) => _updateHoverTilt(e, constraints),
          onExit: (_) => _resetTilt(),
          child: GestureDetector(
            onTapDown: widget.onTap != null
                ? (_) => setState(() => _isPressed = true)
                : null,
            onTapUp: widget.onTap != null
                ? (_) {
                    setState(() => _isPressed = false);
                    widget.onTap?.call();
                  }
                : null,
            onTapCancel: widget.onTap != null
                ? () => setState(() => _isPressed = false)
                : null,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 140),
              curve: Curves.easeOutCubic,
              transform: matrix,
              transformAlignment: Alignment.center,
              decoration: BoxDecoration(
                color: widget.gradient == null ? widget.backgroundColor : null,
                gradient: widget.gradient,
                borderRadius: BorderRadius.circular(widget.borderRadius),
                border: Border.all(
                  color: _isHovered ? AppColors.secondaryGold : widget.borderColor,
                  width: _isHovered ? 1.5 : 1.2,
                ),
                boxShadow: [
                  // Solid sculpted 3D bottom lip
                  BoxShadow(
                    color: widget.lipColor,
                    offset: Offset(0, currentLip),
                    blurRadius: 0,
                    spreadRadius: 0,
                  ),
                  // Warm ambient ground shadow
                  BoxShadow(
                    color: const Color(0x1C3B2412),
                    offset: Offset(0, _isPressed ? 3 : (_isHovered ? 12 : 8)),
                    blurRadius: _isPressed ? 6 : (_isHovered ? 22 : 16),
                    spreadRadius: -2,
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(widget.borderRadius - 1),
                child: Padding(
                  padding: widget.padding,
                  child: widget.child,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Sculpted 3D Clay / Ceramic Icon Badge with gradient face, inner rim highlight & bevel lip.
class Tactile3DIconTile extends StatelessWidget {
  final IconData icon;
  final List<Color> gradientColors;
  final Color lipColor;
  final Color iconColor;
  final double size;
  final double iconSize;

  const Tactile3DIconTile({
    super.key,
    required this.icon,
    this.gradientColors = const [Color(0xFF2D8A56), Color(0xFF195834)],
    this.lipColor = const Color(0xFF103A22),
    this.iconColor = Colors.white,
    this.size = 44,
    this.iconSize = 22,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: gradientColors,
        ),
        borderRadius: BorderRadius.circular(size * 0.30),
        border: Border.all(
          color: const Color(0x55FFFFFF),
          width: 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: lipColor,
            offset: const Offset(0, 3),
            blurRadius: 0,
          ),
          const BoxShadow(
            color: Color(0x243B2412),
            offset: Offset(0, 6),
            blurRadius: 10,
          ),
        ],
      ),
      child: Center(
        child: Icon(icon, color: iconColor, size: iconSize),
      ),
    );
  }
}

/// Warm sunlit Deccan parchment background container for screens.
class SunlitPaperBackdrop extends StatelessWidget {
  final Widget child;

  const SunlitPaperBackdrop({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFFFFFBF1),
            Color(0xFFFAF5EA),
            Color(0xFFF3EAD9),
          ],
        ),
      ),
      child: child,
    );
  }
}

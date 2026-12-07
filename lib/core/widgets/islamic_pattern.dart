import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Subtle 8-point star lattice. Used for headers and cards only —
/// never behind Quranic text.
class IslamicPatternPainter extends CustomPainter {
  IslamicPatternPainter({required this.color, this.cell = 44});

  final Color color;
  final double cell;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;
    for (double y = 0; y < size.height + cell; y += cell) {
      for (double x = 0; x < size.width + cell; x += cell) {
        _star(canvas, Offset(x, y), cell * 0.34, paint);
      }
    }
  }

  void _star(Canvas canvas, Offset c, double r, Paint paint) {
    // Two overlapping squares = 8-point star (Rub el Hizb style).
    for (final rot in [0.0, math.pi / 4]) {
      final path = Path();
      for (int i = 0; i < 4; i++) {
        final a = rot + i * math.pi / 2 + math.pi / 4;
        final pt = Offset(c.dx + r * math.cos(a), c.dy + r * math.sin(a));
        i == 0 ? path.moveTo(pt.dx, pt.dy) : path.lineTo(pt.dx, pt.dy);
      }
      path.close();
      canvas.drawPath(path, paint);
    }
    canvas.drawCircle(c, r * 0.32, paint);
  }

  @override
  bool shouldRepaint(covariant IslamicPatternPainter old) =>
      old.color != color || old.cell != cell;
}

/// v1.3.0: a pointed (ogee) mihrab arch outline, drawn large and faint at
/// the end side of hero panels, with a small 8-point star at its apex.
class ArchMotifPainter extends CustomPainter {
  ArchMotifPainter({
    required this.color,
    required this.textDirection,
    this.scale = 1,
  });

  final Color color;
  final TextDirection textDirection;
  final double scale;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final w = math.min(size.width * 0.42, 190.0) * scale;
    final h = math.min(size.height * 1.05, w * 1.55);
    final rtl = textDirection == TextDirection.rtl;
    final right = rtl ? w * 0.92 : size.width - w * 0.08;
    final left = right - w;
    final bottom = size.height + 6;
    final springY = bottom - h * 0.55;
    final apex = Offset((left + right) / 2, bottom - h);
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;
    for (final inset in [0.0, 10.0]) {
      final l = left + inset;
      final r = right - inset;
      final a = Offset(apex.dx, apex.dy + inset * 1.4);
      final path = Path()
        ..moveTo(l, bottom)
        ..lineTo(l, springY)
        ..cubicTo(
          l,
          springY - h * 0.22,
          a.dx - (r - l) * 0.08,
          a.dy + h * 0.1,
          a.dx,
          a.dy,
        )
        ..cubicTo(
          a.dx + (r - l) * 0.08,
          a.dy + h * 0.1,
          r,
          springY - h * 0.22,
          r,
          springY,
        )
        ..lineTo(r, bottom);
      canvas.drawPath(path, stroke);
    }
    // Apex star.
    final star = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final c = Offset(apex.dx, apex.dy - 12);
    for (final rot in [0.0, math.pi / 4]) {
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate(rot);
      canvas.drawRect(
        Rect.fromCenter(center: Offset.zero, width: 9, height: 9),
        star,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant ArchMotifPainter old) =>
      old.color != color ||
      old.textDirection != textDirection ||
      old.scale != scale;
}

/// A gradient panel with the subtle pattern overlay. v1.3.0: a soft gold
/// glow at the top end, a faint mihrab arch and a gold hairline border.
class PatternedPanel extends StatelessWidget {
  const PatternedPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.borderRadius = 24,
    this.gradient,
    this.showArch = true,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final Gradient? gradient;

  /// Draws the faint arch motif (off for small tiles).
  final bool showArch;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final dir = Directionality.of(context);
    final radius = BorderRadius.circular(borderRadius);
    return ClipRRect(
      borderRadius: radius,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient:
              gradient ??
              (dark ? AppColors.headerGradientDark : AppColors.headerGradient),
        ),
        position: DecorationPosition.background,
        child: DecoratedBox(
          // Gold glow at the top end corner.
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: dir == TextDirection.rtl
                  ? const Alignment(-0.95, -1.1)
                  : const Alignment(0.95, -1.1),
              radius: 1.1,
              colors: [
                AppColors.accent.withValues(alpha: dark ? 0.16 : 0.22),
                AppColors.accent.withValues(alpha: 0),
              ],
            ),
          ),
          child: CustomPaint(
            painter: IslamicPatternPainter(
              color: Colors.white.withValues(alpha: 0.06),
            ),
            child: CustomPaint(
              painter: showArch
                  ? ArchMotifPainter(
                      color: AppColors.goldLight.withValues(alpha: 0.16),
                      textDirection: dir,
                    )
                  : null,
              child: DecoratedBox(
                position: DecorationPosition.foreground,
                decoration: BoxDecoration(
                  borderRadius: radius,
                  border: Border.all(
                    color: AppColors.accent.withValues(alpha: 0.30),
                    width: 0.8,
                  ),
                ),
                child: Padding(padding: padding, child: child),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

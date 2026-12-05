import 'dart:math' as math;

import 'package:flutter/material.dart';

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

/// A gradient panel with the subtle pattern overlay.
class PatternedPanel extends StatelessWidget {
  const PatternedPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.borderRadius = 24,
    this.gradient,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final Gradient? gradient;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient:
              gradient ??
              const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF145A46), Color(0xFF0B382E)],
              ),
        ),
        child: CustomPaint(
          painter: IslamicPatternPainter(
            color: const Color(0xFFD4AF6E).withValues(alpha: 0.13),
          ),
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

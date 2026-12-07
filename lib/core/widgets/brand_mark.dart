import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../constants/app_info.dart';
import '../theme/app_colors.dart';
import '../theme/app_fonts.dart';

/// v1.3.1 brand: the Tawalla mark. An eight-point star (two interlaced
/// squares, as on the launcher icon and the native splash) filled with
/// emerald, outlined in gold, with an inner gold ring. Drawn in code, so it
/// costs no bitmap and stays sharp at any size.
class BrandStarPainter extends CustomPainter {
  const BrandStarPainter({
    this.fill = AppColors.primary,
    this.gold = AppColors.accent,
    this.ring = true,
  });

  final Color fill;
  final Color gold;
  final bool ring;

  /// Outline of an eight-point star of circumradius [r] around [c].
  static Path starPath(Offset c, double r, {double rotation = 0}) {
    // Concave vertices of two squares with circumradius r.
    final inner = r * math.cos(math.pi / 4) / math.cos(math.pi / 8);
    final path = Path();
    for (var i = 0; i < 16; i++) {
      final a = rotation - math.pi / 2 + i * math.pi / 8;
      final rad = i.isEven ? r : inner;
      final pt = Offset(c.dx + rad * math.cos(a), c.dy + rad * math.sin(a));
      i == 0 ? path.moveTo(pt.dx, pt.dy) : path.lineTo(pt.dx, pt.dy);
    }
    return path..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2 * 0.98;
    final w = math.max(1.2, r * 0.035);
    final outer = starPath(c, r);
    canvas.drawPath(outer, Paint()..color = fill);
    canvas.drawPath(
      outer,
      Paint()
        ..color = gold
        ..style = PaintingStyle.stroke
        ..strokeWidth = w
        ..strokeJoin = StrokeJoin.miter,
    );
    canvas.drawPath(
      starPath(c, r * 0.86),
      Paint()
        ..color = gold.withValues(alpha: 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.5,
    );
    if (ring) {
      canvas.drawCircle(
        c,
        r * 0.6,
        Paint()
          ..color = gold.withValues(alpha: 0.8)
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.6,
      );
    }
  }

  @override
  bool shouldRepaint(covariant BrandStarPainter old) =>
      old.fill != fill || old.gold != gold || old.ring != ring;
}

/// The mark with the Arabic name «تولّا» set in Amiri inside the star.
class TawallaMark extends StatelessWidget {
  const TawallaMark({super.key, this.size = 128, this.fill, this.gold});

  final double size;
  final Color? fill;
  final Color? gold;

  @override
  Widget build(BuildContext context) {
    final g = gold ?? AppColors.goldLight;
    return Semantics(
      label: AppInfo.name,
      image: true,
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(
          painter: BrandStarPainter(
            fill: fill ?? AppColors.primary,
            gold: gold ?? AppColors.accent,
          ),
          child: Center(
            child: Padding(
              padding: EdgeInsets.only(bottom: size * 0.04),
              child: Text(
                AppInfo.nameArabic,
                textDirection: TextDirection.rtl,
                textAlign: TextAlign.center,
                maxLines: 1,
                textScaler: TextScaler.noScaling,
                style: TextStyle(
                  fontFamily: AppFonts.arabic,
                  fontWeight: FontWeight.w700,
                  fontSize: size * 0.22,
                  height: 1.2,
                  color: g,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

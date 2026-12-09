import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/brand_mark.dart';

/// Which picture an introduction page shows.
enum OnboardingArt { welcome, quran, duas, amal, prayer, qibla, alerts }

/// v1.3.1: the introduction's illustrations, drawn in code in the app's
/// emerald / midnight / gold palette (no bitmaps). Each sits on a soft
/// medallion with a faint eight-point star behind it.
class OnboardingArtPainter extends CustomPainter {
  OnboardingArtPainter(this.art, {required this.dark});

  final OnboardingArt art;
  final bool dark;

  Color get _ink => dark ? AppColors.darkPrimary : AppColors.primary;
  Color get _deep => dark ? AppColors.goldLight : AppColors.secondary;
  Color get _gold => AppColors.accent;
  Color get _paper => dark ? AppColors.darkSurfaceHigh : Colors.white;

  Paint _stroke(Color c, double w) => Paint()
    ..color = c
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  Paint _fill(Color c) => Paint()..color = c;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    // Medallion.
    canvas.drawCircle(
      c,
      r * 0.98,
      _fill(
        (dark ? AppColors.darkCard : AppColors.emeraldSoft).withValues(
          alpha: dark ? 0.9 : 0.75,
        ),
      ),
    );
    canvas.drawCircle(c, r * 0.98, _stroke(_gold.withValues(alpha: 0.45), 1.2));
    canvas.drawPath(
      BrandStarPainter.starPath(c, r * 0.9, rotation: math.pi / 8),
      _stroke(_gold.withValues(alpha: 0.18), 1),
    );
    final u = r / 100; // drawing unit: the medallion radius is 100 u.
    switch (art) {
      case OnboardingArt.welcome:
        break; // The page shows the TawallaMark widget itself.
      case OnboardingArt.quran:
        _quran(canvas, c, u);
      case OnboardingArt.duas:
        _shrine(canvas, c, u);
      case OnboardingArt.amal:
        _calendar(canvas, c, u);
      case OnboardingArt.prayer:
        _prayer(canvas, c, u);
      case OnboardingArt.qibla:
        _qibla(canvas, c, u);
      case OnboardingArt.alerts:
        _alerts(canvas, c, u);
    }
  }

  // Open book on a rahl (folding stand).
  void _quran(Canvas canvas, Offset c, double u) {
    final top = c.translate(0, -18 * u);
    Path page(double side) => Path()
      ..moveTo(top.dx, top.dy + 6 * u)
      ..quadraticBezierTo(
        top.dx + side * 26 * u,
        top.dy - 8 * u,
        top.dx + side * 54 * u,
        top.dy + 2 * u,
      )
      ..lineTo(top.dx + side * 54 * u, top.dy + 46 * u)
      ..quadraticBezierTo(
        top.dx + side * 26 * u,
        top.dy + 36 * u,
        top.dx,
        top.dy + 50 * u,
      )
      ..close();
    for (final s in [-1.0, 1.0]) {
      final p = page(s);
      canvas.drawPath(p, _fill(_paper));
      canvas.drawPath(p, _stroke(_ink, 2.2 * u));
      for (var i = 0; i < 4; i++) {
        final y = top.dy + (12 + i * 8) * u;
        canvas.drawLine(
          Offset(top.dx + s * 12 * u, y + 2 * u),
          Offset(top.dx + s * 44 * u, y - 1 * u),
          _stroke(_gold.withValues(alpha: 0.8), 1.6 * u),
        );
      }
    }
    // Rahl.
    final base = c.translate(0, 40 * u);
    canvas.drawLine(
      base.translate(-40 * u, -10 * u),
      base.translate(36 * u, 22 * u),
      _stroke(_deep, 4 * u),
    );
    canvas.drawLine(
      base.translate(40 * u, -10 * u),
      base.translate(-36 * u, 22 * u),
      _stroke(_deep, 4 * u),
    );
    _star(canvas, c.translate(0, -50 * u), 7 * u, _gold);
  }

  // A shrine: dome, arch door and two minarets.
  void _shrine(Canvas canvas, Offset c, double u) {
    final ground = c.dy + 46 * u;
    final body = Rect.fromLTRB(
      c.dx - 34 * u,
      c.dy - 2 * u,
      c.dx + 34 * u,
      ground,
    );
    canvas.drawRect(body, _fill(_paper));
    canvas.drawRect(body, _stroke(_ink, 2.2 * u));
    // Dome.
    final dome = Path()
      ..moveTo(c.dx - 28 * u, c.dy - 2 * u)
      ..cubicTo(
        c.dx - 32 * u,
        c.dy - 38 * u,
        c.dx - 6 * u,
        c.dy - 44 * u,
        c.dx,
        c.dy - 56 * u,
      )
      ..cubicTo(
        c.dx + 6 * u,
        c.dy - 44 * u,
        c.dx + 32 * u,
        c.dy - 38 * u,
        c.dx + 28 * u,
        c.dy - 2 * u,
      )
      ..close();
    canvas.drawPath(dome, _fill(_gold.withValues(alpha: 0.9)));
    canvas.drawPath(dome, _stroke(_deep, 2 * u));
    canvas.drawLine(
      Offset(c.dx, c.dy - 56 * u),
      Offset(c.dx, c.dy - 66 * u),
      _stroke(_deep, 2 * u),
    );
    // Arch door.
    final door = Path()
      ..moveTo(c.dx - 10 * u, ground)
      ..lineTo(c.dx - 10 * u, c.dy + 22 * u)
      ..quadraticBezierTo(c.dx - 10 * u, c.dy + 10 * u, c.dx, c.dy + 6 * u)
      ..quadraticBezierTo(
        c.dx + 10 * u,
        c.dy + 10 * u,
        c.dx + 10 * u,
        c.dy + 22 * u,
      )
      ..lineTo(c.dx + 10 * u, ground);
    canvas.drawPath(door, _fill(_ink.withValues(alpha: 0.85)));
    // Minarets.
    for (final s in [-1.0, 1.0]) {
      final x = c.dx + s * 50 * u;
      final m = Rect.fromLTRB(x - 6 * u, c.dy - 30 * u, x + 6 * u, ground);
      canvas.drawRect(m, _fill(_paper));
      canvas.drawRect(m, _stroke(_ink, 2 * u));
      final cap = Path()
        ..moveTo(x - 7 * u, c.dy - 30 * u)
        ..lineTo(x, c.dy - 46 * u)
        ..lineTo(x + 7 * u, c.dy - 30 * u)
        ..close();
      canvas.drawPath(cap, _fill(_gold));
      canvas.drawLine(
        Offset(x - 8 * u, c.dy - 10 * u),
        Offset(x + 8 * u, c.dy - 10 * u),
        _stroke(_gold, 2 * u),
      );
    }
    canvas.drawLine(
      Offset(c.dx - 64 * u, ground),
      Offset(c.dx + 64 * u, ground),
      _stroke(_deep, 2.4 * u),
    );
  }

  // Crescent over a calendar card.
  void _calendar(Canvas canvas, Offset c, double u) {
    final card = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: c.translate(0, 12 * u),
        width: 104 * u,
        height: 84 * u,
      ),
      Radius.circular(10 * u),
    );
    canvas.drawRRect(card, _fill(_paper));
    canvas.drawRRect(card, _stroke(_ink, 2.2 * u));
    final head = Rect.fromLTWH(card.left, card.top, card.width, 18 * u);
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        head,
        topLeft: Radius.circular(10 * u),
        topRight: Radius.circular(10 * u),
      ),
      _fill(_ink),
    );
    for (var row = 0; row < 3; row++) {
      for (var col = 0; col < 5; col++) {
        final p = Offset(
          card.left + (16 + col * 18) * u,
          card.top + (32 + row * 17) * u,
        );
        final special = row == 1 && col == 3;
        canvas.drawCircle(
          p,
          (special ? 6 : 3.2) * u,
          _fill(special ? _gold : _ink.withValues(alpha: 0.35)),
        );
      }
    }
    // Crescent.
    final m = c.translate(34 * u, -46 * u);
    final moon = Path.combine(
      PathOperation.difference,
      Path()..addOval(Rect.fromCircle(center: m, radius: 16 * u)),
      Path()..addOval(
        Rect.fromCircle(center: m.translate(7 * u, -5 * u), radius: 14 * u),
      ),
    );
    canvas.drawPath(moon, _fill(_gold));
    _star(canvas, c.translate(-36 * u, -48 * u), 5 * u, _gold);
  }

  // Minaret, clock and sound waves.
  void _prayer(Canvas canvas, Offset c, double u) {
    final x = c.dx - 22 * u;
    final ground = c.dy + 56 * u;
    final tower = Path()
      ..moveTo(x - 10 * u, ground)
      ..lineTo(x - 8 * u, c.dy - 20 * u)
      ..lineTo(x + 8 * u, c.dy - 20 * u)
      ..lineTo(x + 10 * u, ground)
      ..close();
    canvas.drawPath(tower, _fill(_paper));
    canvas.drawPath(tower, _stroke(_ink, 2.2 * u));
    final balcony = Rect.fromLTRB(
      x - 14 * u,
      c.dy - 26 * u,
      x + 14 * u,
      c.dy - 20 * u,
    );
    canvas.drawRect(balcony, _fill(_gold));
    final top = Path()
      ..moveTo(x - 8 * u, c.dy - 26 * u)
      ..quadraticBezierTo(x - 8 * u, c.dy - 44 * u, x, c.dy - 52 * u)
      ..quadraticBezierTo(x + 8 * u, c.dy - 44 * u, x + 8 * u, c.dy - 26 * u)
      ..close();
    canvas.drawPath(top, _fill(_ink));
    // Sound waves.
    for (var i = 1; i <= 3; i++) {
      canvas.drawArc(
        Rect.fromCircle(
          center: Offset(x, c.dy - 34 * u),
          radius: (10 + i * 9) * u,
        ),
        -math.pi / 3.2,
        math.pi / 1.6,
        false,
        _stroke(_gold.withValues(alpha: 1 - i * 0.22), 2.2 * u),
      );
    }
    // Clock.
    final k = c.translate(34 * u, 26 * u);
    canvas.drawCircle(k, 26 * u, _fill(_paper));
    canvas.drawCircle(k, 26 * u, _stroke(_ink, 2.4 * u));
    for (var i = 0; i < 12; i++) {
      final a = i * math.pi / 6;
      canvas.drawCircle(
        k + Offset(math.cos(a), math.sin(a)) * 20 * u,
        (i % 3 == 0 ? 1.8 : 1) * u,
        _fill(_deep),
      );
    }
    canvas.drawLine(k, k + Offset(0, -14 * u), _stroke(_deep, 2.4 * u));
    canvas.drawLine(k, k + Offset(10 * u, 4 * u), _stroke(_gold, 2.4 * u));
  }

  // Compass pointing to a Kaaba, with a string of tasbeeh beads.
  void _qibla(Canvas canvas, Offset c, double u) {
    final k = c.translate(-8 * u, -6 * u);
    canvas.drawCircle(k, 46 * u, _fill(_paper));
    canvas.drawCircle(k, 46 * u, _stroke(_ink, 2.4 * u));
    canvas.drawCircle(
      k,
      38 * u,
      _stroke(_gold.withValues(alpha: 0.6), 1.2 * u),
    );
    final dir = -math.pi / 4; // north-east.
    final tip = k + Offset(math.cos(dir), math.sin(dir)) * 34 * u;
    final back = k - Offset(math.cos(dir), math.sin(dir)) * 26 * u;
    final side = Offset(-math.sin(dir), math.cos(dir)) * 7 * u;
    canvas.drawPath(
      Path()
        ..moveTo(tip.dx, tip.dy)
        ..lineTo(k.dx + side.dx, k.dy + side.dy)
        ..lineTo(back.dx, back.dy)
        ..lineTo(k.dx - side.dx, k.dy - side.dy)
        ..close(),
      _fill(_ink),
    );
    canvas.drawPath(
      Path()
        ..moveTo(tip.dx, tip.dy)
        ..lineTo(k.dx + side.dx, k.dy + side.dy)
        ..lineTo(k.dx - side.dx, k.dy - side.dy)
        ..close(),
      _fill(_gold),
    );
    canvas.drawCircle(k, 4 * u, _fill(_deep));
    // Kaaba.
    final kb = tip + Offset(16 * u, -14 * u);
    final cube = Rect.fromCenter(center: kb, width: 20 * u, height: 20 * u);
    canvas.drawRect(cube, _fill(dark ? Colors.black : AppColors.midnight));
    canvas.drawRect(
      Rect.fromLTWH(cube.left, cube.top + 5 * u, cube.width, 3 * u),
      _fill(_gold),
    );
    // Tasbeeh beads along an arc.
    final bc = c.translate(10 * u, 30 * u);
    for (var i = 0; i < 11; i++) {
      final a = math.pi * (0.1 + i * 0.08);
      final p = bc + Offset(math.cos(a), math.sin(a)) * 52 * u;
      canvas.drawCircle(p, 5 * u, _fill(i == 5 ? _gold : _ink));
    }
  }

  // A bell with chips (prayer, occasions, own alarms).
  void _alerts(Canvas canvas, Offset c, double u) {
    final b = c.translate(0, -12 * u);
    final bell = Path()
      ..moveTo(b.dx - 34 * u, b.dy + 26 * u)
      ..quadraticBezierTo(
        b.dx - 26 * u,
        b.dy + 16 * u,
        b.dx - 26 * u,
        b.dy - 4 * u,
      )
      ..cubicTo(
        b.dx - 26 * u,
        b.dy - 30 * u,
        b.dx + 26 * u,
        b.dy - 30 * u,
        b.dx + 26 * u,
        b.dy - 4 * u,
      )
      ..quadraticBezierTo(
        b.dx + 26 * u,
        b.dy + 16 * u,
        b.dx + 34 * u,
        b.dy + 26 * u,
      )
      ..close();
    canvas.drawPath(bell, _fill(_gold));
    canvas.drawPath(bell, _stroke(_deep, 2.2 * u));
    canvas.drawCircle(b.translate(0, 32 * u), 6 * u, _fill(_deep));
    canvas.drawCircle(b.translate(0, -34 * u), 4 * u, _fill(_deep));
    _star(canvas, b.translate(0, -2 * u), 9 * u, _paper);
    // Toggle chips.
    for (var i = 0; i < 3; i++) {
      final y = c.dy + 52 * u;
      final x = c.dx + (i - 1) * 40 * u;
      final chip = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(x, y), width: 32 * u, height: 16 * u),
        Radius.circular(8 * u),
      );
      final on = i != 1;
      canvas.drawRRect(chip, _fill(on ? _ink : _paper));
      canvas.drawRRect(chip, _stroke(_ink, 1.6 * u));
      canvas.drawCircle(
        Offset(x + (on ? 8 : -8) * u, y),
        5.5 * u,
        _fill(on ? _paper : _ink.withValues(alpha: 0.5)),
      );
    }
  }

  void _star(Canvas canvas, Offset c, double r, Color color) =>
      canvas.drawPath(BrandStarPainter.starPath(c, r), _fill(color));

  @override
  bool shouldRepaint(covariant OnboardingArtPainter old) =>
      old.art != art || old.dark != dark;
}

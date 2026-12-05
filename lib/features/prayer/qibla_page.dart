import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:sensors_plus/sensors_plus.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/prayer_calc.dart';
import 'location_service.dart';
import 'prayer_pages.dart' show showLocationDialog, showLocateResult;
import '../../core/i18n/l10n.dart';
import '../../core/theme/app_fonts.dart';

/// Qibla compass: tilt-compensated magnetometer heading, corrected to true
/// north with the device's geomagnetic model, with a sun-based fallback.
class QiblaPage extends StatefulWidget {
  const QiblaPage({super.key});

  @override
  State<QiblaPage> createState() => _QiblaPageState();
}

class _QiblaPageState extends State<QiblaPage> {
  static const _geomag = MethodChannel('shia_companion/geomag');

  StreamSubscription<AccelerometerEvent>? _acc;
  StreamSubscription<MagnetometerEvent>? _mag;
  Timer? _sensorTimeout;
  List<double>? _g;
  double? _heading; // magnetic, smoothed
  double _declination = 0;
  bool _declinationKnown = false;
  bool _noSensor = false;
  double _field = 0; // µT
  final List<double> _recent = [];
  bool _wasAligned = false;

  @override
  void initState() {
    super.initState();
    _startSensors();
    _loadDeclination();
  }

  Future<void> _loadDeclination() async {
    final loc = Get.find<LocationService>();
    if (!loc.hasLocation) return;
    try {
      final d = await _geomag.invokeMethod<double>('declination', {
        'lat': loc.lat.value,
        'lng': loc.lng.value,
      });
      if (d != null && mounted) {
        setState(() {
          _declination = d;
          _declinationKnown = true;
        });
      }
    } catch (_) {
      // Not available (tests / other platforms): use magnetic north.
    }
  }

  void _startSensors() {
    _sensorTimeout = Timer(const Duration(seconds: 4), () {
      if (_heading == null && mounted) setState(() => _noSensor = true);
    });
    try {
      _acc = accelerometerEventStream().listen((e) {
        final g = [e.x, e.y, e.z];
        _g = _g == null
            ? g
            : [for (var i = 0; i < 3; i++) _g![i] * 0.8 + g[i] * 0.2];
      }, onError: (_) => _fail());
      _mag = magnetometerEventStream().listen(_onMag, onError: (_) => _fail());
    } catch (_) {
      _fail();
    }
  }

  void _fail() {
    if (mounted) setState(() => _noSensor = true);
  }

  void _onMag(MagnetometerEvent e) {
    final g = _g;
    if (g == null) return;
    // H = E x A ; M = A x H ; azimuth = atan2(Hy, My)  (Android method)
    final ex = e.x, ey = e.y, ez = e.z;
    final ax = g[0], ay = g[1], az = g[2];
    var hx = ey * az - ez * ay;
    var hy = ez * ax - ex * az;
    var hz = ex * ay - ey * ax;
    final nh = math.sqrt(hx * hx + hy * hy + hz * hz);
    if (nh < 0.1) return;
    hx /= nh;
    hy /= nh;
    hz /= nh;
    final na = math.sqrt(ax * ax + ay * ay + az * az);
    final nax = ax / na, naz = az / na;
    final my = naz * hx - nax * hz;
    final h = (math.atan2(hy, my) * 180 / math.pi + 360) % 360;
    final field = math.sqrt(ex * ex + ey * ey + ez * ez);
    _recent.add(h);
    if (_recent.length > 20) _recent.removeAt(0);
    if (!mounted) return;
    setState(() {
      _noSensor = false;
      _field = field;
      if (_heading == null) {
        _heading = h;
      } else {
        var diff = h - _heading!;
        if (diff > 180) diff -= 360;
        if (diff < -180) diff += 360;
        _heading = (_heading! + diff * 0.15 + 360) % 360;
      }
    });
  }

  /// Interference / calibration check: Earth's field is ~25–65 µT.
  bool get _lowAccuracy {
    if (_heading == null) return false;
    if (_field < 20 || _field > 75) return true;
    if (_recent.length < 10) return false;
    // Large jitter while the user is holding still also means poor accuracy.
    final mean = _recent.reduce((a, b) => a + b) / _recent.length;
    final spread = _recent
        .map((v) => ((v - mean + 540) % 360 - 180).abs())
        .reduce(math.max);
    return spread > 25;
  }

  @override
  void dispose() {
    _sensorTimeout?.cancel();
    _acc?.cancel();
    _mag?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loc = Get.find<LocationService>();
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text('Qibla'.tr),
        actions: [
          IconButton(
            tooltip: 'Location'.tr,
            icon: const Icon(Icons.edit_location_alt_rounded),
            onPressed: () async {
              await showLocationDialog();
              _loadDeclination();
            },
          ),
        ],
      ),
      body: Obx(() {
        if (!loc.hasLocation) return _noLocation(context, loc);
        final la = loc.lat.value!, lo = loc.lng.value!;
        final q = PrayerCalc.qiblaBearing(la, lo);
        final dist = PrayerCalc.distanceToKaaba(la, lo);
        final mh = _heading;
        final h = mh == null ? null : (mh + _declination + 360) % 360;
        final rel = h == null ? q : (q - h + 360) % 360;
        final off = rel > 180 ? rel - 360 : rel; // -180..180, + = turn right
        final aligned = h != null && off.abs() <= 3;
        if (aligned && !_wasAligned) HapticFeedback.mediumImpact();
        _wasAligned = aligned;
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            Row(
              children: [
                _Metric(
                  label: 'Qibla'.tr,
                  value: '${q.toStringAsFixed(1)}°',
                  sub: 'from true north'.tr,
                ),
                const SizedBox(width: 10),
                _Metric(
                  label: 'Heading'.tr,
                  value: h == null ? '—' : '${h.toStringAsFixed(0)}°',
                  sub: _declinationKnown
                      ? 'true north'.tr
                      : 'magnetic north'.tr,
                ),
                const SizedBox(width: 10),
                _Metric(
                  label: 'Distance'.tr,
                  value: '@n km'.trParams({'n': dist.toStringAsFixed(0)}),
                  sub: 'to the Kaaba'.tr,
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              L10n.place(loc.label.value),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 18),
            Center(
              child: SizedBox(
                width: 300,
                height: 300,
                child: _Compass(
                  heading: h ?? 0,
                  qibla: q,
                  aligned: aligned,
                  live: h != null,
                ),
              ),
            ),
            const SizedBox(height: 18),
            AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: aligned
                    ? AppColors.success.withValues(alpha: 0.15)
                    : theme.cardTheme.color,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: aligned ? AppColors.success : theme.dividerColor,
                ),
              ),
              child: Text(
                _noSensor
                    ? 'No compass sensor found on this phone.'.tr
                    : h == null
                    ? 'Waiting for compass…'.tr
                    : aligned
                    ? 'You are facing the Qibla.'.tr
                    : off > 0
                    ? 'Turn right @deg°'.trParams({
                        'deg': off.toStringAsFixed(0),
                      })
                    : 'Turn left @deg°'.trParams({
                        'deg': (-off).toStringAsFixed(0),
                      }),
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (_lowAccuracy && !_noSensor) ...[
              const SizedBox(height: 12),
              _InfoCard(
                icon: Icons.screen_rotation_alt_rounded,
                color: AppColors.accent,
                title: 'Compass needs calibration'.tr,
                body: 'Move the phone in a figure-8 a few times, away from metal, magnets and other electronics.'
                    .tr,
              ),
            ],
            const SizedBox(height: 12),
            _SunGuide(lat: la, lng: lo, qibla: q, emphasise: _noSensor),
            const SizedBox(height: 12),
            Text(
              'Hold the phone flat. The direction is calculated from your location (great-circle bearing to the Kaaba).'
                  .tr,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall,
            ),
          ],
        );
      }),
    );
  }

  Widget _noLocation(BuildContext context, LocationService loc) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.explore_off_outlined, size: 56),
          const SizedBox(height: 12),
          Text(
            'Set your location to find the Qibla.'.tr,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            icon: const Icon(Icons.my_location_rounded),
            label: Text('Use my current location'.tr),
            onPressed: () async {
              showLocateResult(await loc.detect());
              _loadDeclination();
            },
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: showLocationDialog,
            child: Text('Choose city'.tr),
          ),
        ],
      ),
    ),
  );
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value, required this.sub});
  final String label;
  final String value;
  final String sub;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
        decoration: BoxDecoration(
          color: theme.cardTheme.color,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: theme.dividerColor),
        ),
        child: Column(
          children: [
            Text(label, style: theme.textTheme.labelSmall),
            Text(
              value,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              sub,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall?.copyWith(fontSize: 10),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.body,
  });
  final IconData icon;
  final Color color;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(body),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Fallback without a compass: where the Qibla is relative to the sun.
class _SunGuide extends StatelessWidget {
  const _SunGuide({
    required this.lat,
    required this.lng,
    required this.qibla,
    required this.emphasise,
  });
  final double lat;
  final double lng;
  final double qibla;
  final bool emphasise;

  @override
  Widget build(BuildContext context) {
    final (az, alt) = PrayerCalc.sunPosition(DateTime.now(), lat, lng);
    String body;
    if (alt < 2) {
      body = 'The sun is below the horizon now. Face @deg° from north (clockwise) using any compass or map.'
          .trParams({'deg': qibla.toStringAsFixed(0)});
    } else {
      var d = (qibla - az + 540) % 360 - 180;
      final side = d >= 0 ? 'right' : 'left';
      d = d.abs();
      body = d < 5
          ? 'Face the sun: the Qibla is in the direction of the sun right now.'
                .tr
          : side == 'right'
          ? 'Face the sun, then turn @deg° to the right.'.trParams({
              'deg': d.toStringAsFixed(0),
            })
          : 'Face the sun, then turn @deg° to the left.'.trParams({
              'deg': d.toStringAsFixed(0),
            });
    }
    return _InfoCard(
      icon: Icons.wb_sunny_rounded,
      color: emphasise ? AppColors.accent : AppColors.warning,
      title: 'Without a compass'.tr,
      body: body,
    );
  }
}

class _Compass extends StatelessWidget {
  const _Compass({
    required this.heading,
    required this.qibla,
    required this.aligned,
    required this.live,
  });
  final double heading;
  final double qibla;
  final bool aligned;
  final bool live;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Stack(
      alignment: Alignment.center,
      children: [
        // Glow when aligned.
        AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: (aligned ? AppColors.success : AppColors.primary)
                    .withValues(alpha: aligned ? 0.45 : 0.18),
                blurRadius: aligned ? 40 : 24,
                spreadRadius: aligned ? 4 : 0,
              ),
            ],
          ),
        ),
        // Dial (rotates so that north on the dial points to real north).
        TweenAnimationBuilder<double>(
          tween: _AngleTween(end: -heading),
          duration: const Duration(milliseconds: 200),
          builder: (_, a, _) => Transform.rotate(
            angle: a * math.pi / 180,
            child: CustomPaint(
              size: const Size.square(300),
              painter: _DialPainter(
                qibla: qibla,
                ink: theme.colorScheme.onSurface,
                face: theme.cardTheme.color ?? theme.colorScheme.surface,
                ring: theme.colorScheme.primary,
              ),
            ),
          ),
        ),
        // Fixed pointer at the top (the direction the phone faces).
        Positioned(
          top: 2,
          child: Icon(
            Icons.arrow_drop_down_rounded,
            size: 40,
            color: aligned ? AppColors.success : theme.colorScheme.onSurface,
          ),
        ),
        // Centre medallion.
        Container(
          width: 92,
          height: 92,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: aligned
                ? const LinearGradient(
                    colors: [AppColors.success, AppColors.secondary],
                  )
                : AppColors.headerGradient,
          ),
          alignment: Alignment.center,
          child: Text(
            aligned ? '✓' : '🕋',
            style: TextStyle(fontSize: aligned ? 40 : 38, color: Colors.white),
          ),
        ),
      ],
    );
  }
}

/// Tween on angles that always takes the short way round.
class _AngleTween extends Tween<double> {
  _AngleTween({required double end}) : super(end: end);

  @override
  double lerp(double t) {
    final b = begin ?? end!;
    var d = (end! - b) % 360;
    if (d > 180) d -= 360;
    if (d < -180) d += 360;
    return b + d * t;
  }
}

class _DialPainter extends CustomPainter {
  _DialPainter({
    required this.qibla,
    required this.ink,
    required this.face,
    required this.ring,
  });
  final double qibla;
  final Color ink;
  final Color face;
  final Color ring;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2 - 6;
    canvas.drawCircle(c, r, Paint()..color = face);
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..color = ring
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    for (var d = 0; d < 360; d += 5) {
      final a = (d - 90) * math.pi / 180;
      final major = d % 30 == 0;
      final len = major ? 14.0 : 7.0;
      final p1 = c + Offset(math.cos(a), math.sin(a)) * (r - 4);
      final p2 = c + Offset(math.cos(a), math.sin(a)) * (r - 4 - len);
      canvas.drawLine(
        p1,
        p2,
        Paint()
          ..color = ink.withValues(alpha: major ? 0.7 : 0.3)
          ..strokeWidth = major ? 2 : 1,
      );
    }
    void label(String t, double deg, Color color, double size) {
      final a = (deg - 90) * math.pi / 180;
      final tp = TextPainter(
        text: TextSpan(
          text: t,
          style: TextStyle(
            color: color,
            fontSize: size,
            fontWeight: FontWeight.w800,
            fontFamilyFallback: const [AppFonts.urdu],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final p = c + Offset(math.cos(a), math.sin(a)) * (r - 34);
      canvas.save();
      canvas.translate(p.dx, p.dy);
      canvas.rotate(deg * math.pi / 180);
      tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
      canvas.restore();
    }

    // Cardinal points name physical directions: never mirrored in RTL.
    final urdu = L10n.isUrdu;
    label('compass.N'.tr, 0, AppColors.danger, urdu ? 14 : 18);
    label('compass.E'.tr, 90, ink, urdu ? 12 : 16);
    label('compass.S'.tr, 180, ink, urdu ? 12 : 16);
    label('compass.W'.tr, 270, ink, urdu ? 12 : 16);
    for (final d in [30, 60, 120, 150, 210, 240, 300, 330]) {
      label('$d', d.toDouble(), ink.withValues(alpha: 0.5), 10);
    }
    // Qibla needle from centre to the rim.
    final qa = (qibla - 90) * math.pi / 180;
    final dir = Offset(math.cos(qa), math.sin(qa));
    final tip = c + dir * (r - 18);
    canvas.drawLine(
      c,
      tip,
      Paint()
        ..color = AppColors.accent
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(tip, 13, Paint()..color = AppColors.accent);
    final tp = TextPainter(
      text: const TextSpan(text: '🕋', style: TextStyle(fontSize: 14)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, tip - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  bool shouldRepaint(covariant _DialPainter old) =>
      old.qibla != qibla || old.ink != ink || old.face != face;
}

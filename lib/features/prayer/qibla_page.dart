import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:sensors_plus/sensors_plus.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/geomag.dart';
import '../../core/utils/prayer_calc.dart';
import '../../core/services/settings_service.dart';
import 'location_service.dart';
import 'prayer_pages.dart' show showLocationDialog, showLocateResult;
import '../../core/i18n/l10n.dart';
import '../../core/theme/app_fonts.dart';

/// Qibla compass (v1.4: smoother 50 Hz sensor fusion, WMM2025 fallback for
/// true north, five selectable styles): tilt-compensated magnetometer heading, corrected to true
/// north with the device's geomagnetic model, with a sun-based fallback.
class QiblaPage extends StatefulWidget {
  const QiblaPage({super.key});

  static const styleKey = 'qibla_style';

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
  List<double>? _m; // filtered magnetic field
  DateTime _lastPaint = DateTime.fromMillisecondsSinceEpoch(0);
  QiblaStyle _style = QiblaStyle.classic;
  double _dialTurns = 0;
  double _lastDial = 0;

  @override
  void initState() {
    super.initState();
    final saved = Get.isRegistered<SettingsService>()
        ? Get.find<SettingsService>().prefs.getString(QiblaPage.styleKey)
        : null;
    _style = QiblaStyle.values.firstWhere(
      (e) => e.name == saved,
      orElse: () => QiblaStyle.classic,
    );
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
      // Native model unavailable: use the bundled World Magnetic Model.
      if (mounted) {
        setState(() {
          _declination = Geomag.declination(loc.lat.value!, loc.lng.value!);
          _declinationKnown = true;
        });
      }
    }
  }

  void _startSensors() {
    _sensorTimeout = Timer(const Duration(seconds: 4), () {
      if (_heading == null && mounted) setState(() => _noSensor = true);
    });
    try {
      _acc =
          accelerometerEventStream(samplingPeriod: SensorInterval.gameInterval)
              .listen((e) {
                final g = [e.x, e.y, e.z];
                _g = _g == null
                    ? g
                    : [for (var i = 0; i < 3; i++) _g![i] * 0.8 + g[i] * 0.2];
              }, onError: (_) => _fail());
      _mag = magnetometerEventStream(
        samplingPeriod: SensorInterval.gameInterval,
      ).listen(_onMag, onError: (_) => _fail());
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
    // Low-pass the magnetic field too: removes jitter without lag.
    final raw = [e.x, e.y, e.z];
    final m = _m = _m == null
        ? raw
        : [for (var i = 0; i < 3; i++) _m![i] + 0.25 * (raw[i] - _m![i])];
    // H = E x A ; M = A x H ; azimuth = atan2(Hy, My)  (Android method)
    final ex = m[0], ey = m[1], ez = m[2];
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
    if (na < 0.1) return;
    final nax = ax / na, naz = az / na;
    final my = naz * hx - nax * hz;
    final h = (math.atan2(hy, my) * 180 / math.pi + 360) % 360;
    final field = math.sqrt(
      raw[0] * raw[0] + raw[1] * raw[1] + raw[2] * raw[2],
    );
    _recent.add(h);
    if (_recent.length > 40) _recent.removeAt(0);
    if (!mounted) return;
    final double next;
    if (_heading == null) {
      next = h;
    } else {
      var diff = h - _heading!;
      if (diff > 180) diff -= 360;
      if (diff < -180) diff += 360;
      // Adaptive smoothing: follow real turns fast, damp small jitter.
      final a = diff.abs() > 25
          ? 0.35
          : diff.abs() > 6
          ? 0.18
          : 0.08;
      next = (_heading! + diff * a + 360) % 360;
    }
    final now = DateTime.now();
    final first = _heading == null;
    _heading = next;
    _field = field;
    // Repaint at most ~40 times a second.
    if (first || _noSensor || now.difference(_lastPaint).inMilliseconds >= 25) {
      _lastPaint = now;
      setState(() => _noSensor = false);
    }
  }

  void _setStyle(QiblaStyle s) {
    setState(() => _style = s);
    if (Get.isRegistered<SettingsService>()) {
      Get.find<SettingsService>().prefs.setString(QiblaPage.styleKey, s.name);
    }
  }

  double _unwrap(double target) {
    var d = (target - _lastDial) % 360;
    if (d > 180) d -= 360;
    if (d < -180) d += 360;
    _dialTurns += d;
    _lastDial = target;
    return _dialTurns;
  }

  /// Interference / calibration check: Earth's field is ~25–65 µT.
  bool get _lowAccuracy {
    if (_heading == null) return false;
    if (_field < 20 || _field > 75) return true;
    if (_recent.length < 10) return false;
    final recent = _recent.length > 20
        ? _recent.sublist(_recent.length - 20)
        : _recent;
    // Large jitter while the user is holding still also means poor accuracy.
    final mean = recent.reduce((a, b) => a + b) / recent.length;
    final spread = recent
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
            const SizedBox(height: 12),
            _StylePicker(selected: _style, onChanged: _setStyle),
            const SizedBox(height: 14),
            Center(
              child: SizedBox(
                width: 300,
                height: 300,
                child: _QiblaDial(
                  style: _style,
                  size: 300,
                  dialDegrees: _unwrap(-(h ?? 0)),
                  qibla: q,
                  aligned: aligned,
                  hasHeading: h != null,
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
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                maxLines: 1,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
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

/// Visual styles the user can choose for the Qibla screen.
enum QiblaStyle {
  classic('Classic', Icons.explore_rounded),
  arrow('Arrow', Icons.navigation_rounded),
  kaaba('Kaaba', Icons.mosque_rounded),
  golden('Golden', Icons.brightness_7_rounded),
  minimal('Minimal', Icons.radio_button_unchecked_rounded);

  const QiblaStyle(this.label, this.icon);
  final String label;
  final IconData icon;
}

class _StylePicker extends StatelessWidget {
  const _StylePicker({required this.selected, required this.onChanged});
  final QiblaStyle selected;
  final ValueChanged<QiblaStyle> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: QiblaStyle.values.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final s = QiblaStyle.values[i];
          final on = s == selected;
          return ChoiceChip(
            tooltip: s.label.tr,
            showCheckmark: false,
            avatar: Icon(
              s.icon,
              size: 18,
              color: on ? Colors.white : theme.colorScheme.primary,
            ),
            label: Text(s.label.tr),
            labelStyle: TextStyle(
              color: on ? Colors.white : theme.colorScheme.onSurface,
              fontWeight: FontWeight.w600,
            ),
            selectedColor: theme.colorScheme.primary,
            selected: on,
            onSelected: (_) => onChanged(s),
          );
        },
      ),
    );
  }
}

/// Draws the chosen style. [dialDegrees] rotates the compass card so that
/// north on the card points to real north; the Qibla marker sits on the
/// card at [qibla] degrees, so it always points at Makkah.
class _QiblaDial extends StatelessWidget {
  const _QiblaDial({
    required this.style,
    required this.size,
    required this.dialDegrees,
    required this.qibla,
    required this.aligned,
    required this.hasHeading,
  });

  final QiblaStyle style;
  final double size;
  final double dialDegrees;
  final double qibla;
  final bool aligned;
  final bool hasHeading;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final dial = TweenAnimationBuilder<double>(
      tween: Tween(end: dialDegrees),
      duration: const Duration(milliseconds: 120),
      builder: (_, deg, child) =>
          Transform.rotate(angle: deg * math.pi / 180, child: child),
      child: SizedBox.square(
        dimension: size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            CustomPaint(
              size: Size.square(size),
              painter: _DialPainter(
                style: style,
                qibla: qibla,
                color: theme.colorScheme.onSurface,
                primary: theme.colorScheme.primary,
                dark: dark,
              ),
            ),
            if (style != QiblaStyle.arrow)
              // Kaaba marker on the ring at the Qibla bearing.
              Transform.rotate(
                angle: qibla * math.pi / 180,
                child: SizedBox.square(
                  dimension: size,
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: Padding(
                      padding: EdgeInsets.only(
                        top: style == QiblaStyle.kaaba ? 0 : size * 0.02,
                      ),
                      child: Transform.rotate(
                        angle: -qibla * math.pi / 180,
                        child: _KaabaIcon(
                          size: style == QiblaStyle.kaaba
                              ? size * 0.16
                              : size * 0.1,
                          glow: aligned,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            if (style == QiblaStyle.arrow ||
                style == QiblaStyle.classic ||
                style == QiblaStyle.golden)
              Transform.rotate(
                angle: qibla * math.pi / 180,
                child: _Needle(size: size, style: style, aligned: aligned),
              ),
          ],
        ),
      ),
    );
    return Center(
      child: SizedBox.square(
        dimension: size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            dial,
            // Fixed pointer at the top: "the way the phone faces".
            Align(
              alignment: Alignment.topCenter,
              child: Transform.translate(
                offset: const Offset(0, -10),
                child: Icon(
                  Icons.arrow_drop_down_rounded,
                  size: 40,
                  color: aligned
                      ? const Color(0xFF16A34A)
                      : theme.colorScheme.onSurface.withValues(alpha: 0.7),
                ),
              ),
            ),
            if (style == QiblaStyle.kaaba || style == QiblaStyle.minimal)
              _CenterReadout(
                aligned: aligned,
                hasHeading: hasHeading,
                minimal: style == QiblaStyle.minimal,
              ),
          ],
        ),
      ),
    );
  }
}

class _CenterReadout extends StatelessWidget {
  const _CenterReadout({
    required this.aligned,
    required this.hasHeading,
    required this.minimal,
  });
  final bool aligned;
  final bool hasHeading;
  final bool minimal;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      width: minimal ? 18 : 96,
      height: minimal ? 18 : 96,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: aligned
            ? const Color(0xFF16A34A)
            : minimal
            ? theme.colorScheme.primary
            : theme.colorScheme.surface,
        border: minimal
            ? null
            : Border.all(
                color: theme.colorScheme.primary.withValues(alpha: 0.3),
                width: 2,
              ),
        boxShadow: [
          BoxShadow(
            color: (aligned ? const Color(0xFF16A34A) : Colors.black)
                .withValues(alpha: aligned ? 0.5 : 0.08),
            blurRadius: aligned ? 24 : 12,
          ),
        ],
      ),
      child: minimal
          ? null
          : Center(
              child: Text(
                'ٱلْقِبْلَة',
                textDirection: TextDirection.rtl,
                style: TextStyle(
                  fontFamily: 'Amiri',
                  fontSize: 22,
                  color: aligned ? Colors.white : theme.colorScheme.primary,
                ),
              ),
            ),
    );
  }
}

class _Needle extends StatelessWidget {
  const _Needle({
    required this.size,
    required this.style,
    required this.aligned,
  });
  final double size;
  final QiblaStyle style;
  final bool aligned;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _NeedlePainter(
        style: style,
        aligned: aligned,
        surface: Theme.of(context).colorScheme.surface,
      ),
    );
  }
}

class _NeedlePainter extends CustomPainter {
  _NeedlePainter({
    required this.style,
    required this.aligned,
    required this.surface,
  });
  final QiblaStyle style;
  final bool aligned;
  final Color surface;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    final ok = aligned ? const Color(0xFF16A34A) : null;
    if (style == QiblaStyle.arrow) {
      final path = Path()
        ..moveTo(c.dx, c.dy - r * 0.78)
        ..lineTo(c.dx + r * 0.22, c.dy - r * 0.18)
        ..lineTo(c.dx + r * 0.07, c.dy - r * 0.22)
        ..lineTo(c.dx + r * 0.07, c.dy + r * 0.45)
        ..lineTo(c.dx - r * 0.07, c.dy + r * 0.45)
        ..lineTo(c.dx - r * 0.07, c.dy - r * 0.22)
        ..lineTo(c.dx - r * 0.22, c.dy - r * 0.18)
        ..close();
      canvas.drawShadow(path, Colors.black, 6, false);
      canvas.drawPath(
        path,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: ok != null
                ? [const Color(0xFF4ADE80), ok]
                : const [Color(0xFFF1D77A), Color(0xFFB8860B)],
          ).createShader(Rect.fromCircle(center: c, radius: r)),
      );
      return;
    }
    // Diamond needle: gold half points to Qibla.
    final w = r * (style == QiblaStyle.golden ? 0.11 : 0.08);
    final tip = Path()
      ..moveTo(c.dx, c.dy - r * 0.66)
      ..lineTo(c.dx + w, c.dy)
      ..lineTo(c.dx - w, c.dy)
      ..close();
    final tail = Path()
      ..moveTo(c.dx, c.dy + r * 0.42)
      ..lineTo(c.dx + w, c.dy)
      ..lineTo(c.dx - w, c.dy)
      ..close();
    canvas.drawShadow(tip, Colors.black, 4, false);
    canvas.drawPath(tip, Paint()..color = ok ?? AppColors.accent);
    canvas.drawPath(tail, Paint()..color = const Color(0xFF94A3B8));
    canvas.drawCircle(c, w * 1.1, Paint()..color = ok ?? AppColors.accent);
    canvas.drawCircle(c, w * 0.5, Paint()..color = surface);
  }

  @override
  bool shouldRepaint(covariant _NeedlePainter o) =>
      o.aligned != aligned || o.style != style;
}

class _DialPainter extends CustomPainter {
  _DialPainter({
    required this.style,
    required this.qibla,
    required this.color,
    required this.primary,
    required this.dark,
  });

  final QiblaStyle style;
  final double qibla;
  final Color color;
  final Color primary;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2 - 4;
    switch (style) {
      case QiblaStyle.classic:
        _face(
          canvas,
          c,
          r,
          fill: dark ? const Color(0xFF0F2219) : Colors.white,
          ring: primary,
        );
        _ticks(canvas, c, r, color);
        _letters(canvas, c, r * 0.72, color, 18);
      case QiblaStyle.arrow:
        canvas.drawCircle(
          c,
          r,
          Paint()
            ..shader = const RadialGradient(
              colors: [Color(0xFF0E7A57), Color(0xFF053425)],
            ).createShader(Rect.fromCircle(center: c, radius: r)),
        );
        _ticks(canvas, c, r, Colors.white70, major: Colors.white);
        _letters(canvas, c, r * 0.74, Colors.white, 18);
      case QiblaStyle.kaaba:
        _face(
          canvas,
          c,
          r,
          fill: dark ? const Color(0xFF0F2219) : const Color(0xFFF7F3E6),
          ring: AppColors.accent,
        );
        // Arc highlighting the Qibla sector.
        final rect = Rect.fromCircle(center: c, radius: r - 18);
        canvas.drawArc(
          rect,
          (qibla - 90 - 12) * math.pi / 180,
          24 * math.pi / 180,
          false,
          Paint()
            ..color = AppColors.accent.withValues(alpha: 0.5)
            ..strokeWidth = 14
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round,
        );
        _ticks(canvas, c, r, color.withValues(alpha: 0.5));
        _letters(canvas, c, r * 0.78, color, 15);
      case QiblaStyle.golden:
        canvas.drawCircle(
          c,
          r,
          Paint()
            ..shader = AppColors.goldSheen.createShader(
              Rect.fromCircle(center: c, radius: r),
            ),
        );
        canvas.drawCircle(
          c,
          r * 0.9,
          Paint()
            ..color = dark ? const Color(0xFF071C14) : const Color(0xFF07402E),
        );
        _star(canvas, c, r * 0.5, AppColors.accent.withValues(alpha: 0.35));
        _ticks(
          canvas,
          c,
          r * 0.9,
          AppColors.accent.withValues(alpha: 0.7),
          major: AppColors.accent,
        );
        _letters(canvas, c, r * 0.68, AppColors.goldLight, 18);
      case QiblaStyle.minimal:
        canvas.drawCircle(
          c,
          r,
          Paint()
            ..color = color.withValues(alpha: 0.12)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
        for (var a = 0; a < 360; a += 30) {
          final rad = a * math.pi / 180;
          final dir = Offset(math.sin(rad), -math.cos(rad));
          canvas.drawCircle(
            c + dir * (r - 14),
            a % 90 == 0 ? 4 : 2.5,
            Paint()..color = color.withValues(alpha: a == 0 ? 0.9 : 0.35),
          );
        }
        // Line from centre to the Qibla.
        final rad = qibla * math.pi / 180;
        final dir = Offset(math.sin(rad), -math.cos(rad));
        canvas.drawLine(
          c,
          c + dir * (r * 0.78),
          Paint()
            ..color = primary
            ..strokeWidth = 5
            ..strokeCap = StrokeCap.round,
        );
        _letters(canvas, c, r * 0.86, color, 14, onlyNorth: true);
    }
  }

  void _face(
    Canvas canvas,
    Offset c,
    double r, {
    required Color fill,
    required Color ring,
  }) {
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.08)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
    );
    canvas.drawCircle(c, r, Paint()..color = fill);
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..color = ring
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );
  }

  void _ticks(Canvas canvas, Offset c, double r, Color minor, {Color? major}) {
    for (var a = 0; a < 360; a += 5) {
      final rad = a * math.pi / 180;
      final dir = Offset(math.sin(rad), -math.cos(rad));
      final isMajor = a % 30 == 0;
      final len = a % 90 == 0
          ? 16.0
          : isMajor
          ? 12.0
          : 6.0;
      canvas.drawLine(
        c + dir * (r - 6),
        c + dir * (r - 6 - len),
        Paint()
          ..color = isMajor ? (major ?? minor) : minor.withValues(alpha: 0.5)
          ..strokeWidth = isMajor ? 2 : 1,
      );
    }
  }

  void _letters(
    Canvas canvas,
    Offset c,
    double r,
    Color color,
    double fs, {
    bool onlyNorth = false,
  }) {
    // Cardinal points name physical directions: never mirrored in RTL.
    const labels = {'N': 0.0, 'E': 90.0, 'S': 180.0, 'W': 270.0};
    final urdu = L10n.isUrdu;
    for (final e in labels.entries) {
      if (onlyNorth && e.key != 'N') continue;
      final rad = e.value * math.pi / 180;
      final pos = c + Offset(math.sin(rad), -math.cos(rad)) * r;
      final tp = TextPainter(
        text: TextSpan(
          text: 'compass.${e.key}'.tr,
          style: TextStyle(
            fontFamilyFallback: const [AppFonts.urdu],
            fontSize: urdu ? fs * 0.8 : fs,
            fontWeight: FontWeight.w800,
            color: e.key == 'N' ? const Color(0xFFE11D48) : color,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      canvas.save();
      canvas.translate(pos.dx, pos.dy);
      canvas.rotate(rad);
      tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
      canvas.restore();
    }
  }

  void _star(Canvas canvas, Offset c, double r, Color color) {
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    for (final rot in [0.0, math.pi / 4]) {
      final path = Path();
      for (var i = 0; i < 4; i++) {
        final a = rot + i * math.pi / 2 + math.pi / 4;
        final pt = Offset(c.dx + r * math.cos(a), c.dy + r * math.sin(a));
        i == 0 ? path.moveTo(pt.dx, pt.dy) : path.lineTo(pt.dx, pt.dy);
      }
      path.close();
      canvas.drawPath(path, p);
    }
  }

  @override
  bool shouldRepaint(covariant _DialPainter o) =>
      o.style != style ||
      o.qibla != qibla ||
      o.color != color ||
      o.dark != dark;
}

/// Small drawn Kaaba (no emoji, so it looks the same on every phone).
class _KaabaIcon extends StatelessWidget {
  const _KaabaIcon({required this.size, this.glow = false});
  final double size;
  final bool glow;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: glow
          ? BoxDecoration(
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF16A34A).withValues(alpha: 0.6),
                  blurRadius: size * 0.6,
                ),
              ],
            )
          : null,
      child: CustomPaint(painter: _KaabaPainter()),
    );
  }
}

class _KaabaPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    final body = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.12, h * 0.18, w * 0.76, h * 0.7),
      Radius.circular(w * 0.06),
    );
    canvas.drawRRect(body, Paint()..color = const Color(0xFF111111));
    canvas.drawRect(
      Rect.fromLTWH(w * 0.12, h * 0.32, w * 0.76, h * 0.09),
      Paint()..color = AppColors.accent,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.6, h * 0.5, w * 0.14, h * 0.26),
        Radius.circular(w * 0.03),
      ),
      Paint()..color = AppColors.accent.withValues(alpha: 0.9),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

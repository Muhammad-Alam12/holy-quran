import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:sensors_plus/sensors_plus.dart';

import '../../core/services/settings_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/geomag.dart';
import '../../core/utils/prayer_calc.dart';
import '../prayer/location_service.dart';
import '../prayer/prayer_pages.dart' show showLocationDialog;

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

/// Tilt-compensated compass with smoothing, true-north correction (WMM2025),
/// interference detection and alignment haptics.
class QiblaCompass {
  QiblaCompass();

  final ValueNotifier<double?> heading = ValueNotifier<double?>(null);
  final ValueNotifier<bool> flat = ValueNotifier<bool>(true);
  final ValueNotifier<double> fieldStrength = ValueNotifier<double>(0);
  final ValueNotifier<bool> noSensor = ValueNotifier<bool>(false);

  StreamSubscription<AccelerometerEvent>? _acc;
  StreamSubscription<MagnetometerEvent>? _mag;
  List<double>? _g;
  List<double>? _m;
  Timer? _watchdog;

  void start() {
    _acc = accelerometerEventStream(samplingPeriod: SensorInterval.gameInterval)
        .listen(
          (e) {
            _g = _lowPass(_g, [e.x, e.y, e.z], 0.15);
          },
          onError: (_) => noSensor.value = true,
          cancelOnError: false,
        );
    _mag = magnetometerEventStream(samplingPeriod: SensorInterval.gameInterval)
        .listen(_onMag, onError: (_) => noSensor.value = true);
    // If no reading arrives in 3 s the phone has no magnetometer.
    _watchdog = Timer(const Duration(seconds: 3), () {
      if (heading.value == null) noSensor.value = true;
    });
  }

  static List<double> _lowPass(List<double>? prev, List<double> v, double a) =>
      prev == null
      ? v
      : [for (var i = 0; i < 3; i++) prev[i] + a * (v[i] - prev[i])];

  void _onMag(MagnetometerEvent e) {
    _m = _lowPass(_m, [e.x, e.y, e.z], 0.2);
    final g = _g, m = _m;
    if (g == null || m == null) return;
    final h = computeHeading(g, m);
    if (h == null) return;
    fieldStrength.value = math.sqrt(m[0] * m[0] + m[1] * m[1] + m[2] * m[2]);
    final gn = math.sqrt(g[0] * g[0] + g[1] * g[1] + g[2] * g[2]);
    flat.value = gn > 0 && (g[2] / gn) > 0.8;
    final prev = heading.value;
    if (prev == null) {
      heading.value = h;
      noSensor.value = false;
      return;
    }
    // Shortest-path exponential smoothing; adapt faster to big turns.
    final diff = shortestDelta(prev, h);
    final alpha = diff.abs() > 25
        ? 0.35
        : diff.abs() > 6
        ? 0.18
        : 0.08;
    heading.value = (prev + diff * alpha + 360) % 360;
  }

  /// Device azimuth (degrees clockwise from magnetic north) of the phone's
  /// top edge, from gravity [g] and magnetic field [m] (Android convention:
  /// H = M × G, N = G × H, azimuth = atan2(Hy, Ny)).
  static double? computeHeading(List<double> g, List<double> m) {
    final ax = g[0], ay = g[1], az = g[2];
    final ex = m[0], ey = m[1], ez = m[2];
    var hx = ey * az - ez * ay;
    var hy = ez * ax - ex * az;
    var hz = ex * ay - ey * ax;
    final nh = math.sqrt(hx * hx + hy * hy + hz * hz);
    if (nh < 0.1) return null;
    hx /= nh;
    hy /= nh;
    hz /= nh;
    final na = math.sqrt(ax * ax + ay * ay + az * az);
    if (na < 0.1) return null;
    final nax = ax / na, naz = az / na;
    final my = naz * hx - nax * hz;
    final deg = math.atan2(hy, my) * 180 / math.pi;
    return (deg + 360) % 360;
  }

  /// Signed smallest rotation from [from] to [to] in degrees (-180..180].
  static double shortestDelta(double from, double to) {
    var d = (to - from) % 360;
    if (d > 180) d -= 360;
    if (d <= -180) d += 360;
    return d;
  }

  void dispose() {
    _watchdog?.cancel();
    _acc?.cancel();
    _mag?.cancel();
    heading.dispose();
    flat.dispose();
    fieldStrength.dispose();
    noSensor.dispose();
  }
}

class QiblaPage extends StatefulWidget {
  const QiblaPage({super.key});

  static const styleKey = 'qibla_style';
  static const trueNorthKey = 'qibla_true_north';

  @override
  State<QiblaPage> createState() => _QiblaPageState();
}

class _QiblaPageState extends State<QiblaPage> {
  final compass = QiblaCompass();
  late QiblaStyle style;
  late bool trueNorth;
  bool _wasAligned = false;

  // Continuous (unwrapped) angles so the dial never spins the long way.
  double _dialTurns = 0;
  double _lastDial = 0;

  SettingsService get _s => Get.find<SettingsService>();

  @override
  void initState() {
    super.initState();
    final p = _s.prefs;
    style = QiblaStyle.values.firstWhere(
      (e) => e.name == p.getString(QiblaPage.styleKey),
      orElse: () => QiblaStyle.classic,
    );
    trueNorth = p.getBool(QiblaPage.trueNorthKey) ?? true;
    try {
      compass.start();
    } catch (_) {
      compass.noSensor.value = true;
    }
  }

  @override
  void dispose() {
    compass.dispose();
    super.dispose();
  }

  void _setStyle(QiblaStyle s) {
    setState(() => style = s);
    _s.prefs.setString(QiblaPage.styleKey, s.name);
  }

  void _setTrueNorth(bool v) {
    setState(() => trueNorth = v);
    _s.prefs.setBool(QiblaPage.trueNorthKey, v);
  }

  double _unwrap(double target) {
    final d = QiblaCompass.shortestDelta(_lastDial, target);
    _dialTurns += d;
    _lastDial = target;
    return _dialTurns;
  }

  @override
  Widget build(BuildContext context) {
    final loc = Get.find<LocationService>();
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Qibla'),
        actions: [
          IconButton(
            tooltip: 'Location',
            icon: const Icon(Icons.edit_location_alt_rounded),
            onPressed: showLocationDialog,
          ),
          IconButton(
            tooltip: 'Compass settings',
            icon: const Icon(Icons.tune_rounded),
            onPressed: _showSettings,
          ),
        ],
      ),
      body: Obx(() {
        if (!loc.hasLocation) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const _KaabaIcon(size: 64),
                  const SizedBox(height: 16),
                  Text(
                    'Set your location to find the Qibla',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: showLocationDialog,
                    icon: const Icon(Icons.my_location_rounded),
                    label: const Text('Set location first'),
                  ),
                ],
              ),
            ),
          );
        }
        final lat = loc.lat.value!, lng = loc.lng.value!;
        final qibla = PrayerCalc.qiblaBearing(lat, lng);
        final decl = Geomag.declination(lat, lng);
        final distance = _distanceKm(lat, lng);
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
          children: [
            _StylePicker(selected: style, onChanged: _setStyle),
            const SizedBox(height: 12),
            ValueListenableBuilder<bool>(
              valueListenable: compass.noSensor,
              builder: (_, noSensor, _) => ValueListenableBuilder<double?>(
                valueListenable: compass.heading,
                builder: (context, magHeading, _) {
                  final h = magHeading == null
                      ? null
                      : (magHeading + (trueNorth ? decl : 0) + 360) % 360;
                  final rel = h == null ? qibla : (qibla - h + 360) % 360;
                  final offset = QiblaCompass.shortestDelta(0, rel);
                  final aligned = h != null && offset.abs() <= 3;
                  if (aligned && !_wasAligned) {
                    HapticFeedback.mediumImpact();
                  }
                  _wasAligned = aligned;
                  final dial = _unwrap(-(h ?? 0));
                  return Column(
                    children: [
                      _StatusBanner(
                        heading: h,
                        offset: offset,
                        aligned: aligned,
                        noSensor: noSensor,
                        qibla: qibla,
                      ),
                      const SizedBox(height: 18),
                      AspectRatio(
                        aspectRatio: 1,
                        child: LayoutBuilder(
                          builder: (_, c) => _QiblaDial(
                            style: style,
                            size: math.min(c.maxWidth, 360),
                            dialDegrees: dial,
                            qibla: qibla,
                            aligned: aligned,
                            hasHeading: h != null,
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
            const SizedBox(height: 18),
            _InfoRow(
              items: [
                ('Qibla', '${qibla.toStringAsFixed(1)}°'),
                ('Makkah', '${_fmtKm(distance)} km'),
                (
                  'Declination',
                  '${decl >= 0 ? '+' : ''}${decl.toStringAsFixed(1)}°',
                ),
              ],
            ),
            const SizedBox(height: 12),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.place_rounded),
                    title: Text(
                      loc.label.value.isEmpty
                          ? '${lat.toStringAsFixed(3)}, ${lng.toStringAsFixed(3)}'
                          : loc.label.value,
                    ),
                    subtitle: const Text('Tap to change location'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: showLocationDialog,
                  ),
                  const Divider(indent: 16, endIndent: 16),
                  ValueListenableBuilder<double>(
                    valueListenable: compass.fieldStrength,
                    builder: (_, f, _) => ValueListenableBuilder<bool>(
                      valueListenable: compass.flat,
                      builder: (_, isFlat, _) {
                        final interference = f > 0 && (f < 20 || f > 75);
                        if (f == 0) {
                          return const ListTile(
                            leading: Icon(Icons.sensors_rounded),
                            title: Text('Compass sensor'),
                            subtitle: Text('Waiting for the sensor…'),
                          );
                        }
                        return ListTile(
                          leading: Icon(
                            interference || !isFlat
                                ? Icons.warning_amber_rounded
                                : Icons.verified_rounded,
                            color: interference || !isFlat
                                ? Colors.orange
                                : theme.colorScheme.primary,
                          ),
                          title: Text(
                            interference
                                ? 'Magnetic interference — calibrate'
                                : !isFlat
                                ? 'Hold your phone flat'
                                : 'Compass accuracy good',
                          ),
                          subtitle: Text(
                            'Field ${f.toStringAsFixed(0)} µT (normal 25–65). '
                            'Move away from metal, then wave the phone '
                            'in a figure-8.',
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      }),
    );
  }

  static double _distanceKm(double lat, double lng) {
    const kLat = 21.422487, kLng = 39.826206, r = 6371.0;
    double rad(double d) => d * math.pi / 180;
    final dLat = rad(kLat - lat), dLng = rad(kLng - lng);
    final a =
        math.pow(math.sin(dLat / 2), 2) +
        math.cos(rad(lat)) *
            math.cos(rad(kLat)) *
            math.pow(math.sin(dLng / 2), 2);
    return 2 * r * math.asin(math.sqrt(a));
  }

  static String _fmtKm(double km) {
    final s = km.round().toString();
    return s.replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');
  }

  void _showSettings() {
    Get.bottomSheet(
      StatefulBuilder(
        builder: (context, set) {
          final theme = Theme.of(context);
          return Container(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(28),
              ),
            ),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Compass settings', style: theme.textTheme.titleLarge),
                  const SizedBox(height: 12),
                  Text('Style', style: theme.textTheme.labelLarge),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final s in QiblaStyle.values)
                        ChoiceChip(
                          avatar: Icon(s.icon, size: 18),
                          label: Text(s.label),
                          selected: style == s,
                          onSelected: (_) {
                            _setStyle(s);
                            set(() {});
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Use true north'),
                    subtitle: const Text(
                      'Corrects the phone\'s magnetic north with the World '
                      'Magnetic Model 2025 (recommended).',
                    ),
                    value: trueNorth,
                    onChanged: (v) {
                      _setTrueNorth(v);
                      set(() {});
                    },
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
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
            showCheckmark: false,
            avatar: Icon(
              s.icon,
              size: 18,
              color: on ? Colors.white : theme.colorScheme.primary,
            ),
            label: Text(s.label),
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

class _StatusBanner extends StatelessWidget {
  const _StatusBanner({
    required this.heading,
    required this.offset,
    required this.aligned,
    required this.noSensor,
    required this.qibla,
  });

  final double? heading;
  final double offset;
  final bool aligned;
  final bool noSensor;
  final double qibla;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final String title;
    final String sub;
    if (noSensor && heading == null) {
      title = 'No compass sensor';
      sub =
          'Face ${qibla.toStringAsFixed(0)}° from north using another compass.';
    } else if (heading == null) {
      title = 'Starting compass…';
      sub = 'Hold your phone flat';
    } else if (aligned) {
      title = 'You are facing the Qibla';
      sub = 'Heading ${heading!.toStringAsFixed(0)}°';
    } else {
      final dir = offset > 0 ? 'right' : 'left';
      title = 'Turn $dir ${offset.abs().toStringAsFixed(0)}°';
      sub =
          'Heading ${heading!.toStringAsFixed(0)}° • Qibla ${qibla.toStringAsFixed(0)}°';
    }
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        gradient: aligned
            ? const LinearGradient(
                colors: [Color(0xFF16A34A), Color(0xFF0B6E4F)],
              )
            : AppColors.headerGradient,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Icon(
            aligned
                ? Icons.check_circle_rounded
                : heading == null
                ? Icons.explore_rounded
                : offset > 0
                ? Icons.rotate_right_rounded
                : Icons.rotate_left_rounded,
            color: Colors.white,
            size: 30,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  sub,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: Colors.white70,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.items});
  final List<(String, String)> items;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(width: 10),
          Expanded(
            child: Container(
              height: 72,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: theme.cardTheme.color,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: theme.dividerColor),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  FittedBox(
                    child: Text(
                      items[i].$2,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(items[i].$1, style: theme.textTheme.labelSmall),
                ],
              ),
            ),
          ),
        ],
      ],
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
            ..shader = AppColors.goldGradient.createShader(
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
        _letters(canvas, c, r * 0.68, AppColors.accentSoft, 18);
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
    const labels = {'N': 0.0, 'E': 90.0, 'S': 180.0, 'W': 270.0};
    for (final e in labels.entries) {
      if (onlyNorth && e.key != 'N') continue;
      final rad = e.value * math.pi / 180;
      final pos = c + Offset(math.sin(rad), -math.cos(rad)) * r;
      final tp = TextPainter(
        text: TextSpan(
          text: e.key,
          style: TextStyle(
            fontFamily: 'Roboto',
            fontSize: fs,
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

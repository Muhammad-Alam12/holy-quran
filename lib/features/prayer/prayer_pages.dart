import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sensors_plus/sensors_plus.dart';

import '../../app/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/premium.dart';
import '../../core/utils/prayer_calc.dart';
import '../../core/services/settings_service.dart';
import 'location_service.dart';

/// Prayer times for [day] using the method and minute adjustments chosen
/// in Settings, in this phone's time zone.
Map<String, DateTime?> prayerTimesFor(DateTime day, double lat, double lng) {
  final s = Get.find<SettingsService>();
  final m = PrayerMethod.byKey(s.prayerMethod.value);
  final tz =
      DateTime(day.year, day.month, day.day, 12).timeZoneOffset.inMinutes /
      60.0;
  return PrayerCalc.compute(
    day,
    lat,
    lng,
    tz,
    fajrDeg: m.fajr,
    maghribDeg: m.maghrib,
    ishaDeg: m.isha,
    offsets: Map<String, int>.from(s.prayerOffsets),
  );
}

String fmtTime(DateTime? t) {
  if (t == null) return '--:--';
  final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
  final m = t.minute.toString().padLeft(2, '0');
  return '$h:$m ${t.hour < 12 ? 'AM' : 'PM'}';
}

Future<void> showLocationDialog() async {
  final loc = Get.find<LocationService>();
  final latC = TextEditingController(text: loc.lat.value?.toString() ?? '');
  final lngC = TextEditingController(text: loc.lng.value?.toString() ?? '');
  final nameC = TextEditingController(text: loc.label.value);
  await Get.dialog(
    AlertDialog(
      title: Text('Set location'.tr),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FilledButton.icon(
            icon: const Icon(Icons.my_location_rounded),
            label: Text('Use my current location'.tr),
            onPressed: () async {
              final err = await loc.detect();
              Get.back();
              if (err != null) {
                Get.snackbar(
                  'Location',
                  err,
                  snackPosition: SnackPosition.BOTTOM,
                );
              }
            },
          ),
          const SizedBox(height: 12),
          Text('or enter coordinates'.tr),
          TextField(
            controller: nameC,
            decoration: const InputDecoration(labelText: 'City name'),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: latC,
            keyboardType: const TextInputType.numberWithOptions(
              signed: true,
              decimal: true,
            ),
            decoration: const InputDecoration(labelText: 'Latitude'),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: lngC,
            keyboardType: const TextInputType.numberWithOptions(
              signed: true,
              decimal: true,
            ),
            decoration: const InputDecoration(labelText: 'Longitude'),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: Get.back, child: Text('Cancel'.tr)),
        FilledButton(
          onPressed: () async {
            final la = double.tryParse(latC.text.trim());
            final lo = double.tryParse(lngC.text.trim());
            if (la == null || lo == null || la.abs() > 90 || lo.abs() > 180) {
              Get.snackbar(
                'Location',
                'Enter a valid latitude and longitude.',
                snackPosition: SnackPosition.BOTTOM,
              );
              return;
            }
            await loc.save(
              la,
              lo,
              nameC.text.trim().isEmpty ? '$la, $lo' : nameC.text.trim(),
            );
            Get.back();
          },
          child: Text('Save'.tr),
        ),
      ],
    ),
  );
}

class PrayerTimesPage extends StatefulWidget {
  const PrayerTimesPage({super.key});

  @override
  State<PrayerTimesPage> createState() => _PrayerTimesPageState();
}

class _PrayerTimesPageState extends State<PrayerTimesPage> {
  DateTime day = DateTime.now();
  late final Timer _tick;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loc = Get.find<LocationService>();
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text('Prayer Times'.tr),
        actions: [
          IconButton(
            tooltip: 'Qibla'.tr,
            icon: const Icon(Icons.explore_rounded),
            onPressed: () => Get.toNamed(AppRoutes.qibla),
          ),
          IconButton(
            tooltip: 'Location'.tr,
            icon: const Icon(Icons.edit_location_alt_rounded),
            onPressed: showLocationDialog,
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
                  const Icon(Icons.location_on_outlined, size: 56),
                  const SizedBox(height: 12),
                  Text(
                    'Set your location to see prayer times.'.tr,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: showLocationDialog,
                    child: Text('Set location'.tr),
                  ),
                ],
              ),
            ),
          );
        }
        final s = Get.find<SettingsService>();
        s.prayerMethod.value;
        s.prayerOffsets.length;
        final times = prayerTimesFor(day, loc.lat.value!, loc.lng.value!);
        final now = DateTime.now();
        final isToday =
            day.year == now.year &&
            day.month == now.month &&
            day.day == now.day;
        String? next;
        if (isToday) {
          for (final k in ['Fajr', 'Dhuhr', 'Asr', 'Maghrib', 'Isha']) {
            final t = times[k];
            if (t != null && t.isAfter(now)) {
              next = k;
              break;
            }
          }
        }
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
          children: [
            HeroPanel(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on_rounded,
                        color: AppColors.gold,
                        size: 18,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          loc.label.value,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const SizedBox(height: 4),
                  if (next != null) ...[
                    Text(
                      '${'Next'.tr}: ${next.tr}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      '${fmtTime(times[next])} • ${'in'.tr} ${_until(times[next]!.difference(now))}',
                      style: const TextStyle(color: Colors.white70),
                    ),
                  ] else
                    Text(
                      '${day.day}/${day.month}/${day.year}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  onPressed: () => setState(
                    () => day = day.subtract(const Duration(days: 1)),
                  ),
                  icon: const Icon(Icons.chevron_left_rounded),
                ),
                TextButton(
                  onPressed: () => setState(() => day = DateTime.now()),
                  child: Text(
                    isToday
                        ? 'Today'.tr
                        : '${day.day}/${day.month}/${day.year}',
                  ),
                ),
                IconButton(
                  onPressed: () =>
                      setState(() => day = day.add(const Duration(days: 1))),
                  icon: const Icon(Icons.chevron_right_rounded),
                ),
              ],
            ),
            Card(
              child: Column(
                children: [
                  for (final e in times.entries)
                    ListTile(
                      selected: e.key == next,
                      leading: Icon(_icon(e.key)),
                      leadingAndTrailingTextStyle: theme.textTheme.titleMedium,
                      title: Text(
                        e.key.tr,
                        style: TextStyle(
                          fontWeight: e.key == next
                              ? FontWeight.w800
                              : FontWeight.w500,
                        ),
                      ),
                      trailing: Text(
                        fmtTime(e.value),
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Builder(
              builder: (_) {
                final m = PrayerMethod.byKey(s.prayerMethod.value);
                return Text(
                  '${'Method'.tr}: ${m.label} — Fajr ${m.fajr}°, Maghrib ${m.maghrib}°, '
                  'Isha ${m.isha}°. ${'prayer_note'.tr}',
                  style: theme.textTheme.bodySmall,
                );
              },
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => Get.toNamed(AppRoutes.prayerSettings),
              icon: const Icon(Icons.tune_rounded),
              label: Text('Prayer settings'.tr),
            ),
          ],
        );
      }),
    );
  }

  static String _until(Duration d) {
    final h = d.inHours, m = d.inMinutes % 60;
    return h > 0 ? '${h}h ${m}m' : '${m}m';
  }

  static IconData _icon(String k) => switch (k) {
    'Fajr' => Icons.wb_twilight_rounded,
    'Sunrise' => Icons.wb_sunny_outlined,
    'Dhuhr' => Icons.wb_sunny_rounded,
    'Asr' => Icons.light_mode_outlined,
    'Sunset' => Icons.wb_twilight_outlined,
    'Maghrib' => Icons.nights_stay_outlined,
    'Isha' => Icons.nightlight_round,
    _ => Icons.dark_mode_rounded,
  };
}

/// Qibla direction with a tilt-compensated magnetometer compass.
class QiblaPage extends StatefulWidget {
  const QiblaPage({super.key});

  @override
  State<QiblaPage> createState() => _QiblaPageState();
}

class _QiblaPageState extends State<QiblaPage> {
  StreamSubscription<AccelerometerEvent>? _acc;
  StreamSubscription<MagnetometerEvent>? _mag;
  List<double>? _g;
  double? _heading;
  bool _noSensor = false;

  @override
  void initState() {
    super.initState();
    _acc = accelerometerEventStream().listen((e) {
      final g = [e.x, e.y, e.z];
      _g = _g == null
          ? g
          : [for (var i = 0; i < 3; i++) _g![i] * 0.8 + g[i] * 0.2];
    }, onError: (_) => setState(() => _noSensor = true));
    _mag = magnetometerEventStream().listen((e) {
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
      final az2 = math.atan2(hy, my) * 180 / math.pi;
      final h = (az2 + 360) % 360;
      setState(() {
        if (_heading == null) {
          _heading = h;
        } else {
          var diff = h - _heading!;
          if (diff > 180) diff -= 360;
          if (diff < -180) diff += 360;
          _heading = (_heading! + diff * 0.15 + 360) % 360;
        }
      });
    }, onError: (_) => setState(() => _noSensor = true));
  }

  @override
  void dispose() {
    _acc?.cancel();
    _mag?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loc = Get.find<LocationService>();
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text('Qibla'.tr)),
      body: Obx(() {
        if (!loc.hasLocation) {
          return Center(
            child: FilledButton(
              onPressed: showLocationDialog,
              child: Text('Set location first'.tr),
            ),
          );
        }
        final q = PrayerCalc.qiblaBearing(loc.lat.value!, loc.lng.value!);
        final h = _heading;
        final rel = h == null ? q : (q - h + 360) % 360;
        final aligned = h != null && (rel < 4 || rel > 356);
        return ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Text(
              'qibla_from_north'.trParams({'d': q.toStringAsFixed(1)}),
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge,
            ),
            Text(
              loc.label.value,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 28),
            Center(
              child: SizedBox(
                width: 280,
                height: 280,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Transform.rotate(
                      angle: -(h ?? 0) * math.pi / 180,
                      child: Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: theme.colorScheme.primary,
                            width: 3,
                          ),
                        ),
                        child: Stack(
                          children: [
                            for (final (label, a) in [
                              ('N', 0.0),
                              ('E', 90.0),
                              ('S', 180.0),
                              ('W', 270.0),
                            ])
                              Align(
                                alignment: Alignment(
                                  math.sin(a * math.pi / 180) * 0.85,
                                  -math.cos(a * math.pi / 180) * 0.85,
                                ),
                                child: Text(
                                  label,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    color: label == 'N'
                                        ? Colors.red
                                        : theme.colorScheme.onSurface,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    Transform.rotate(
                      angle: rel * math.pi / 180,
                      child: Column(
                        children: [
                          Icon(
                            Icons.navigation_rounded,
                            size: 72,
                            color: aligned ? AppColors.birth : AppColors.accent,
                          ),
                          Text('🕋'.tr, style: TextStyle(fontSize: 26)),
                          const Spacer(),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              _noSensor
                  ? 'No compass sensor found. Face ${q.toStringAsFixed(0)}° from north using another compass.'
                  : h == null
                  ? 'Waiting for compass…'
                  : aligned
                  ? 'You are facing the Qibla.'
                  : 'Turn until the arrow points straight up.',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            Text(
              'Hold the phone flat, away from metal and magnets. Move it in a '
              'figure-8 to calibrate. Compass shows magnetic north, which can '
              'differ from true north by a few degrees.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall,
            ),
          ],
        );
      }),
    );
  }
}

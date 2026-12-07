import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/routes/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/prayer_calc.dart';
import 'location_service.dart';

export '../qibla/qibla_page.dart' show QiblaPage, QiblaStyle;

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
      title: const Text('Set location'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FilledButton.icon(
            icon: const Icon(Icons.my_location_rounded),
            label: const Text('Use my current location'),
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
          const Text('or enter coordinates'),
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
        TextButton(onPressed: Get.back, child: const Text('Cancel')),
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
          child: const Text('Save'),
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
        title: const Text('Prayer Times'),
        actions: [
          IconButton(
            tooltip: 'Qibla',
            icon: const Icon(Icons.explore_rounded),
            onPressed: () => Get.toNamed(AppRoutes.qibla),
          ),
          IconButton(
            tooltip: 'Location',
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
                  const Text(
                    'Set your location to see prayer times.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: showLocationDialog,
                    child: const Text('Set location'),
                  ),
                ],
              ),
            ),
          );
        }
        final tz =
            DateTime(
              day.year,
              day.month,
              day.day,
              12,
            ).timeZoneOffset.inMinutes /
            60.0;
        final times = PrayerCalc.compute(
          day,
          loc.lat.value!,
          loc.lng.value!,
          tz,
        );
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
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: AppColors.headerGradient,
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    loc.label.value,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  if (next != null) ...[
                    Text(
                      'Next: $next',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      '${fmtTime(times[next])} • in ${_until(times[next]!.difference(now))}',
                      style: const TextStyle(color: Colors.white70),
                    ),
                  ] else
                    Text(
                      _fmtDay(day),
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
                  child: Text(isToday ? 'Today' : _fmtDay(day)),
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
                      title: Text(
                        e.key,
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
            Text(
              'Method: Shia Ithna-Ashari (Jafari) — Fajr 16°, Maghrib 4°, '
              'Isha 14°; midnight is halfway between sunset and Fajr. Times '
              'use this phone\'s time zone. Check with your local centre.',
              style: theme.textTheme.bodySmall,
            ),
          ],
        );
      }),
    );
  }

  static String _fmtDay(DateTime d) {
    const m = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    const w = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return '${w[d.weekday - 1]}, ${d.day} ${m[d.month - 1]} ${d.year}';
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

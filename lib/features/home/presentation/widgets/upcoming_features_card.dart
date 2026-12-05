import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../app/routes/app_routes.dart';
import '../../../../core/services/settings_service.dart';
import '../../../../core/utils/hijri_utils.dart';
import '../../../calendar/calendar.dart';
import '../../../prayer/location_service.dart';
import '../../../prayer/prayer_pages.dart';

/// Dashboard: next prayer and upcoming Shia occasions (from bundled data).
class UpcomingFeaturesCard extends StatelessWidget {
  const UpcomingFeaturesCard({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final settings = Get.find<SettingsService>();
    final cal = Get.find<CalendarService>();
    final loc = Get.find<LocationService>();
    return Column(
      children: [
        Obx(() {
          final today = HijriUtils.fromGregorian(
            DateTime.now(),
            adjustment: settings.hijriAdjustment.value,
          );
          final next = cal.upcoming(today, count: 3);
          return Card(
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => Get.toNamed(AppRoutes.calendar),
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Upcoming occasions'.tr,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    for (final (e, days) in next)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 5),
                        child: Row(
                          children: [
                            Icon(e.icon, size: 20, color: e.color),
                            const SizedBox(width: 10),
                            Expanded(child: Text(e.localTitle)),
                            Text(
                              days <= 0
                                  ? 'Today'.tr
                                  : days == 1
                                  ? 'Tomorrow'.tr
                                  : 'in_days'.trParams({'n': '$days'}),
                              style: theme.textTheme.labelSmall,
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          );
        }),
        const SizedBox(height: 12),
        Obx(() {
          if (!loc.hasLocation) {
            return Card(
              child: ListTile(
                leading: const Icon(Icons.access_time_rounded),
                title: Text('Prayer times'.tr),
                subtitle: Text('Set your location to see today\'s times'.tr),
                onTap: () => Get.toNamed(AppRoutes.prayerTimes),
              ),
            );
          }
          final now = DateTime.now();
          final t = prayerTimesFor(now, loc.lat.value!, loc.lng.value!);
          final entry = ['Fajr', 'Dhuhr', 'Asr', 'Maghrib', 'Isha']
              .map((k) => MapEntry(k, t[k]))
              .where((e) => e.value != null && e.value!.isAfter(now))
              .firstOrNull;
          return Card(
            child: ListTile(
              leading: const Icon(Icons.access_time_rounded),
              title: Text(
                entry == null
                    ? 'Prayers done for today'.tr
                    : '${'Next'.tr}: ${entry.key.tr} • ${fmtTime(entry.value)}',
              ),
              subtitle: Text(loc.label.value),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Get.toNamed(AppRoutes.prayerTimes),
            ),
          );
        }),
      ],
    );
  }
}

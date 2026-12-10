import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/routes/app_routes.dart';
import '../../core/i18n/l10n.dart';
import '../../core/services/notification_service.dart';
import '../../core/services/settings_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/hijri_utils.dart';
import '../../core/utils/prayer_calc.dart';
import '../../core/widgets/ui_kit.dart';
import '../alarms/alarm_pages.dart';
import 'cities.dart';
import 'location_service.dart';
import 'prayer_service.dart';
import '../../core/services/ads_service.dart';

export 'qibla_page.dart';

/// The shared prayer service (created on first use, e.g. in tests).
PrayerService prayerService() => Get.isRegistered<PrayerService>()
    ? Get.find<PrayerService>()
    : Get.put(PrayerService().init(), permanent: true);

NotificationService? notificationService() =>
    Get.isRegistered<NotificationService>()
    ? Get.find<NotificationService>()
    : null;

/// "4:35 PM" / "4:35 شام" (Urdu names the part of the day).
String fmtTime(DateTime? t) => t == null ? '--:--' : L10n.time(t);

/// h:mm without AM/PM.
String fmtTimeShort(DateTime? t) {
  if (t == null) return '--:--';
  final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
  return '$h:${t.minute.toString().padLeft(2, '0')}';
}

String fmtCountdown(Duration d) {
  if (d.isNegative) d = Duration.zero;
  String two(int v) => v.toString().padLeft(2, '0');
  return '${two(d.inHours)}:${two(d.inMinutes % 60)}:${two(d.inSeconds % 60)}';
}

String fmtUntil(Duration d) {
  final h = d.inHours, m = d.inMinutes % 60;
  return h > 0
      ? '@h h @m min'.trParams({'h': '$h', 'm': '$m'})
      : '@m min'.trParams({'m': '$m'});
}

IconData prayerIcon(String k) => switch (k) {
  'Fajr' => Icons.wb_twilight_rounded,
  'Sunrise' => Icons.wb_sunny_outlined,
  'Dhuhr' => Icons.wb_sunny_rounded,
  'Asr' => Icons.light_mode_outlined,
  'Sunset' => Icons.wb_twilight_outlined,
  'Maghrib' => Icons.nights_stay_outlined,
  'Isha' => Icons.nightlight_round,
  _ => Icons.dark_mode_rounded,
};

void showLocateResult(LocateResult r) {
  if (r == LocateResult.ok) return;
  Get.snackbar(
    'Location'.tr,
    LocationService.messageFor(r),
    snackPosition: SnackPosition.BOTTOM,
    duration: const Duration(seconds: 4),
  );
}

/// Opens the location picker (GPS, city list or coordinates).
Future<void> showLocationDialog() async {
  await Get.to(() => const LocationPickerPage());
}

class PrayerTimesPage extends StatefulWidget {
  const PrayerTimesPage({super.key});

  @override
  State<PrayerTimesPage> createState() => _PrayerTimesPageState();
}

class _PrayerTimesPageState extends State<PrayerTimesPage> {
  DateTime day = DateTime.now();

  @override
  Widget build(BuildContext context) {
    final loc = Get.find<LocationService>();
    final svc = prayerService();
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
          IconButton(
            tooltip: 'Prayer & azan settings'.tr,
            icon: const Icon(Icons.settings_rounded),
            onPressed: () => Get.to(() => const PrayerSettingsPage()),
          ),
        ],
      ),
      body: Obx(() {
        if (!loc.hasLocation) return const _NoLocation();
        // Rebuild on method/offset/location changes and every tick.
        svc.methodKey.value;
        svc.offsets.length;
        final now = svc.now.value;
        final isToday =
            day.year == now.year &&
            day.month == now.month &&
            day.day == now.day;
        final times = isToday ? svc.today : svc.timesFor(day);
        final next = svc.next.value;
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
          children: [
            _NextPrayerHero(
              next: next,
              now: now,
              label: L10n.place(loc.label.value),
            ),
            const _AlertStatusBanner(),
            const SizedBox(height: 14),
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: theme.dividerColor),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    tooltip: 'Previous day'.tr,
                    onPressed: () => setState(
                      () => day = DateTime(day.year, day.month, day.day - 1),
                    ),
                    icon: const Icon(Icons.chevron_left_rounded),
                  ),
                  TextButton(
                    onPressed: () => setState(() => day = DateTime.now()),
                    child: Text(
                      isToday ? 'Today'.tr : HijriUtils.formatGregorian(day),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Next day'.tr,
                    onPressed: () => setState(
                      () => day = DateTime(day.year, day.month, day.day + 1),
                    ),
                    icon: const Icon(Icons.chevron_right_rounded),
                  ),
                ],
              ),
            ),
            PremiumCard(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                children: [
                  for (final k in PrayerCalc.names)
                    _PrayerRow(
                      name: k,
                      time: times[k],
                      isNext:
                          isToday &&
                          next?.name == k &&
                          next != null &&
                          times[k] == next.at,
                      isPast:
                          isToday &&
                          times[k] != null &&
                          times[k]!.isBefore(now),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Text(
              '@method. @maghrib Times follow this phone\'s time zone. Check with your local centre.'
                  .trParams({
                    'method': svc.method.name.tr,
                    'maghrib': svc.method.jafariMidnight
                        ? 'Maghrib is when the eastern redness has gone; midnight is halfway between sunset and Fajr.'
                              .tr
                        : '',
                  }),
              style: theme.textTheme.bodySmall,
            ),
          ],
        );
      }),
    );
  }
}

class _NoLocation extends StatelessWidget {
  const _NoLocation();

  @override
  Widget build(BuildContext context) {
    final loc = Get.find<LocationService>();
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.location_on_outlined,
              size: 56,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 12),
            Text(
              'Set your location to see prayer times.'.tr,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 16),
            Obx(
              () => FilledButton.icon(
                icon: loc.detecting.value
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.my_location_rounded),
                label: Text('Use my current location'.tr),
                onPressed: loc.detecting.value
                    ? null
                    : () async =>
                          showLocateResult(await prayerService().runSetup()),
              ),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              icon: const Icon(Icons.location_city_rounded),
              label: Text('Choose city'.tr),
              onPressed: showLocationDialog,
            ),
          ],
        ),
      ),
    );
  }
}

class _NextPrayerHero extends StatelessWidget {
  const _NextPrayerHero({
    required this.next,
    required this.now,
    required this.label,
  });
  final NextPrayer? next;
  final DateTime now;
  final String label;

  @override
  Widget build(BuildContext context) {
    final loc = Get.find<LocationService>();
    final theme = Theme.of(context);
    // v1.3.0: place chip, next prayer name in gold beside its icon, the
    // time, and the live countdown under a gold ornament.
    return HeroPanel(
      radius: 28,
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsetsDirectional.fromSTEB(8, 4, 12, 4),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: AppColors.accent.withValues(alpha: 0.35),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  loc.source.value == 'gps'
                      ? Icons.my_location_rounded
                      : Icons.location_city_rounded,
                  color: AppColors.goldLight,
                  size: 15,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (next != null) ...[
            Text(
              'Next prayer'.tr,
              style: TextStyle(color: Colors.white.withValues(alpha: 0.72)),
            ),
            const SizedBox(height: 2),
            Row(
              children: [
                Icon(
                  prayerIcon(next!.name),
                  color: AppColors.goldLight,
                  size: 28,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Wrap(
                    crossAxisAlignment: WrapCrossAlignment.end,
                    spacing: 12,
                    children: [
                      Text(
                        next!.name.tr,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 30,
                          fontWeight: FontWeight.w800,
                          height: 1.25,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text(
                          fmtTime(next!.at),
                          style: const TextStyle(
                            color: AppColors.goldLight,
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            OrnamentRule(
              color: AppColors.goldLight.withValues(alpha: 0.75),
              padding: const EdgeInsets.symmetric(vertical: 10),
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerStart,
                    child: Directionality(
                      textDirection: TextDirection.ltr,
                      child: Text(
                        fmtCountdown(next!.left(now)),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 36,
                          fontWeight: FontWeight.w300,
                          letterSpacing: 2,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    'remaining'.tr,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.72),
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ] else
            Text(
              'Prayer times unavailable at this latitude today.'.tr,
              style: const TextStyle(color: Colors.white),
            ),
        ],
      ),
    );
  }
}

class _PrayerRow extends StatelessWidget {
  const _PrayerRow({
    required this.name,
    required this.time,
    required this.isNext,
    required this.isPast,
  });
  final String name;
  final DateTime? time;
  final bool isNext;
  final bool isPast;

  @override
  Widget build(BuildContext context) {
    final svc = prayerService();
    final theme = Theme.of(context);
    final obligatory = PrayerCalc.obligatory.contains(name);
    final muted = theme.colorScheme.onSurface.withValues(alpha: 0.45);
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        // v1.3.0: the next prayer gets a tonal emerald band with a gold edge.
        gradient: isNext
            ? LinearGradient(
                begin: AlignmentDirectional.centerStart,
                end: AlignmentDirectional.centerEnd,
                colors: [
                  theme.colorScheme.primary.withValues(alpha: 0.16),
                  theme.colorScheme.primary.withValues(alpha: 0.05),
                ],
              )
            : null,
        border: isNext
            ? Border.all(color: AppColors.accent.withValues(alpha: 0.6))
            : null,
        borderRadius: BorderRadius.circular(16),
      ),
      child: ListTile(
        leading: IconBadge(
          prayerIcon(name),
          size: 36,
          iconSize: 19,
          color: isNext
              ? theme.colorScheme.primary
              : isPast
              ? muted
              : theme.colorScheme.primary,
        ),
        title: Text(
          name.tr,
          style: TextStyle(
            color: isPast && !isNext ? muted : null,
            fontWeight: isNext
                ? FontWeight.w800
                : obligatory
                ? FontWeight.w600
                : FontWeight.w400,
          ),
        ),
        // Bounded: at large text sizes on small phones the time shrinks
        // instead of the trailing row taking the whole tile.
        trailing: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 170),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    fmtTime(time),
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: isPast && !isNext ? muted : null,
                      fontWeight: isNext ? FontWeight.w800 : null,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
              if (obligatory)
                Obx(() {
                  final on =
                      svc.alarmsEnabled.value &&
                      svc.alarmPrayers.contains(name);
                  return IconButton(
                    tooltip: on ? 'Azan alert on'.tr : 'Azan alert off'.tr,
                    icon: Icon(
                      on
                          ? Icons.notifications_active_rounded
                          : Icons.notifications_off_outlined,
                      color: on ? AppColors.accent : muted,
                    ),
                    onPressed: () async {
                      if (!svc.alarmsEnabled.value) {
                        await svc.setAlarmsEnabled(true);
                        await svc.togglePrayerAlarm(name, true);
                      } else {
                        await svc.togglePrayerAlarm(name, !on);
                      }
                    },
                  );
                })
              else
                const SizedBox(width: 48),
            ],
          ),
        ),
      ),
    );
  }
}

/// Explains and fixes missing notification / exact-alarm permissions.
class _AlertStatusBanner extends StatelessWidget {
  const _AlertStatusBanner();

  @override
  Widget build(BuildContext context) {
    final n = notificationService();
    final svc = prayerService();
    if (n == null) return const SizedBox.shrink();
    return Obx(() {
      if (!svc.alarmsEnabled.value || !n.ready.value) {
        return const SizedBox.shrink();
      }
      String? text;
      String? button;
      Future<void> Function()? action;
      if (!n.notificationsAllowed.value) {
        text = 'Azan alerts need notification permission.'.tr;
        button = 'Allow'.tr;
        action = () async {
          await n.requestNotificationPermission();
          await svc.reschedule();
        };
      } else if (!n.exactAllowed.value) {
        text = 'Allow "Alarms & reminders" so the azan alert comes exactly on time.'
            .tr;
        button = 'Open settings'.tr;
        action = () async {
          await n.requestExactAlarmPermission();
          await svc.reschedule();
        };
      }
      if (text == null) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Card(
          color: AppColors.accent.withValues(alpha: 0.12),
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(14, 10, 8, 10),
            child: Row(
              children: [
                const Icon(Icons.notifications_paused_rounded),
                const SizedBox(width: 10),
                Expanded(child: Text(text)),
                TextButton(onPressed: action, child: Text(button!)),
              ],
            ),
          ),
        ),
      );
    });
  }
}

// ---------------------------------------------------------- location ---

class LocationPickerPage extends StatefulWidget {
  const LocationPickerPage({super.key});

  @override
  State<LocationPickerPage> createState() => _LocationPickerPageState();
}

class _LocationPickerPageState extends State<LocationPickerPage> {
  String q = '';

  @override
  Widget build(BuildContext context) {
    final loc = Get.find<LocationService>();
    final urdu = Get.find<SettingsService>().isUrdu;
    final query = q.toLowerCase();
    final cities = Cities.all
        .where(
          (c) =>
              query.isEmpty ||
              c.name.toLowerCase().contains(query) ||
              c.urdu.contains(q) ||
              c.country.toLowerCase().contains(query),
        )
        .toList();
    return Scaffold(
      appBar: AppBar(title: Text('Choose location'.tr)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Search city'.tr,
                prefixIcon: const Icon(Icons.search_rounded),
              ),
              onChanged: (v) => setState(() => q = v.trim()),
            ),
          ),
          Obx(
            () => ListTile(
              leading: loc.detecting.value
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(
                      Icons.my_location_rounded,
                      color: Theme.of(context).colorScheme.primary,
                    ),
              title: Text('Use my current location'.tr),
              subtitle: Text('Updates automatically when you travel'.tr),
              onTap: loc.detecting.value
                  ? null
                  : () async {
                      final r = await loc.detect();
                      if (r == LocateResult.ok) {
                        Get.back();
                      } else {
                        showLocateResult(r);
                        if (r == LocateResult.deniedForever) {
                          await loc.openSettings();
                        }
                      }
                    },
            ),
          ),
          ListTile(
            leading: const Icon(Icons.pin_drop_outlined),
            title: Text('Enter coordinates'.tr),
            onTap: _coordinatesDialog,
          ),
          const Divider(height: 1),
          Expanded(
            child: ListView.builder(
              itemCount: cities.length,
              itemBuilder: (_, i) {
                final c = cities[i];
                return ListTile(
                  title: Text(urdu ? c.urdu : c.name),
                  subtitle: Text(c.country.tr),
                  trailing: loc.label.value == c.name
                      ? const Icon(Icons.check_rounded)
                      : null,
                  onTap: () async {
                    await loc.pickCity(c);
                    Get.back();
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _coordinatesDialog() {
    final loc = Get.find<LocationService>();
    final latC = TextEditingController(text: loc.lat.value?.toString() ?? '');
    final lngC = TextEditingController(text: loc.lng.value?.toString() ?? '');
    final nameC = TextEditingController();
    Get.dialog(
      AlertDialog(
        title: Text('Enter coordinates'.tr),
        // Scrolls on short screens / large text instead of overflowing.
        scrollable: true,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameC,
              decoration: InputDecoration(labelText: 'City name'.tr),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: latC,
              keyboardType: const TextInputType.numberWithOptions(
                signed: true,
                decimal: true,
              ),
              decoration: InputDecoration(labelText: 'Latitude'.tr),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: lngC,
              keyboardType: const TextInputType.numberWithOptions(
                signed: true,
                decimal: true,
              ),
              decoration: InputDecoration(labelText: 'Longitude'.tr),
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
                  'Location'.tr,
                  'Enter a valid latitude and longitude.'.tr,
                  snackPosition: SnackPosition.BOTTOM,
                );
                return;
              }
              await loc.setAuto(false);
              await loc.save(
                la,
                lo,
                nameC.text.trim().isEmpty
                    ? LocationService.labelFor(la, lo)
                    : nameC.text.trim(),
              );
              Get.back();
              Get.back();
            },
            child: Text('Save'.tr),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------- settings ---

class PrayerSettingsPage extends StatelessWidget {
  const PrayerSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text('Prayer & azan settings'.tr)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
        children: [
          const PrayerLocationSettings(),
          const PrayerMethodSettings(),
          const PrayerAdjustmentSettings(),
          const AzanAlertSettings(),
          const CustomAlarmsLink(),
          const NotificationPermissionSettings(),
          const ReminderSettings(),
          const SizedBox(height: 12),
          Text(
            'Adhan recording: Hossein Sobhdel, uploaded to Wikimedia Commons by Koorosh Orooj, CC BY-SA 4.0; shortened and loudness-normalised for this app. Other sounds are your phone\'s own.'
                .tr,
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

/// Location: automatic detection or a chosen city / coordinates.
class PrayerLocationSettings extends StatelessWidget {
  const PrayerLocationSettings({super.key});

  @override
  Widget build(BuildContext context) {
    final loc = Get.find<LocationService>();
    return Obx(
      () => SectionCard(
        title: 'Location'.tr,
        icon: Icons.place_outlined,
        children: [
          Column(
            children: [
              SwitchListTile(
                title: Text('Detect location automatically'.tr),
                subtitle: Text(
                  loc.label.value.isEmpty
                      ? 'Not set'.tr
                      : L10n.place(loc.label.value),
                ),
                value: loc.auto.value,
                onChanged: (v) async {
                  await loc.setAuto(v);
                  if (v) showLocateResult(await loc.detect());
                },
              ),
              ListTile(
                leading: const Icon(Icons.location_city_rounded),
                title: Text('Choose city or coordinates'.tr),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: showLocationDialog,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Prayer time calculation method.
class PrayerMethodSettings extends StatelessWidget {
  const PrayerMethodSettings({super.key});

  @override
  Widget build(BuildContext context) {
    final svc = prayerService();
    return Obx(
      () => SectionCard(
        title: 'Calculation method'.tr,
        icon: Icons.calculate_outlined,
        children: [
          RadioGroup<String>(
            groupValue: svc.methodKey.value,
            onChanged: (v) => svc.setMethod(v!),
            child: Column(
              children: [
                for (final m in PrayerMethod.all)
                  RadioListTile<String>(
                    value: m.key,
                    title: Text(m.name.tr),
                    subtitle: m == PrayerMethod.jafari
                        ? Text('Recommended for Shia Muslims'.tr)
                        : null,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Manual minute adjustments per prayer.
class PrayerAdjustmentSettings extends StatelessWidget {
  const PrayerAdjustmentSettings({super.key});

  @override
  Widget build(BuildContext context) {
    final svc = prayerService();
    return Obx(
      () => SectionCard(
        title: 'Manual adjustments (minutes)'.tr,
        icon: Icons.tune_rounded,
        children: [
          Column(
            children: [
              for (final k in PrayerCalc.names)
                if (k != 'Sunset')
                  ListTile(
                    dense: true,
                    title: Text(k.tr),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: '−1',
                          icon: const Icon(Icons.remove_circle_outline),
                          onPressed: () =>
                              svc.setOffset(k, (svc.offsets[k] ?? 0) - 1),
                        ),
                        SizedBox(
                          width: 36,
                          child: Text(
                            '${(svc.offsets[k] ?? 0) > 0 ? '+' : ''}${svc.offsets[k] ?? 0}',
                            textAlign: TextAlign.center,
                          ),
                        ),
                        IconButton(
                          tooltip: '+1',
                          icon: const Icon(Icons.add_circle_outline),
                          onPressed: () =>
                              svc.setOffset(k, (svc.offsets[k] ?? 0) + 1),
                        ),
                      ],
                    ),
                  ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Azan alerts: on/off, prayers, reminder before, sound, test.
class AzanAlertSettings extends StatelessWidget {
  const AzanAlertSettings({super.key});

  @override
  Widget build(BuildContext context) {
    final svc = prayerService();
    final n = notificationService();
    return Obx(
      () => SectionCard(
        title: 'Azan alerts'.tr,
        icon: Icons.notifications_active_outlined,
        children: [
          Column(
            children: [
              SwitchListTile(
                title: Text('Alert at prayer times'.tr),
                subtitle: Text(
                  'Scheduled automatically for the next @n days'.trParams({
                    'n': '${PrayerService.daysAhead}',
                  }),
                ),
                value: svc.alarmsEnabled.value,
                onChanged: svc.setAlarmsEnabled,
              ),
              if (svc.alarmsEnabled.value) ...[
                for (final k in PrayerCalc.obligatory)
                  CheckboxListTile(
                    dense: true,
                    title: Text(k.tr),
                    value: svc.alarmPrayers.contains(k),
                    onChanged: (v) => svc.togglePrayerAlarm(k, v ?? false),
                  ),
                ListTile(
                  title: Text('Reminder before prayer'.tr),
                  subtitle: Wrap(
                    spacing: 6,
                    children: [
                      for (final m in const [0, 5, 10, 15, 30])
                        ChoiceChip(
                          label: Text(
                            m == 0
                                ? 'Only at time'.tr
                                : '@m min'.trParams({'m': '$m'}),
                          ),
                          selected: svc.minutesBefore.value == m,
                          onSelected: (_) => svc.setMinutesBefore(m),
                        ),
                    ],
                  ),
                ),
                ListTile(
                  title: Text('Adhan / alert sound'.tr),
                  subtitle: Text(
                    'Tap play to hear a sound before choosing it.'.tr,
                  ),
                ),
                SoundChoiceList(
                  selected: svc.sound.value,
                  onChanged: svc.setSound,
                ),
                ListTile(
                  leading: const Icon(Icons.play_circle_outline_rounded),
                  title: Text('Test alert'.tr),
                  onTap: () async {
                    await n?.requestNotificationPermission();
                    await n?.showNow(
                      'Time for @prayer prayer'.trParams({
                        'prayer': 'Maghrib'.tr,
                      }),
                      'This is how the azan alert will look.'.tr,
                      NotificationService.channelForSound(svc.sound.value),
                    );
                  },
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

/// Notification and exact-alarm permission status (Android).
class NotificationPermissionSettings extends StatelessWidget {
  const NotificationPermissionSettings({super.key});

  @override
  Widget build(BuildContext context) {
    final svc = prayerService();
    final n = notificationService();
    if (n == null) return const SizedBox.shrink();
    return Obx(
      () => SectionCard(
        title: 'Permissions'.tr,
        icon: Icons.verified_user_outlined,
        children: [
          Column(
            children: [
              ListTile(
                leading: Icon(
                  n.notificationsAllowed.value
                      ? Icons.check_circle_rounded
                      : Icons.error_outline_rounded,
                  color: n.notificationsAllowed.value
                      ? AppColors.success
                      : AppColors.accent,
                ),
                title: Text('Notifications'.tr),
                subtitle: Text('Needed to show azan alerts and reminders.'.tr),
                trailing: n.notificationsAllowed.value
                    ? null
                    : TextButton(
                        onPressed: () async {
                          await n.requestNotificationPermission();
                          await svc.reschedule();
                        },
                        child: Text('Allow'.tr),
                      ),
              ),
              ListTile(
                leading: Icon(
                  n.exactAllowed.value
                      ? Icons.check_circle_rounded
                      : Icons.error_outline_rounded,
                  color: n.exactAllowed.value
                      ? AppColors.success
                      : AppColors.accent,
                ),
                title: Text('Alarms & reminders'.tr),
                subtitle: Text(
                  'Lets Android ring exactly at prayer time. Without it alerts may come a few minutes late.'
                      .tr,
                ),
                trailing: n.exactAllowed.value
                    ? null
                    : TextButton(
                        onPressed: () async {
                          await n.requestExactAlarmPermission();
                          await svc.reschedule();
                        },
                        child: Text('Allow'.tr),
                      ),
              ),
              ListTile(
                dense: true,
                leading: const Icon(Icons.schedule_rounded),
                title: Text(
                  '@n alerts scheduled'.trParams({
                    'n': '${n.scheduledCount.value}',
                  }),
                ),
                subtitle: Text(
                  'Alerts survive a restart of the phone. Open the app now and then to plan the following days.'
                      .tr,
                ),
                trailing: IconButton(
                  tooltip: 'Refresh'.tr,
                  icon: const Icon(Icons.refresh_rounded),
                  onPressed: () async {
                    await n.refreshPermissions();
                    await svc.reschedule();
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Occasion and daily dua reminders.
class ReminderSettings extends StatelessWidget {
  const ReminderSettings({super.key});

  @override
  Widget build(BuildContext context) {
    final svc = prayerService();
    return Obx(
      () => SectionCard(
        title: 'Reminders'.tr,
        icon: Icons.event_note_outlined,
        children: [
          Column(
            children: [
              SwitchListTile(
                title: Text('Occasion reminders'.tr),
                subtitle: Text(
                  'Births and martyrdoms of the 14 Masumeen and Eids, at 8 AM on the day'
                      .tr,
                ),
                value: svc.occasionReminders.value,
                onChanged: svc.setOccasionReminders,
              ),
              SwitchListTile(
                title: Text('Daily dua reminder'.tr),
                subtitle: Text(
                  'Dua and ziyarat of the day at @time'.trParams({
                    'time': fmtTime(
                      DateTime(2000, 1, 1, svc.dailyDuaHour.value),
                    ),
                  }),
                ),
                value: svc.dailyDua.value,
                onChanged: svc.setDailyDua,
              ),
              if (svc.dailyDua.value)
                ListTile(
                  title: Text('Reminder time'.tr),
                  trailing: DropdownButton<int>(
                    value: svc.dailyDuaHour.value,
                    items: [
                      for (var h = 4; h <= 22; h++)
                        DropdownMenuItem(
                          value: h,
                          child: Text(fmtTime(DateTime(2000, 1, 1, h))),
                        ),
                    ],
                    onChanged: (v) => svc.setDailyDuaHour(v ?? 8),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Entry to the user's own alarms (separate from the adhan alerts).
class CustomAlarmsLink extends StatelessWidget {
  const CustomAlarmsLink({super.key});

  @override
  Widget build(BuildContext context) {
    final svc = customAlarms();
    return SectionCard(
      title: 'My alarms'.tr,
      icon: Icons.alarm_rounded,
      children: [
        Obx(
          () => ListTile(
            leading: const Icon(Icons.alarm_add_rounded),
            title: Text('My alarms'.tr),
            subtitle: Text(
              svc.alarms.isEmpty
                  ? 'Alarms you set yourself, separate from the adhan'.tr
                  : '@n alarms, @on on'.trParams({
                      'n': '${svc.alarms.length}',
                      'on': '${svc.alarms.where((a) => a.enabled).length}',
                    }),
            ),
            trailing: const Icon(Icons.chevron_right_rounded),
            // v1.7.0: opens My alarms first; the configured interstitial
            // may follow (it never blocks the navigation).
            onTap: () {
              Get.toNamed(AppRoutes.alarms);
              adsService()?.onAction(AdActions.prayerToAlarm);
            },
          ),
        ),
      ],
    );
  }
}

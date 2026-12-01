import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:hijri/hijri_calendar.dart';

import '../../core/constants/asset_paths.dart';
import '../../core/services/settings_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_fonts.dart';
import '../../core/utils/hijri_utils.dart';

class ShiaEvent {
  const ShiaEvent(this.month, this.day, this.title, this.type, this.source);
  final int month;
  final int day;
  final String title;
  final String type; // birth | martyrdom | eid | occasion | night
  final String? source;

  factory ShiaEvent.fromJson(Map<String, dynamic> j) => ShiaEvent(
        j['month'] as int,
        j['day'] as int,
        j['title_en'] as String,
        j['type'] as String,
        j['source_url'] as String?,
      );

  Color get color => switch (type) {
        'birth' => const Color(0xFF16A34A),
        'martyrdom' => const Color(0xFF7F1D1D),
        'eid' => AppColors.accent,
        'night' => const Color(0xFF4338CA),
        _ => AppColors.primary,
      };

  IconData get icon => switch (type) {
        'birth' => Icons.celebration_rounded,
        'martyrdom' => Icons.water_drop_rounded,
        'eid' => Icons.star_rounded,
        'night' => Icons.nightlight_round,
        _ => Icons.event_rounded,
      };
}

/// Loads the Shia events and answers "what is on this Hijri day".
class CalendarService extends GetxService {
  final List<ShiaEvent> events = [];

  Future<CalendarService> init() async {
    final raw = await rootBundle.loadString(AssetPaths.shiaEvents);
    events.addAll((jsonDecode(raw) as List)
        .map((e) => ShiaEvent.fromJson(e as Map<String, dynamic>)));
    return this;
  }

  List<ShiaEvent> on(int month, int day) =>
      events.where((e) => e.month == month && e.day == day).toList();

  List<ShiaEvent> inMonth(int month) =>
      events.where((e) => e.month == month).toList()
        ..sort((a, b) => a.day.compareTo(b.day));

  /// Next events from today (Hijri), up to [count].
  List<(ShiaEvent, int)> upcoming(HijriCalendar today, {int count = 3}) {
    final out = <(ShiaEvent, int)>[];
    final todayKey = today.hMonth * 100 + today.hDay;
    final sorted = [...events]
      ..sort((a, b) => (a.month * 100 + a.day).compareTo(b.month * 100 + b.day));
    for (final e in [
      ...sorted.where((e) => e.month * 100 + e.day >= todayKey),
      ...sorted.where((e) => e.month * 100 + e.day < todayKey),
    ]) {
      final year = (e.month * 100 + e.day >= todayKey)
          ? today.hYear
          : today.hYear + 1;
      final g = HijriCalendar().hijriToGregorian(year, e.month, e.day);
      final now = DateTime.now();
      final days = DateTime(g.year, g.month, g.day)
          .difference(DateTime(now.year, now.month, now.day))
          .inDays;
      out.add((e, days));
      if (out.length >= count) break;
    }
    return out;
  }
}

class CalendarPage extends StatefulWidget {
  const CalendarPage({super.key});

  @override
  State<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends State<CalendarPage> {
  final settings = Get.find<SettingsService>();
  final cal = Get.find<CalendarService>();
  late HijriCalendar today;
  late int year;
  late int month;

  @override
  void initState() {
    super.initState();
    today = HijriUtils.fromGregorian(DateTime.now(),
        adjustment: settings.hijriAdjustment.value);
    year = today.hYear;
    month = today.hMonth;
  }

  void _shift(int delta) {
    setState(() {
      month += delta;
      if (month > 12) {
        month = 1;
        year++;
      } else if (month < 1) {
        month = 12;
        year--;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final adj = settings.hijriAdjustment.value;
    final h = HijriCalendar();
    final days = h.getDaysInMonth(year, month);
    // Gregorian date of the 1st, shifted back by the user's adjustment.
    final first = h
        .hijriToGregorian(year, month, 1)
        .subtract(Duration(days: adj));
    final leading = first.weekday % 7; // Sunday = 0
    final monthEvents = cal.inMonth(month);
    final eventDays = {for (final e in monthEvents) e.day};
    const weekdays = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];

    return Scaffold(
      appBar: AppBar(title: const Text('Islamic Calendar')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 32),
        children: [
          Row(
            children: [
              IconButton(
                  onPressed: () => _shift(-1),
                  icon: const Icon(Icons.chevron_left_rounded)),
              Expanded(
                child: Column(
                  children: [
                    Text(HijriUtils.arabicMonths[month - 1],
                        style: const TextStyle(
                            fontFamily: AppFonts.arabic, fontSize: 22)),
                    Text('${_monthName(month)} $year AH',
                        style: theme.textTheme.titleSmall),
                  ],
                ),
              ),
              IconButton(
                  onPressed: () => _shift(1),
                  icon: const Icon(Icons.chevron_right_rounded)),
            ],
          ),
          const SizedBox(height: 8),
          Row(children: [
            for (final w in weekdays)
              Expanded(
                  child: Center(
                      child: Text(w, style: theme.textTheme.labelSmall))),
          ]),
          const SizedBox(height: 6),
          GridView.count(
            crossAxisCount: 7,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            childAspectRatio: 0.8,
            children: [
              for (var i = 0; i < leading; i++) const SizedBox(),
              for (var d = 1; d <= days; d++)
                _DayCell(
                  hDay: d,
                  greg: first.add(Duration(days: d - 1)),
                  isToday: year == today.hYear &&
                      month == today.hMonth &&
                      d == today.hDay,
                  events: eventDays.contains(d) ? cal.on(month, d) : const [],
                ),
            ],
          ),
          const SizedBox(height: 16),
          Text('Events this month',
              style: theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          if (monthEvents.isEmpty)
            const Text('No listed events this month.')
          else
            for (final e in monthEvents)
              Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: e.color.withValues(alpha: 0.15),
                    child: Icon(e.icon, color: e.color, size: 20),
                  ),
                  title: Text(e.title),
                  subtitle: Text('${e.day} ${_monthName(e.month)}'),
                ),
              ),
          const SizedBox(height: 12),
          Text('Hijri date adjustment (moon sighting)',
              style: theme.textTheme.labelLarge),
          Obx(() => Slider(
                value: settings.hijriAdjustment.value.toDouble(),
                min: -2,
                max: 2,
                divisions: 4,
                label: '${settings.hijriAdjustment.value}',
                onChanged: (v) async {
                  await settings.setHijriAdjustment(v.round());
                  setState(() {
                    today = HijriUtils.fromGregorian(DateTime.now(),
                        adjustment: settings.hijriAdjustment.value);
                  });
                },
              )),
          Text(
            'Dates are calculated (Umm al-Qura). The actual date depends on '
            'local moon sighting; follow your marja and local centre.',
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  static String _monthName(int m) => const [
        'Muharram',
        'Safar',
        'Rabi al-Awwal',
        'Rabi al-Thani',
        'Jumada al-Ula',
        'Jumada al-Thani',
        'Rajab',
        "Sha'ban",
        'Ramadan',
        'Shawwal',
        "Dhu al-Qa'dah",
        'Dhu al-Hijjah',
      ][m - 1];
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.hDay,
    required this.greg,
    required this.isToday,
    required this.events,
  });

  final int hDay;
  final DateTime greg;
  final bool isToday;
  final List<ShiaEvent> events;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = events.isNotEmpty ? events.first.color : null;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: events.isEmpty
          ? null
          : () => Get.dialog(AlertDialog(
                title: Text('$hDay — ${greg.day}/${greg.month}/${greg.year}'),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final e in events)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(children: [
                          Icon(e.icon, color: e.color, size: 18),
                          const SizedBox(width: 8),
                          Expanded(child: Text(e.title)),
                        ]),
                      ),
                  ],
                ),
              )),
      child: Container(
        margin: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: isToday
              ? theme.colorScheme.primary
              : color?.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(12),
          border: color != null && !isToday
              ? Border.all(color: color.withValues(alpha: 0.5))
              : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('$hDay',
                style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: isToday ? Colors.white : null)),
            Text('${greg.day}',
                style: TextStyle(
                    fontSize: 10,
                    color: isToday
                        ? Colors.white70
                        : theme.colorScheme.onSurface.withValues(alpha: 0.5))),
          ],
        ),
      ),
    );
  }
}

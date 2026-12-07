import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:hijri/hijri_calendar.dart';

import '../../core/constants/asset_paths.dart';
import '../../core/i18n/l10n.dart';
import '../../core/services/settings_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_fonts.dart';
import '../../app/routes/app_routes.dart';
import '../../core/utils/hijri_utils.dart';
import '../../core/widgets/ui_kit.dart';
import '../duas/data/dua_models.dart';
import '../duas/presentation/controllers/duas_controller.dart';

class ShiaEvent {
  const ShiaEvent(
    this.month,
    this.day,
    this.titleEn,
    this.type,
    this.source, {
    this.masum,
    this.explanation,
    this.recommended = const [],
    this.disputed,
    this.detailSource,
    this.recommendedIds = const [],
  });
  final int month;
  final int day;

  /// Title as in the data (English); [title] is in the UI language.
  final String titleEn;
  String get title => L10n.data(titleEn);
  String? get explanationText => L10n.maybe(explanation);
  String? get disputedText => L10n.maybe(disputed);
  final String type; // birth | martyrdom | eid | occasion | night
  final String? source;
  final String? masum;
  final String? explanation;
  final List<String> recommended;
  final String? disputed;
  final String? detailSource;
  final List<int?> recommendedIds;

  factory ShiaEvent.fromJson(Map<String, dynamic> j) => ShiaEvent(
    j['month'] as int,
    j['day'] as int,
    j['title_en'] as String,
    j['type'] as String,
    j['source_url'] as String?,
    masum: j['masum'] as String?,
    explanation: j['explanation'] as String?,
    recommended: ((j['recommended'] as List?) ?? const [])
        .cast<String>()
        .toList(),
    disputed: j['disputed'] as String?,
    detailSource: j['detail_source_url'] as String?,
    recommendedIds: ((j['recommended_ids'] as List?) ?? const [])
        .map((e) => e as int?)
        .toList(),
  );

  Color get color => switch (type) {
    'birth' => AppColors.success,
    'martyrdom' => AppColors.mourning,
    'eid' => AppColors.accent,
    'night' => AppColors.info,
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
    // v1.3.1: a missing or damaged events file leaves the calendar without
    // events instead of stopping the app before its first frame.
    try {
      final raw = await rootBundle.loadString(AssetPaths.shiaEvents);
      for (final e in jsonDecode(raw) as List) {
        try {
          events.add(ShiaEvent.fromJson(e as Map<String, dynamic>));
        } catch (_) {}
      }
    } catch (e) {
      debugPrint('CalendarService: events not loaded: $e');
    }
    return this;
  }

  List<ShiaEvent> on(int month, int day) =>
      events.where((e) => e.month == month && e.day == day).toList();

  List<ShiaEvent> inMonth(int month) =>
      events.where((e) => e.month == month).toList()
        ..sort((a, b) => a.day.compareTo(b.day));

  /// Next events from today (Hijri), up to [count].
  List<(ShiaEvent, int)> upcoming(
    HijriCalendar today, {
    int count = 3,
    int adjustment = 0,
  }) {
    final out = <(ShiaEvent, int)>[];
    final todayKey = today.hMonth * 100 + today.hDay;
    final sorted = [
      ...events,
    ]..sort((a, b) => (a.month * 100 + a.day).compareTo(b.month * 100 + b.day));
    for (final e in [
      ...sorted.where((e) => e.month * 100 + e.day >= todayKey),
      ...sorted.where((e) => e.month * 100 + e.day < todayKey),
    ]) {
      final year = (e.month * 100 + e.day >= todayKey)
          ? today.hYear
          : today.hYear + 1;
      final g = HijriCalendar()
          .hijriToGregorian(year, e.month, e.day)
          .subtract(Duration(days: adjustment));
      final now = DateTime.now();
      final days = DateTime(
        g.year,
        g.month,
        g.day,
      ).difference(DateTime(now.year, now.month, now.day)).inDays;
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
    today = HijriUtils.fromGregorian(
      DateTime.now(),
      adjustment: settings.hijriAdjustment.value,
    );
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
      appBar: AppBar(title: Text('Islamic Calendar'.tr)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 32),
        children: [
          // Redesign: the month switcher sits in the emerald hero panel.
          const SizedBox(height: 4),
          HeroPanel(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
            radius: 22,
            child: Row(
              children: [
                IconButton(
                  onPressed: () => _shift(-1),
                  icon: const Icon(
                    Icons.chevron_left_rounded,
                    color: Colors.white,
                  ),
                ),
                Expanded(
                  child: Column(
                    children: [
                      Text(
                        HijriUtils.arabicMonths[month - 1],
                        style: const TextStyle(
                          fontFamily: AppFonts.arabic,
                          fontSize: 24,
                          color: AppColors.accent,
                        ),
                      ),
                      Text(
                        '@month @year AH'.trParams({
                          'month': _monthName(month),
                          'year': '$year',
                        }),
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => _shift(1),
                  icon: const Icon(
                    Icons.chevron_right_rounded,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          const SizedBox(height: 8),
          Row(
            children: [
              for (final w in weekdays)
                Expanded(
                  child: Center(
                    child: Text(w.tr, style: theme.textTheme.labelSmall),
                  ),
                ),
            ],
          ),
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
                  hMonth: month,
                  greg: first.add(Duration(days: d - 1)),
                  isToday:
                      year == today.hYear &&
                      month == today.hMonth &&
                      d == today.hDay,
                  events: eventDays.contains(d) ? cal.on(month, d) : const [],
                ),
            ],
          ),
          const SizedBox(height: 4),
          SectionTitle('Events this month'.tr),
          if (monthEvents.isEmpty)
            Text('No listed events this month.'.tr)
          else
            for (final e in monthEvents)
              _EventCard(
                event: e,
                hijriLabel: '@day @month @year AH'.trParams({
                  'day': '${e.day}',
                  'month': _monthName(e.month),
                  'year': '$year',
                }),
                greg: _greg(year, e.month, e.day, adj),
              ),
          const SizedBox(height: 12),
          Text(
            'Hijri date adjustment (moon sighting)'.tr,
            style: theme.textTheme.labelLarge,
          ),
          Obx(
            () => Slider(
              value: settings.hijriAdjustment.value.toDouble(),
              min: -2,
              max: 2,
              divisions: 4,
              label: '${settings.hijriAdjustment.value}',
              onChanged: (v) async {
                await settings.setHijriAdjustment(v.round());
                setState(() {
                  today = HijriUtils.fromGregorian(
                    DateTime.now(),
                    adjustment: settings.hijriAdjustment.value,
                  );
                });
              },
            ),
          ),
          Text(
            'Dates are calculated (Umm al-Qura). The actual date depends on local moon sighting; follow your marja and local centre.'
                .tr,
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  static DateTime? _greg(int y, int m, int d, int adj) {
    try {
      final g = HijriCalendar().hijriToGregorian(y, m, d);
      return DateTime(g.year, g.month, g.day).subtract(Duration(days: adj));
    } catch (_) {
      return null;
    }
  }

  static String _monthName(int m) => [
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
  ][m - 1].tr;
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.hDay,
    required this.hMonth,
    required this.greg,
    required this.isToday,
    required this.events,
  });

  final int hDay;
  final int hMonth;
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
          : () => Get.dialog(
              AlertDialog(
                title: Text(
                  '@hijri — @greg'.trParams({
                    'hijri': '$hDay ${HijriUtils.monthNames[hMonth - 1].tr}',
                    'greg': HijriUtils.formatGregorian(greg),
                  }),
                ),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final e in events)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          children: [
                            Icon(e.icon, color: e.color, size: 18),
                            const SizedBox(width: 8),
                            Expanded(child: Text(e.title)),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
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
        // Scales down instead of clipping at large text sizes on small
        // screens (the cell size is fixed by the 7-column grid).
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '$hDay',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: isToday ? Colors.white : null,
                ),
              ),
              Text(
                '${greg.day}',
                style: TextStyle(
                  fontSize: 10,
                  color: isToday
                      ? Colors.white70
                      : theme.colorScheme.onSurface.withValues(alpha: 0.5),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EventCard extends StatelessWidget {
  const _EventCard({
    required this.event,
    required this.hijriLabel,
    required this.greg,
  });
  final ShiaEvent event;
  final String hijriLabel;
  final DateTime? greg;

  static const _months = [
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final e = event;
    final g = greg;
    final gText = g == null
        ? ''
        : ' • ${g.day} ${_months[g.month - 1].tr} ${g.year}';
    final masumName = L10n.maybe(DuaMeta.masumNames[e.masum]);
    final lib = Get.isRegistered<DuasController>()
        ? Get.find<DuasController>()
        : null;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        shape: const Border(),
        // Redesign: rounded icon badge in the occasion's colour.
        leading: IconBadge(e.icon, color: e.color, size: 40, iconSize: 20),
        title: Text(e.title),
        subtitle: Text('$hijriLabel$gText', style: theme.textTheme.bodySmall),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (masumName != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(
                masumName,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: theme.colorScheme.primary,
                ),
              ),
            ),
          if (e.explanation != null)
            Text(
              e.explanationText!,
              style: L10n.isUrdu ? AppFonts.urduReadingStyle(14) : null,
            ),
          if (e.recommended.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text('Recommended'.tr, style: theme.textTheme.labelLarge),
            const SizedBox(height: 4),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (var k = 0; k < e.recommended.length; k++)
                  Builder(
                    builder: (_) {
                      final r = e.recommended[k];
                      final id = k < e.recommendedIds.length
                          ? e.recommendedIds[k]
                          : null;
                      final match = id == null ? null : lib?.byId(id);
                      return ActionChip(
                        label: Text(match?.title ?? L10n.data(r)),
                        avatar: Icon(
                          match != null
                              ? Icons.menu_book_rounded
                              : Icons.info_outline,
                          size: 16,
                        ),
                        onPressed: match == null
                            ? null
                            : () => Get.toNamed(
                                AppRoutes.duaReader,
                                arguments: {'id': match.id},
                              ),
                      );
                    },
                  ),
              ],
            ),
          ],
          if (e.disputed != null) ...[
            const SizedBox(height: 10),
            Text(
              'Note on dates: @note'.trParams({'note': e.disputedText!}),
              style: theme.textTheme.bodySmall?.copyWith(
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
          const SizedBox(height: 8),
          Text(
            'Source: @src'.trParams({'src': e.detailSource ?? e.source ?? '-'}),
            style: theme.textTheme.bodySmall,
          ),
          if (g != null)
            Text(
              'Gregorian date is calculated and may differ by a day or two with moon sighting.'
                  .tr,
              style: theme.textTheme.bodySmall,
            ),
        ],
      ),
    );
  }
}

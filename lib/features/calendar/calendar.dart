import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:hijri/hijri_calendar.dart';

import '../../core/constants/asset_paths.dart';
import '../../core/services/settings_service.dart';
import '../../core/theme/app_colors.dart';
import '../../app/routes/app_routes.dart';
import '../../core/utils/hijri_utils.dart';
import '../../core/widgets/premium.dart';
import '../home/presentation/widgets/date_header.dart';
import '../duas/data/dua_models.dart';
import '../duas/presentation/controllers/duas_controller.dart';

class ShiaEvent {
  const ShiaEvent(
    this.month,
    this.day,
    this.title,
    this.type,
    this.source, {
    this.masum,
    this.explanation,
    this.recommended = const [],
    this.disputed,
    this.detailSource,
    this.titleUr,
    this.recommendedIds = const [],
  });
  final String? titleUr;

  /// Title in the interface language.
  String get localTitle {
    final urdu =
        Get.isRegistered<SettingsService>() &&
        Get.find<SettingsService>().isUrdu;
    return urdu && titleUr != null ? titleUr! : title;
  }

  String get typeLabel => switch (type) {
    'birth' => 'Birth anniversary',
    'martyrdom' => 'Martyrdom / demise',
    'eid' => 'Eid',
    'night' => 'Blessed night',
    _ => 'Occasion',
  };
  final int month;
  final int day;
  final String title;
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
    titleUr: j['title_ur'] as String?,
    recommendedIds: ((j['recommended_ids'] as List?) ?? const [])
        .map((e) => e as int?)
        .toList(),
  );

  Color get color => switch (type) {
    'birth' => AppColors.birth,
    'martyrdom' => AppColors.martyrdom,
    'eid' => AppColors.accent,
    'night' => AppColors.night,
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
    events.addAll(
      (jsonDecode(raw) as List).map(
        (e) => ShiaEvent.fromJson(e as Map<String, dynamic>),
      ),
    );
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
      final g = HijriCalendar().hijriToGregorian(year, e.month, e.day);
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
  int? selectedDay;
  Worker? _adjWorker;

  @override
  void initState() {
    super.initState();
    _computeToday();
    year = today.hYear;
    month = today.hMonth;
    selectedDay = today.hDay;
    _adjWorker = ever(settings.hijriAdjustment, (_) {
      if (mounted) setState(_computeToday);
    });
  }

  @override
  void dispose() {
    _adjWorker?.dispose();
    super.dispose();
  }

  void _computeToday() {
    today = HijriUtils.fromGregorian(
      DateTime.now(),
      adjustment: settings.hijriAdjustment.value,
    );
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
      selectedDay = (year == today.hYear && month == today.hMonth)
          ? today.hDay
          : null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final urdu = settings.isUrdu;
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
    final weekdays = urdu
        ? const ['اتوار', 'پیر', 'منگل', 'بدھ', 'جمعرات', 'جمعہ', 'ہفتہ']
        : const ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
    final dayEvents = selectedDay == null
        ? const <ShiaEvent>[]
        : cal.on(month, selectedDay!);

    return Scaffold(
      appBar: AppBar(
        title: Text('Islamic Calendar'.tr),
        actions: [
          IconButton(
            tooltip: 'Monthly A\'mal'.tr,
            icon: const Icon(Icons.event_note_rounded),
            onPressed: () =>
                Get.toNamed(AppRoutes.monthlyAmal, arguments: {'month': month}),
          ),
          IconButton(
            tooltip: 'Adjust Hijri date'.tr,
            icon: const Icon(Icons.tune_rounded),
            onPressed: () => showHijriAdjustSheet(context),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(kPagePadding, 0, kPagePadding, 32),
        children: [
          HeroPanel(
            padding: const EdgeInsets.fromLTRB(8, 14, 8, 14),
            child: Row(
              children: [
                IconButton(
                  onPressed: () => _shift(-1),
                  color: Colors.white,
                  icon: Icon(
                    urdu
                        ? Icons.chevron_right_rounded
                        : Icons.chevron_left_rounded,
                  ),
                ),
                Expanded(
                  child: Column(
                    children: [
                      ArabicText(
                        HijriUtils.arabicMonths[month - 1],
                        size: 26,
                        color: AppColors.gold,
                      ),
                      Text(
                        '${HijriUtils.monthName(month, urdu: urdu)} $year ${urdu ? 'ھ' : 'AH'}',
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${'Today'.tr}: ${HijriUtils.formatLocal(today, urdu: urdu)}',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => _shift(1),
                  color: Colors.white,
                  icon: Icon(
                    urdu
                        ? Icons.chevron_left_rounded
                        : Icons.chevron_right_rounded,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 12, 8, 8),
              child: Column(
                children: [
                  Row(
                    children: [
                      for (final w in weekdays)
                        Expanded(
                          child: Center(
                            child: Text(
                              w,
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  GridView.count(
                    crossAxisCount: 7,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    childAspectRatio: 0.82,
                    children: [
                      for (var i = 0; i < leading; i++) const SizedBox(),
                      for (var d = 1; d <= days; d++)
                        _DayCell(
                          hDay: d,
                          greg: first.add(Duration(days: d - 1)),
                          isToday:
                              year == today.hYear &&
                              month == today.hMonth &&
                              d == today.hDay,
                          isSelected: d == selectedDay,
                          events: eventDays.contains(d)
                              ? cal.on(month, d)
                              : const [],
                          onTap: () => setState(() => selectedDay = d),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 12,
                    runSpacing: 4,
                    children: [
                      for (final t in ['birth', 'martyrdom', 'eid', 'night'])
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: ShiaEvent(0, 0, '', t, null).color,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              ShiaEvent(0, 0, '', t, null).typeLabel.tr,
                              style: theme.textTheme.labelSmall,
                            ),
                          ],
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (selectedDay != null) ...[
            const SizedBox(height: 16),
            SectionHeader(
              '$selectedDay ${HijriUtils.monthName(month, urdu: urdu)}',
              subtitle: _gregLabel(_greg(year, month, selectedDay!, adj), urdu),
            ),
            if (dayEvents.isEmpty)
              PremiumCard(
                child: Text(
                  'No listed occasion on this date.'.tr,
                  style: theme.textTheme.bodyMedium,
                ),
              )
            else
              for (final e in dayEvents)
                EventCard(event: e, initiallyExpanded: true),
          ],
          const SizedBox(height: 16),
          SectionHeader(
            'Occasions this month',
            action: 'Monthly A\'mal',
            onAction: () =>
                Get.toNamed(AppRoutes.monthlyAmal, arguments: {'month': month}),
          ),
          if (monthEvents.isEmpty)
            Text('No listed events this month.'.tr)
          else
            for (final e in monthEvents)
              EventCard(
                event: e,
                dateLabel:
                    '${e.day} ${HijriUtils.monthName(e.month, urdu: urdu)}'
                    '${_gregLabel(_greg(year, e.month, e.day, adj), urdu).isEmpty ? '' : ' • ${_gregLabel(_greg(year, e.month, e.day, adj), urdu)}'}',
              ),
          const SizedBox(height: 12),
          Text('calendar_note'.tr, style: theme.textTheme.bodySmall),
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

  static String _gregLabel(DateTime? g, bool urdu) {
    if (g == null) return '';
    final months = urdu
        ? HijriUtils.gregorianMonthsUr
        : HijriUtils.gregorianMonthsEn;
    return '${g.day} ${months[g.month - 1]} ${g.year}';
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.hDay,
    required this.greg,
    required this.isToday,
    required this.isSelected,
    required this.events,
    required this.onTap,
  });

  final int hDay;
  final DateTime greg;
  final bool isToday;
  final bool isSelected;
  final List<ShiaEvent> events;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = events.isNotEmpty ? events.first.color : null;
    final primary = theme.colorScheme.primary;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        margin: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: isToday
              ? primary
              : isSelected
              ? primary.withValues(alpha: 0.12)
              : color?.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(12),
          border: isSelected && !isToday
              ? Border.all(color: primary, width: 1.4)
              : color != null && !isToday
              ? Border.all(color: color.withValues(alpha: 0.45))
              : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '$hDay',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: isToday ? theme.colorScheme.onPrimary : null,
              ),
            ),
            Text(
              '${greg.day}',
              style: TextStyle(
                fontSize: 10,
                color: isToday
                    ? theme.colorScheme.onPrimary.withValues(alpha: 0.75)
                    : theme.colorScheme.onSurfaceVariant,
              ),
            ),
            if (events.isNotEmpty)
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (final e in events.take(3))
                    Container(
                      width: 4,
                      height: 4,
                      margin: const EdgeInsets.symmetric(
                        horizontal: 1,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: isToday ? AppColors.gold : e.color,
                        shape: BoxShape.circle,
                      ),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

/// One occasion with its explanation, date note and links to the related
/// duas / ziyarat (each opens the text directly).
class EventCard extends StatelessWidget {
  const EventCard({
    super.key,
    required this.event,
    this.dateLabel,
    this.initiallyExpanded = false,
  });
  final ShiaEvent event;
  final String? dateLabel;
  final bool initiallyExpanded;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final e = event;
    final masumName = DuaMeta.masumNames[e.masum];
    final lib = Get.isRegistered<DuasController>()
        ? Get.find<DuasController>()
        : null;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        initiallyExpanded: initiallyExpanded,
        leading: IconBadge(e.icon, color: e.color, size: 40, iconSize: 20),
        title: Text(
          e.localTitle,
          style: theme.textTheme.titleMedium?.copyWith(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              Pill(e.typeLabel.tr, color: e.color),
              if (dateLabel != null)
                Text(dateLabel!, style: theme.textTheme.bodySmall),
            ],
          ),
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (masumName != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(
                masumName,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: AppColors.accent,
                ),
              ),
            ),
          if (e.explanation != null)
            Text(
              e.explanation!,
              textDirection: TextDirection.ltr,
              style: theme.textTheme.bodyMedium?.copyWith(height: 1.5),
            ),
          if (e.recommended.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text('Recommended a\'mal'.tr, style: theme.textTheme.labelLarge),
            const SizedBox(height: 6),
            for (var k = 0; k < e.recommended.length; k++)
              Builder(
                builder: (_) {
                  final r = e.recommended[k];
                  final id = k < e.recommendedIds.length
                      ? e.recommendedIds[k]
                      : null;
                  final match = id == null ? null : lib?.byId(id);
                  return ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      match != null
                          ? Icons.menu_book_rounded
                          : Icons.info_outline_rounded,
                      color: match != null
                          ? theme.colorScheme.primary
                          : theme.colorScheme.onSurfaceVariant,
                      size: 20,
                    ),
                    title: Text(r, textDirection: TextDirection.ltr),
                    subtitle: match == null
                        ? Text('Not bundled as a text — see the source.'.tr)
                        : null,
                    trailing: match == null
                        ? null
                        : const Icon(Icons.chevron_right_rounded),
                    onTap: match == null
                        ? null
                        : () => Get.toNamed(
                            AppRoutes.duaReader,
                            arguments: {'id': match.id},
                          ),
                  );
                },
              ),
          ],
          if (e.disputed != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.accent.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '${'Note on dates'.tr}: ${e.disputed}',
                textDirection: TextDirection.ltr,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
          ],
          const SizedBox(height: 8),
          Text(
            '${'Source'.tr}: ${e.detailSource ?? e.source ?? '-'}',
            textDirection: TextDirection.ltr,
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

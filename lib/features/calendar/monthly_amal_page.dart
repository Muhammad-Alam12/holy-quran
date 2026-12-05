import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/services/settings_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/hijri_utils.dart';
import '../../core/widgets/premium.dart';
import '../duas/presentation/controllers/duas_controller.dart';
import '../duas/presentation/widgets/dua_tile.dart';
import 'calendar.dart';

/// Islamic month → month-wide a'mal → each important date → occasion →
/// related duas / ziyarat / a'mal. Opens on the current Hijri month.
class MonthlyAmalPage extends StatelessWidget {
  const MonthlyAmalPage({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = Get.find<SettingsService>();
    final urdu = settings.isUrdu;
    final args = (Get.arguments as Map?) ?? const {};
    final today = HijriUtils.fromGregorian(
      DateTime.now(),
      adjustment: settings.hijriAdjustment.value,
    );
    final initial = ((args['month'] as int?) ?? today.hMonth).clamp(1, 12);
    return DefaultTabController(
      length: 12,
      initialIndex: initial - 1,
      child: Scaffold(
        appBar: AppBar(
          title: Text('Monthly A\'mal'.tr),
          bottom: TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            indicatorColor: AppColors.accent,
            labelColor: Theme.of(context).colorScheme.primary,
            unselectedLabelColor: Theme.of(context)
                .colorScheme
                .onSurfaceVariant,
            labelStyle: const TextStyle(fontWeight: FontWeight.w700),
            tabs: [
              for (var m = 1; m <= 12; m++)
                Tab(text: '$m. ${HijriUtils.monthName(m, urdu: urdu)}'),
            ],
          ),
        ),
        body: TabBarView(
          children: [for (var m = 1; m <= 12; m++) _MonthView(month: m)],
        ),
      ),
    );
  }
}

class _MonthView extends StatelessWidget {
  const _MonthView({required this.month});
  final int month;

  @override
  Widget build(BuildContext context) {
    final urdu = Get.find<SettingsService>().isUrdu;
    final cal = Get.find<CalendarService>();
    final lib = Get.find<DuasController>();
    final theme = Theme.of(context);
    final events = cal.inMonth(month);
    return Obx(() {
      final amal = lib.monthAmal(month);
      final general = amal == null ? const [] : lib.byIds(amal.generalIds);
      return ListView(
        padding: const EdgeInsets.only(top: 12, bottom: 32),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: kPagePadding),
            child: HeroPanel(
              child: Row(
                children: [
                  StarNumberLight(month),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ArabicText(
                          HijriUtils.arabicMonths[month - 1],
                          size: 24,
                          color: AppColors.gold,
                        ),
                        Text(
                          HijriUtils.monthName(month, urdu: urdu),
                          style: theme.textTheme.titleLarge?.copyWith(
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          'month_summary'.trParams({
                            'e': '${events.length}',
                            'g': '${general.length}',
                          }),
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (general.isNotEmpty) ...[
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: kPagePadding),
              child: SectionHeader(
                'A\'mal for the whole month',
                subtitle: amal?.source,
              ),
            ),
            for (var i = 0; i < general.length; i++)
              DuaTile(dua: general[i], number: i + 1),
          ],
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: kPagePadding),
            child: SectionHeader(
              'Important dates',
              subtitle: events.isEmpty
                  ? 'No listed occasion this month.'
                  : null,
            ),
          ),
          for (final e in events)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: kPagePadding),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 46,
                    margin: const EdgeInsetsDirectional.only(end: 10, top: 6),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: e.color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      children: [
                        Text(
                          '${e.day}',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 18,
                            color: e.color,
                          ),
                        ),
                        Text(
                          HijriUtils.monthName(
                            month,
                            urdu: urdu,
                          ).split(' ').first,
                          maxLines: 1,
                          overflow: TextOverflow.clip,
                          style: TextStyle(fontSize: 9, color: e.color),
                        ),
                      ],
                    ),
                  ),
                  Expanded(child: EventCard(event: e)),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              kPagePadding,
              8,
              kPagePadding,
              0,
            ),
            child: Text('calendar_note'.tr, style: theme.textTheme.bodySmall),
          ),
        ],
      );
    });
  }
}

/// Month number on the emerald hero.
class StarNumberLight extends StatelessWidget {
  const StarNumberLight(this.n, {super.key});
  final int n;
  @override
  Widget build(BuildContext context) => Container(
    width: 52,
    height: 52,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      border: Border.all(color: AppColors.gold, width: 1.5),
    ),
    child: Text(
      '$n',
      style: const TextStyle(
        color: AppColors.gold,
        fontSize: 20,
        fontWeight: FontWeight.w800,
      ),
    ),
  );
}

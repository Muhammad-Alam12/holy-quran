import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../app/routes/app_routes.dart';
import '../../core/utils/hijri_utils.dart';
import '../../core/constants/asset_paths.dart';
import '../../core/theme/app_colors.dart';
import '../../core/services/settings_service.dart';
import '../../core/widgets/premium.dart';
import '../calendar/calendar.dart';
import '../duas/presentation/controllers/duas_controller.dart';
import '../duas/presentation/widgets/dua_tile.dart';

/// One of the 14 Masumeen (a). All values come from the sourced JSON.
class Masum {
  const Masum(this.j);
  final Map<String, dynamic> j;

  int get order => j['order'] as int;
  String get nameEn => j['name_en'] as String;
  String get nameAr => (j['name_ar'] as String?) ?? '';

  static const keys = [
    'prophet',
    'ali',
    'fatima',
    'hasan',
    'husayn',
    'sajjad',
    'baqir',
    'sadiq',
    'kazim',
    'rida',
    'jawad',
    'hadi',
    'askari',
    'mahdi',
  ];
  static const urduNames = [
    'رسولِ اکرم حضرت محمد مصطفیٰؐ',
    'امیر المومنین امام علیؑ',
    'حضرت فاطمہ زہراؑ',
    'امام حسن مجتبیٰؑ',
    'امام حسینؑ',
    'امام زین العابدینؑ',
    'امام محمد باقرؑ',
    'امام جعفر صادقؑ',
    'امام موسیٰ کاظمؑ',
    'امام علی رضاؑ',
    'امام محمد تقیؑ',
    'امام علی نقیؑ',
    'امام حسن عسکریؑ',
    'امام محمد مہدیؑ (عج)',
  ];

  /// Key used by dua metadata and calendar events ('ali', 'husayn', …).
  String get key => keys[(order - 1).clamp(0, 13)];
  String localName(bool urdu) =>
      urdu ? urduNames[(order - 1).clamp(0, 13)] : nameEn;
  String? s(String k) {
    final v = j[k];
    if (v == null) return null;
    final str = '$v'.trim();
    return str.isEmpty ? null : str;
  }
}

class MasumeenController extends GetxController {
  final RxList<Masum> items = <Masum>[].obs;
  final RxBool isLoading = true.obs;

  @override
  void onInit() {
    super.onInit();
    _load();
  }

  Future<void> _load() async {
    try {
      final raw = await rootBundle.loadString(AssetPaths.masumeen);
      final list =
          (jsonDecode(raw) as List)
              .map((e) => Masum(e as Map<String, dynamic>))
              .toList()
            ..sort((a, b) => a.order.compareTo(b.order));
      items.assignAll(list);
    } finally {
      isLoading.value = false;
    }
  }
}

class MasumeenPage extends StatelessWidget {
  const MasumeenPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = Get.put(MasumeenController());
    final lib = Get.find<DuasController>();
    final urdu = Get.find<SettingsService>().isUrdu;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text('14 Masumeen (a)'.tr)),
      body: Obx(() {
        if (c.isLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }
        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(kPagePadding, 4, kPagePadding, 24),
          itemCount: c.items.length + 1,
          itemBuilder: (_, i) {
            if (i == 0) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  'masumeen_intro'.tr,
                  style: theme.textTheme.bodySmall,
                ),
              );
            }
            final m = c.items[i - 1];
            final count = lib.forMasum(m.key).length;
            return FadeSlideIn(
              index: i,
              child: PremiumCard(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
                onTap: () => Get.toNamed(AppRoutes.masumDetail, arguments: m),
                child: Row(
                  children: [
                    StarNumber(m.order, size: 44),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            m.localName(urdu),
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                          ),
                          if (m.s('title_en') != null)
                            Text(
                              m.s('title_en')!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall,
                            ),
                          const SizedBox(height: 4),
                          Pill(
                            'texts_count'.trParams({'n': '$count'}),
                            color: AppColors.accent,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: ArabicText(
                        m.nameAr,
                        size: 15,
                        maxLines: 1,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      }),
    );
  }
}

class MasumDetailPage extends StatelessWidget {
  const MasumDetailPage({super.key});

  @override
  Widget build(BuildContext context) {
    final m = Get.arguments as Masum;
    final urdu = Get.find<SettingsService>().isUrdu;
    final lib = Get.find<DuasController>();
    final cal = Get.find<CalendarService>();
    final theme = Theme.of(context);
    final texts = lib.forMasum(m.key);
    final ziyarat = texts.where((d) => d.category == 'ziyarat').toList();
    final duas = texts.where((d) => d.category != 'ziyarat').toList();
    final events = cal.events.where((e) => e.masum == m.key).toList()
      ..sort(
        (a, b) => (a.month * 100 + a.day).compareTo(b.month * 100 + b.day),
      );
    final births = events.where((e) => e.type == 'birth').toList();
    final martyrdoms = events.where((e) => e.type == 'martyrdom').toList();
    final others = events
        .where((e) => e.type != 'birth' && e.type != 'martyrdom')
        .toList();
    final rows = <(String, String?)>[
      ('Title', m.s('title_en')),
      ('Kunya', m.s('kunya')),
      ('Father', m.s('father')),
      ('Mother', m.s('mother')),
      ('Birth', m.s('birth_hijri')),
      ('Birthplace', m.s('birth_place')),
      ('Martyrdom / demise', m.s('death_hijri')),
      ('Resting place', m.s('burial_place')),
      ('Age', m.s('age_at_death')),
      ('Years of Imamate', m.s('imamate_years')),
    ];
    String label(ShiaEvent e) =>
        '${e.day} ${HijriUtils.monthName(e.month, urdu: urdu)}';

    return Scaffold(
      appBar: AppBar(title: Text(m.localName(urdu))),
      body: ListView(
        padding: const EdgeInsets.only(top: 4, bottom: 32),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: kPagePadding),
            child: HeroPanel(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 22),
              child: Column(
                children: [
                  ArabicText(
                    m.nameAr,
                    size: 30,
                    color: Colors.white,
                    align: TextAlign.center,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    m.localName(urdu),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppColors.gold,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (m.s('title_en') != null)
                    Text(
                      m.s('title_en')!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white70),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          if (ziyarat.isNotEmpty) ...[
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: kPagePadding),
              child: SectionHeader('Ziyarat'),
            ),
            for (var i = 0; i < ziyarat.length; i++)
              DuaTile(dua: ziyarat[i], number: i + 1),
          ],
          if (duas.isNotEmpty) ...[
            const SizedBox(height: 8),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: kPagePadding),
              child: SectionHeader('Duas & special prayers'),
            ),
            for (var i = 0; i < duas.length; i++)
              DuaTile(dua: duas[i], number: i + 1, showCategory: true),
          ],
          if (m.key == 'sajjad')
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: kPagePadding,
                vertical: 6,
              ),
              child: PremiumCard(
                onTap: () => Get.toNamed(
                  AppRoutes.duaCollection,
                  arguments: {'key': 'sahifa'},
                ),
                child: Row(
                  children: [
                    const IconBadge(
                      Icons.menu_book_rounded,
                      color: AppColors.accent,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Sahifa Sajjadiya'.tr,
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded),
                  ],
                ),
              ),
            ),
          for (final (title, list) in [
            ('Birth anniversary a\'mal', births),
            ('Martyrdom anniversary a\'mal', martyrdoms),
            ('Other occasions', others),
          ])
            if (list.isNotEmpty) ...[
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: kPagePadding),
                child: SectionHeader(title),
              ),
              for (final e in list)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: kPagePadding),
                  child: EventCard(event: e, dateLabel: label(e)),
                ),
            ],
          const SizedBox(height: 8),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: kPagePadding),
            child: SectionHeader('Biography'),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: kPagePadding),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  children: [
                    for (final r in rows)
                      if (r.$2 != null)
                        ListTile(
                          dense: true,
                          title: Text(
                            r.$1.tr,
                            style: theme.textTheme.bodySmall,
                          ),
                          subtitle: Text(
                            r.$2!,
                            textDirection: TextDirection.ltr,
                            style: theme.textTheme.bodyLarge,
                          ),
                        ),
                  ],
                ),
              ),
            ),
          ),
          if (m.s('summary_en') != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                kPagePadding,
                14,
                kPagePadding,
                0,
              ),
              child: Text(
                m.s('summary_en')!,
                textDirection: TextDirection.ltr,
                style: theme.textTheme.bodyLarge?.copyWith(height: 1.55),
              ),
            ),
          if (m.s('notes') != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                kPagePadding,
                12,
                kPagePadding,
                0,
              ),
              child: Text(
                '${'Notes on sources'.tr}: ${m.s('notes')!}',
                textDirection: TextDirection.ltr,
                style: theme.textTheme.bodySmall,
              ),
            ),
          if (m.s('source_url') != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                kPagePadding,
                8,
                kPagePadding,
                0,
              ),
              child: SelectableText(
                '${'Source'.tr}: ${m.s('source_url')}',
                style: theme.textTheme.bodySmall,
              ),
            ),
        ],
      ),
    );
  }
}

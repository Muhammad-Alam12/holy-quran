import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../app/routes/app_routes.dart';
import '../../core/constants/asset_paths.dart';
import '../../core/i18n/l10n.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_fonts.dart';
import '../../core/widgets/reader_actions.dart';
import '../../core/widgets/ui_kit.dart';
import 'masum_content.dart';

/// One of the 14 Masumeen (a). All values come from the sourced JSON.
class Masum {
  const Masum(this.j);
  final Map<String, dynamic> j;

  int get order => j['order'] as int;
  String get nameEn => j['name_en'] as String;

  /// Name in the UI language.
  String get name => L10n.data(nameEn);
  String get nameAr => (j['name_ar'] as String?) ?? '';

  /// Field value as in the data (English).
  String? raw(String k) {
    final v = j[k];
    if (v == null) return null;
    final str = '$v'.trim();
    return str.isEmpty ? null : str;
  }

  /// Field value in the UI language.
  String? s(String k) => L10n.maybe(raw(k));

  /// A number of years, e.g. "63 years" / "63 سال".
  String? years(String k) {
    final v = raw(k);
    return v == null ? null : '@n years'.trParams({'n': v});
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
    } catch (e) {
      // v1.3.1: a damaged data file leaves the list empty instead of an
      // unhandled error.
      debugPrint('Masumeen: not loaded: $e');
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
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text('14 Masumeen (a)'.tr)),
      body: Obx(() {
        if (c.isLoading.value) {
          return const LoadingView();
        }
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
          itemCount: c.items.length,
          separatorBuilder: (_, _) => const SizedBox(height: 8),
          itemBuilder: (_, i) {
            final m = c.items[i];
            return FadeSlideIn(
              index: i,
              child: Card(
                clipBehavior: Clip.antiAlias,
                // v1.4: one minimum height so the cards form an even column.
                child: ListTile(
                  minTileHeight: 88,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  // Redesign: order number inside the 8-point star.
                  leading: StarNumber(m.order, size: 44),
                  title: Text(
                    m.name,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    [
                      m.s('title_en'),
                      m.s('birth_hijri'),
                    ].whereType<String>().join(' • '),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  // Bounded so long Arabic names cannot take the whole tile
                  // at large text sizes; they shrink instead.
                  trailing: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 96),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        m.nameAr,
                        textDirection: TextDirection.rtl,
                        style: TextStyle(
                          fontFamily: AppFonts.arabic,
                          fontSize: 15,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ),
                  ),
                  onTap: () => Get.toNamed(AppRoutes.masumDetail, arguments: m),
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
    final theme = Theme.of(context);
    final rows = <(String, String?)>[
      ('Title'.tr, m.s('title_en')),
      ('Kunya'.tr, m.s('kunya')),
      ('Father'.tr, m.s('father')),
      ('Mother'.tr, m.s('mother')),
      ('Birth'.tr, m.s('birth_hijri')),
      ('Birthplace'.tr, m.s('birth_place')),
      ('Martyrdom / demise'.tr, m.s('death_hijri')),
      ('Resting place'.tr, m.s('burial_place')),
      ('Age'.tr, m.years('age_at_death')),
      ('Years of Imamate'.tr, m.years('imamate_years')),
    ];
    return Scaffold(
      appBar: AppBar(
        title: Text(m.name),
        actions: [
          // v1.6.0: listen to the biography (English / Urdu, pure voice)
          // and ask AI about this Masoom.
          ListenAction(
            title: m.name,
            text: () {
              final en = m.raw('summary_en');
              final ur = m.s('summary_en');
              return WholeText(
                english: en,
                urdu: ur != null && ur != en ? ur : null,
              );
            },
          ),
          AskAiAction(
            prompt: () =>
                'Tell me about @name: their life, teachings and virtues.'
                    .trParams({'name': m.name}),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: AppColors.headerGradient,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              children: [
                Text(
                  m.nameAr,
                  textDirection: TextDirection.rtl,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: AppFonts.arabic,
                    fontSize: 30,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  m.name,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                children: [
                  for (final r in rows)
                    if (r.$2 != null)
                      ListTile(
                        dense: true,
                        title: Text(
                          r.$1,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurface.withValues(
                              alpha: 0.6,
                            ),
                          ),
                        ),
                        subtitle: Text(r.$2!, style: theme.textTheme.bodyLarge),
                      ),
                ],
              ),
            ),
          ),
          if (m.s('summary_en') != null) ...[
            const SizedBox(height: 16),
            Text('About'.tr, style: theme.textTheme.titleMedium),
            const SizedBox(height: 6),
            Text(
              m.s('summary_en')!,
              style: L10n.isUrdu
                  ? AppFonts.urduReadingStyle(16)
                  : theme.textTheme.bodyLarge?.copyWith(height: 1.55),
            ),
          ],
          if (m.s('notes') != null) ...[
            const SizedBox(height: 16),
            Text('Notes on sources'.tr, style: theme.textTheme.titleSmall),
            const SizedBox(height: 4),
            Text(m.s('notes')!, style: theme.textTheme.bodySmall),
          ],
          if (m.s('source_url') != null) ...[
            const SizedBox(height: 12),
            SelectableText(
              'Source: @src'.trParams({'src': m.raw('source_url')!}),
              style: theme.textTheme.bodySmall,
            ),
          ],
          // v1.3.0: this Masoom's ziyarat, duas and munajat in the library.
          if (MasumContent.keyForOrder(m.order) != null)
            MasumTextsSection(masumKey: MasumContent.keyForOrder(m.order)!),
        ],
      ),
    );
  }
}

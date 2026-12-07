import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../app/routes/app_routes.dart';
import '../../core/constants/asset_paths.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_fonts.dart';

/// One of the 14 Masumeen (a). All values come from the sourced JSON.
class Masum {
  const Masum(this.j);
  final Map<String, dynamic> j;

  int get order => j['order'] as int;
  String get nameEn => j['name_en'] as String;
  String get nameAr => (j['name_ar'] as String?) ?? '';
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
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('14 Masumeen (a)')),
      body: Obx(() {
        if (c.isLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
          itemCount: c.items.length,
          separatorBuilder: (_, _) => const SizedBox(height: 8),
          itemBuilder: (_, i) {
            final m = c.items[i];
            return Card(
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 92),
                child: Center(
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    leading: CircleAvatar(
                      backgroundColor: theme.colorScheme.primary,
                      foregroundColor: Colors.white,
                      child: Text('${m.order}'),
                    ),
                    title: Text(
                      m.nameEn,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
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
                    trailing: Text(
                      m.nameAr,
                      textDirection: TextDirection.rtl,
                      style: TextStyle(
                        fontFamily: AppFonts.arabic,
                        fontSize: 15,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    onTap: () =>
                        Get.toNamed(AppRoutes.masumDetail, arguments: m),
                  ),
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
    return Scaffold(
      appBar: AppBar(title: Text(m.nameEn)),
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
                  m.nameEn,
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
            Text('About', style: theme.textTheme.titleMedium),
            const SizedBox(height: 6),
            Text(
              m.s('summary_en')!,
              style: theme.textTheme.bodyLarge?.copyWith(height: 1.55),
            ),
          ],
          if (m.s('notes') != null) ...[
            const SizedBox(height: 16),
            Text('Notes on sources', style: theme.textTheme.titleSmall),
            const SizedBox(height: 4),
            Text(m.s('notes')!, style: theme.textTheme.bodySmall),
          ],
          if (m.s('source_url') != null) ...[
            const SizedBox(height: 12),
            SelectableText(
              'Source: ${m.s('source_url')}',
              style: theme.textTheme.bodySmall,
            ),
          ],
        ],
      ),
    );
  }
}

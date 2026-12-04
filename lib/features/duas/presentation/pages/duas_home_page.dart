import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../app/routes/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_fonts.dart';
import '../../data/dua_models.dart';
import '../controllers/duas_controller.dart';
import '../../../../core/widgets/ui_kit.dart';
import '../widgets/dua_tile.dart';

/// Mafatih / Duas library home: search, recent, favourites, categories.
class DuasHomePage extends GetView<DuasController> {
  const DuasHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final args = (Get.arguments as Map?) ?? const {};
    final title = args['title'] as String? ?? 'Duas & Ziyarat'.tr;
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          IconButton(
            tooltip: 'Reading history'.tr,
            icon: const Icon(Icons.history_rounded),
            onPressed: () =>
                Get.toNamed(AppRoutes.duaList, arguments: {'history': true}),
          ),
          IconButton(
            tooltip: 'Favourites'.tr,
            icon: const Icon(Icons.star_outline_rounded),
            onPressed: () =>
                Get.toNamed(AppRoutes.duaList, arguments: {'favourites': true}),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              onChanged: (v) => controller.query.value = v,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Search duas & ziyarat (e.g. Kumayl, Ashura)'.tr,
                prefixIcon: const Icon(Icons.search_rounded),
              ),
            ),
          ),
          Expanded(
            child: Obx(() {
              if (controller.isLoading.value) {
                return const Center(child: CircularProgressIndicator());
              }
              if (controller.error.value != null) {
                return Center(child: Text(controller.error.value!.tr));
              }
              final q = controller.query.value;
              if (q.trim().isNotEmpty) {
                final results = controller.search(q);
                if (results.isEmpty) {
                  return Center(child: Text('Nothing matches your search.'.tr));
                }
                return ListView.separated(
                  itemCount: results.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (_, i) =>
                      DuaTile(dua: results[i], showCategory: true),
                );
              }
              final recent = controller.recentItems;
              final cats = controller.categories;
              final extra = cats
                  .where((k) => !DuaSections.known.contains(k))
                  .toList();
              Widget group(String title, List<String> keys) {
                final present = keys
                    .where((k) => controller.countIn(k) > 0)
                    .toList();
                if (present.isEmpty) return const SizedBox.shrink();
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SectionTitle(title.tr),
                    for (final k in present)
                      _CategoryCard(
                        category: DuaCategory.byKey(k),
                        count: controller.countIn(k),
                      ),
                  ],
                );
              }

              return ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                children: [
                  if (recent.isNotEmpty) ...[
                    _ContinueCard(dua: recent.first),
                    const SizedBox(height: 10),
                    Text(
                      'Recently read'.tr,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final d in recent.skip(1).take(6))
                          ActionChip(
                            avatar: const Icon(Icons.history_rounded, size: 18),
                            label: Text(d.title),
                            onPressed: () => Get.toNamed(
                              AppRoutes.duaReader,
                              arguments: {'id': d.id},
                            ),
                          ),
                      ],
                    ),
                  ],
                  for (final (title, keys) in DuaSections.groups)
                    group(title, keys),
                  if (extra.isNotEmpty) group('More', extra),
                  const SizedBox(height: 16),
                  Text(
                    'Arabic, transliteration and English translation from Ahlul Bayt Treasures (open dataset of the duas in Mafatih al-Jinan and Sahifa Sajjadiya). Urdu appears wherever an Urdu translation is bundled, with its review status.'
                        .tr,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                    ),
                  ),
                ],
              );
            }),
          ),
        ],
      ),
    );
  }
}

class _ContinueCard extends StatelessWidget {
  const _ContinueCard({required this.dua});
  final DuaInfo dua;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        leading: const CircleAvatar(
          backgroundColor: AppColors.accent,
          child: Icon(Icons.play_arrow_rounded, color: Colors.white),
        ),
        title: Text(
          'Continue reading'.tr,
          style: Theme.of(context).textTheme.labelMedium,
        ),
        subtitle: Text(
          dua.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: () =>
            Get.toNamed(AppRoutes.duaReader, arguments: {'id': dua.id}),
      ),
    );
  }
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({required this.category, required this.count});
  final DuaCategory category;
  final int count;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => Get.toNamed(
            AppRoutes.duaList,
            arguments: {'category': category.key},
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    gradient: AppColors.headerGradient,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    '$count',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  flex: 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        category.title.tr,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (category.subtitle.isNotEmpty)
                        Text(
                          category.subtitle.tr,
                          style: theme.textTheme.bodySmall,
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                // Long Arabic names wrap on narrow phones instead of
                // pushing the row off screen.
                Flexible(
                  flex: 2,
                  child: Text(
                    category.arabic,
                    textDirection: TextDirection.rtl,
                    textAlign: TextAlign.end,
                    style: TextStyle(
                      fontFamily: AppFonts.arabic,
                      fontSize: 16,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

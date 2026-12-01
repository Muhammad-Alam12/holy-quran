import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../app/routes/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_fonts.dart';
import '../../data/dua_models.dart';
import '../controllers/duas_controller.dart';
import '../widgets/dua_tile.dart';

/// Mafatih / Duas library home: search, recent, favourites, categories.
class DuasHomePage extends GetView<DuasController> {
  const DuasHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final args = (Get.arguments as Map?) ?? const {};
    final title = args['title'] as String? ?? 'Duas & Mafatih';
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          IconButton(
            tooltip: 'Favourites',
            icon: const Icon(Icons.star_outline_rounded),
            onPressed: () => Get.toNamed(AppRoutes.duaList,
                arguments: {'favourites': true}),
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
              decoration: const InputDecoration(
                hintText: 'Search duas & ziyarat (e.g. Kumayl, Ashura)',
                prefixIcon: Icon(Icons.search_rounded),
              ),
            ),
          ),
          Expanded(
            child: Obx(() {
              if (controller.isLoading.value) {
                return const Center(child: CircularProgressIndicator());
              }
              if (controller.error.value != null) {
                return Center(child: Text(controller.error.value!));
              }
              final q = controller.query.value;
              if (q.trim().isNotEmpty) {
                final results = controller.search(q);
                if (results.isEmpty) {
                  return const Center(child: Text('Nothing matches your search.'));
                }
                return ListView.separated(
                  itemCount: results.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (_, i) =>
                      DuaTile(dua: results[i], showCategory: true),
                );
              }
              final recent = controller.recentItems;
              return ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                children: [
                  if (recent.isNotEmpty) ...[
                    Text('Recently read',
                        style: theme.textTheme.titleSmall
                            ?.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final d in recent.take(6))
                          ActionChip(
                            avatar: const Icon(Icons.history_rounded, size: 18),
                            label: Text(d.name),
                            onPressed: () => Get.toNamed(AppRoutes.duaReader,
                                arguments: {'id': d.id}),
                          ),
                      ],
                    ),
                    const SizedBox(height: 18),
                  ],
                  Text('Collections',
                      style: theme.textTheme.titleSmall
                          ?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  for (final cat in DuaCategory.all)
                    if (controller.countIn(cat.key) > 0)
                      _CategoryCard(
                          category: cat, count: controller.countIn(cat.key)),
                  const SizedBox(height: 16),
                  Text(
                    'Arabic, transliteration and English translation from '
                    'Ahlul Bayt Treasures (open dataset of the duas in '
                    'Mafatih al-Jinan and Sahifa Sajjadiya). Urdu appears '
                    'wherever a verified Urdu translation is bundled.',
                    style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurface
                            .withValues(alpha: 0.55)),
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
          onTap: () => Get.toNamed(AppRoutes.duaList,
              arguments: {'category': category.key}),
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
                  child: Text('$count',
                      style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w700)),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(category.title,
                          style: theme.textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700)),
                      Text(category.subtitle,
                          style: theme.textTheme.bodySmall),
                    ],
                  ),
                ),
                Text(category.arabic,
                    textDirection: TextDirection.rtl,
                    style: TextStyle(
                        fontFamily: AppFonts.arabic,
                        fontSize: 16,
                        color: theme.colorScheme.primary)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

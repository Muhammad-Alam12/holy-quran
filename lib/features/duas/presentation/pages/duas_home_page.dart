import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../app/routes/app_routes.dart';
import '../../../../core/services/settings_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/premium.dart';
import '../../data/dua_models.dart';
import '../controllers/duas_controller.dart';
import '../widgets/dua_tile.dart';

IconData collectionIcon(String name) => switch (name) {
  'wb_sunny' => Icons.wb_sunny_rounded,
  'wb_twilight' => Icons.wb_twilight_rounded,
  'nights_stay' => Icons.nights_stay_rounded,
  'mosque' => Icons.mosque_rounded,
  'water_drop' => Icons.water_drop_rounded,
  'date_range' => Icons.date_range_rounded,
  'celebration' => Icons.celebration_rounded,
  'auto_stories' => Icons.auto_stories_rounded,
  'location_city' => Icons.location_city_rounded,
  'star' => Icons.star_rounded,
  'self_improvement' => Icons.self_improvement_rounded,
  _ => Icons.menu_book_rounded,
};

/// Mafatih / Duas library home: search, recent, organised collections,
/// Imam-wise and month-wise entry points, and the original library sections.
class DuasHomePage extends GetView<DuasController> {
  const DuasHomePage({super.key});

  static const _groups = [
    ('time', 'Daily & Weekly'),
    ('occasion', 'Occasions'),
    ('ziyarat', 'Ziyarat'),
    ('books', 'Supplications'),
    ('amal', 'A\'mal'),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final urdu = Get.find<SettingsService>().isUrdu;
    return Scaffold(
      appBar: AppBar(
        title: Text('Duas & Ziyarat'.tr),
        actions: [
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
            padding: const EdgeInsets.fromLTRB(
              kPagePadding,
              4,
              kPagePadding,
              8,
            ),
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
                return EmptyState(
                  icon: Icons.error_outline,
                  message: controller.error.value!,
                );
              }
              final q = controller.query.value;
              if (q.trim().isNotEmpty) {
                final results = controller.search(q);
                if (results.isEmpty) {
                  return const EmptyState(
                    icon: Icons.search_off_rounded,
                    message: 'Nothing matches your search.',
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.only(bottom: 24),
                  itemCount: results.length,
                  itemBuilder: (_, i) =>
                      DuaTile(dua: results[i], showCategory: true),
                );
              }
              final recent = controller.recentItems;
              return ListView(
                padding: const EdgeInsets.fromLTRB(
                  kPagePadding,
                  4,
                  kPagePadding,
                  32,
                ),
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _BigEntry(
                          icon: Icons.auto_awesome_rounded,
                          title: '14 Masumeen',
                          subtitle: 'Imam-wise duas & ziyarat',
                          onTap: () => Get.toNamed(AppRoutes.masumeen),
                        ),
                      ),
                      const SizedBox(width: kGap),
                      Expanded(
                        child: _BigEntry(
                          icon: Icons.event_note_rounded,
                          title: 'Monthly A\'mal',
                          subtitle: 'Month → date → a\'mal',
                          gold: true,
                          onTap: () => Get.toNamed(AppRoutes.monthlyAmal),
                        ),
                      ),
                    ],
                  ),
                  if (recent.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    const SectionHeader('Recently read'),
                    SizedBox(
                      height: 40,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: recent.take(8).length,
                        separatorBuilder: (_, _) => const SizedBox(width: 8),
                        itemBuilder: (_, i) {
                          final d = recent[i];
                          return ActionChip(
                            avatar: const Icon(Icons.history_rounded, size: 16),
                            label: Text(d.title(urdu)),
                            onPressed: () => Get.toNamed(
                              AppRoutes.duaReader,
                              arguments: {'id': d.id},
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                  for (final (g, label) in _groups) ...[
                    const SizedBox(height: 14),
                    SectionHeader(label),
                    for (final c in controller.collections.where(
                      (c) => c.group == g,
                    ))
                      _CollectionCard(collection: c, urdu: urdu),
                  ],
                  const SizedBox(height: 14),
                  const SectionHeader(
                    'Library sections',
                    subtitle: 'As arranged in the source collections',
                  ),
                  for (final cat in DuaCategory.all)
                    if (controller.countIn(cat.key) > 0)
                      _SectionCard(
                        category: cat,
                        count: controller.countIn(cat.key),
                        urdu: urdu,
                      ),
                  const SizedBox(height: 16),
                  Text(
                    'library_source_note'.tr,
                    style: theme.textTheme.bodySmall,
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

class _BigEntry extends StatelessWidget {
  const _BigEntry({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.gold = false,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool gold;

  @override
  Widget build(BuildContext context) {
    return HeroPanel(
      radius: 22,
      padding: EdgeInsets.zero,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, color: AppColors.gold, size: 26),
                const SizedBox(height: 10),
                Text(
                  title.tr,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle.tr,
                  maxLines: 2,
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CollectionCard extends StatelessWidget {
  const _CollectionCard({required this.collection, required this.urdu});
  final DuaCollection collection;
  final bool urdu;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final gold = collection.group == 'ziyarat' || collection.group == 'amal';
    return PremiumCard(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      onTap: () => Get.toNamed(
        AppRoutes.duaCollection,
        arguments: {'key': collection.key},
      ),
      child: Row(
        children: [
          IconBadge(
            collectionIcon(collection.icon),
            color: gold ? AppColors.accent : null,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  collection.title(urdu),
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
                Text(
                  collection.subtitle(urdu),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
          Pill('${collection.ids.length}'),
          const SizedBox(width: 4),
          Icon(
            Icons.chevron_right_rounded,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.category,
    required this.count,
    required this.urdu,
  });
  final DuaCategory category;
  final int count;
  final bool urdu;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return PremiumCard(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      onTap: () =>
          Get.toNamed(AppRoutes.duaList, arguments: {'category': category.key}),
      child: Row(
        children: [
          StarNumber(count, size: 40),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  category.localTitle(urdu),
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                  ),
                ),
                if (!urdu)
                  Text(
                    category.subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall,
                  ),
              ],
            ),
          ),
          ArabicText(
            category.arabic,
            size: 16,
            color: theme.colorScheme.primary,
          ),
        ],
      ),
    );
  }
}

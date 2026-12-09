import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../app/routes/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_fonts.dart';
import '../../../../core/i18n/l10n.dart';
import '../../data/dua_models.dart';
import '../controllers/duas_controller.dart';
import '../../../../core/services/remote_config_service.dart';
import '../../../../core/widgets/ad_slots.dart';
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
                return const LoadingView();
              }
              if (controller.error.value != null) {
                return Center(child: Text(controller.error.value!.tr));
              }
              final q = controller.query.value;
              if (q.trim().isNotEmpty) {
                final results = controller.search(q);
                if (results.isEmpty) {
                  return EmptyState(message: 'Nothing matches your search.'.tr);
                }
                return ListView.separated(
                  itemCount: results.length,
                  separatorBuilder: (_, _) => const SizedBox.shrink(),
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
                    Padding(
                      padding: const EdgeInsetsDirectional.fromSTEB(
                        4,
                        12,
                        4,
                        8,
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 3,
                            height: 16,
                            decoration: BoxDecoration(
                              color: AppColors.accent,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              title.tr,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: theme.colorScheme.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    for (final k in present)
                      _CategoryCard(
                        category: DuaCategory.byKey(k),
                        count: controller.countIn(k),
                      ),
                  ],
                );
              }

              final urdu = L10n.isUrdu;
              var n = 0;
              Widget anim(Widget w) => FadeSlideIn(index: n++, child: w);
              return ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                children: [
                  // Redesign: two emerald entry panels.
                  anim(
                    _EntryRow(
                      children: [
                        Expanded(
                          child: _BigEntry(
                            icon: Icons.auto_awesome_rounded,
                            title: '14 Masumeen'.tr,
                            subtitle: 'Lives of the Fourteen Infallibles'.tr,
                            onTap: () => Get.toNamed(AppRoutes.masumeen),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _BigEntry(
                            icon: Icons.event_note_rounded,
                            title: 'Islamic Calendar'.tr,
                            subtitle: 'Occasions and a\'maal by date'.tr,
                            onTap: () => Get.toNamed(AppRoutes.calendar),
                          ),
                        ),
                      ],
                    ),
                  ),
                  // v1.3.0: by Masoom and the a'mal of the 12 months.
                  const SizedBox(height: 12),
                  anim(
                    _EntryRow(
                      children: [
                        Expanded(
                          child: _BigEntry(
                            icon: Icons.star_rounded,
                            title: 'By Masoom'.tr,
                            subtitle: 'Duas & ziyarat of the 14 Masumeen'.tr,
                            onTap: () => Get.toNamed(AppRoutes.byMasum),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _BigEntry(
                            icon: Icons.nightlight_round,
                            title: 'A\'mal of the months'.tr,
                            subtitle: 'All 12 months (Mafatih al-Jinan)'.tr,
                            onTap: () => Get.toNamed(AppRoutes.amal),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (recent.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    anim(_ContinueCard(dua: recent.first)),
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
                  // Curated collections (organised, ordered views; every
                  // text also stays in its library section below).
                  for (final (g, label) in DuaCollection.groups)
                    if (controller.collections.any((c) => c.group == g)) ...[
                      SectionTitle(label.tr),
                      for (final c in controller.collections.where(
                        (c) => c.group == g,
                      ))
                        anim(_CollectionCard(collection: c, urdu: urdu)),
                    ],
                  // v1.6: one inline native ad, labelled Sponsored.
                  const AdNativeCard(RcKeys.nativeDuas),
                  // The complete library, exactly as in v0.2.8.
                  SectionTitle('Library sections'.tr),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
                    child: Text(
                      'Every text, in the sections of the source collections'
                          .tr,
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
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
    return PremiumCard(
      padding: EdgeInsets.zero,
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
      child: PremiumCard(
        padding: EdgeInsets.zero,
        child: InkWell(
          onTap: () => Get.toNamed(
            AppRoutes.duaList,
            arguments: {'category': category.key},
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                StarNumber(count, size: 44),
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

/// v1.6: two entry tiles side by side with one fixed height, so the four
/// tiles (14 Masumeen, Calendar, By Masoom, A'mal) are always equal in size
/// whatever the length of their titles or the language.
class _EntryRow extends StatelessWidget {
  const _EntryRow({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.4);
    final urdu = L10n.isUrdu;
    return SizedBox(
      height: (urdu ? 150 : 132) * scale,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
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
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return HeroPanel(
      radius: 22,
      padding: EdgeInsets.zero,
      showArch: false,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, color: AppColors.accent, size: 26),
                // v1.6: title and subtitle sit at the bottom of a tile of
                // fixed height, so all four tiles are exactly the same size.
                const Spacer(),
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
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
      key: Key('collection-${collection.key}'),
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      onTap: () => Get.toNamed(
        AppRoutes.duaList,
        arguments: {'collection': collection.key},
      ),
      child: Row(
        children: [
          IconBadge(
            DuaCollection.iconFor(collection.icon),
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
                  ),
                ),
                if (collection.subtitle(urdu).isNotEmpty)
                  Text(
                    collection.subtitle(urdu),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall,
                  ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Pill('${collection.ids.length}'),
          Icon(
            Icons.chevron_right_rounded,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ],
      ),
    );
  }
}

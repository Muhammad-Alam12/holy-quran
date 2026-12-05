import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../app/routes/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/premium.dart';
import '../controllers/quran_controller.dart';
import '../widgets/surah_tile.dart';

/// Start of each of the 30 juz (para), as surah:ayah — standard Tanzil
/// Quran metadata.
const List<(int, int)> kJuzStarts = [
  (1, 1),
  (2, 142),
  (2, 253),
  (3, 93),
  (4, 24),
  (4, 148),
  (5, 82),
  (6, 111),
  (7, 88),
  (8, 41),
  (9, 93),
  (11, 6),
  (12, 53),
  (15, 1),
  (17, 1),
  (18, 75),
  (21, 1),
  (23, 1),
  (25, 21),
  (27, 56),
  (29, 46),
  (33, 31),
  (36, 28),
  (39, 32),
  (41, 47),
  (46, 1),
  (51, 31),
  (58, 1),
  (67, 1),
  (78, 1),
];

class SurahListPage extends GetView<QuranController> {
  const SurahListPage({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text('Holy Quran'.tr),
          actions: [
            IconButton(
              tooltip: 'Search ayahs'.tr,
              icon: const Icon(Icons.manage_search_rounded),
              onPressed: () => Get.toNamed(AppRoutes.quranSearch),
            ),
            IconButton(
              tooltip: 'Bookmarks'.tr,
              icon: const Icon(Icons.bookmarks_outlined),
              onPressed: () => Get.toNamed(AppRoutes.quranBookmarks),
            ),
          ],
          bottom: TabBar(
            indicatorColor: AppColors.accent,
            labelColor: Theme.of(context).colorScheme.primary,
            unselectedLabelColor: Theme.of(context)
                .colorScheme
                .onSurfaceVariant,
            labelStyle: const TextStyle(fontWeight: FontWeight.w700),
            tabs: [
              Tab(text: 'Surahs'.tr),
              Tab(text: 'Juz'.tr),
            ],
          ),
        ),
        body: TabBarView(
          children: [_SurahTab(controller), _JuzTab(controller)],
        ),
      ),
    );
  }
}

class _SurahTab extends StatelessWidget {
  const _SurahTab(this.controller);
  final QuranController controller;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(kPagePadding, 10, kPagePadding, 8),
          child: TextField(
            onChanged: (v) => controller.surahQuery.value = v,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Search surah by name or number'.tr,
              prefixIcon: const Icon(Icons.search_rounded),
            ),
          ),
        ),
        Expanded(
          child: Obx(() {
            if (controller.isLoading.value && controller.surahs.isEmpty) {
              return const Center(child: CircularProgressIndicator());
            }
            if (controller.error.value != null) {
              return EmptyState(
                icon: Icons.error_outline,
                message: controller.error.value!,
              );
            }
            final list = controller.filteredSurahs;
            if (list.isEmpty) {
              return const EmptyState(
                icon: Icons.search_off_rounded,
                message: 'No surah matches your search.',
              );
            }
            final lastId = controller.lastRead.value?.surahId;
            return ListView.builder(
              padding: const EdgeInsets.only(bottom: 24),
              itemCount: list.length,
              itemBuilder: (_, i) {
                final s = list[i];
                return SurahTile(
                  surah: s,
                  isLastRead: s.id == lastId,
                  onTap: () => Get.toNamed(
                    AppRoutes.surahReader,
                    arguments: {'surahId': s.id},
                  ),
                );
              },
            );
          }),
        ),
      ],
    );
  }
}

class _JuzTab extends StatelessWidget {
  const _JuzTab(this.controller);
  final QuranController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Obx(() {
      if (controller.surahs.isEmpty) {
        return const Center(child: CircularProgressIndicator());
      }
      return ListView.builder(
        padding: const EdgeInsets.fromLTRB(kPagePadding, 10, kPagePadding, 24),
        itemCount: kJuzStarts.length,
        itemBuilder: (_, i) {
          final (sid, aid) = kJuzStarts[i];
          final s = controller.surahById(sid);
          return PremiumCard(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            onTap: () => Get.toNamed(
              AppRoutes.surahReader,
              arguments: {'surahId': sid, 'ayahId': aid},
            ),
            child: Row(
              children: [
                StarNumber(i + 1, size: 42),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${'Juz'.tr} ${i + 1}',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                      Text(
                        '${s?.transliteration ?? sid} • ${'Ayah'.tr} $aid',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                if (s != null)
                  ArabicText(
                    s.nameArabic,
                    size: 20,
                    color: theme.colorScheme.primary,
                  ),
              ],
            ),
          );
        },
      );
    });
  }
}

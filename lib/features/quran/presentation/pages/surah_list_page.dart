import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../app/routes/app_routes.dart';
import '../../../../core/widgets/ui_kit.dart';
import '../../domain/entities/juz.dart';
import '../controllers/quran_controller.dart';
import '../widgets/juz_tile.dart';
import '../widgets/surah_tile.dart';

/// Holy Quran index: the 114 surahs and the 30 paras, as two tabs.
class SurahListPage extends GetView<QuranController> {
  const SurahListPage({super.key});

  /// Opens the reader at the first ayah of para [juz] (mid-surah too).
  static void openJuz(JuzInfo juz) => Get.toNamed(
    AppRoutes.surahReader,
    arguments: {
      'surahId': juz.startSurah,
      'ayahId': juz.startAyah,
      'juz': juz.number,
    },
  );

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
            tabs: [
              Tab(key: const Key('tab-surah'), text: 'Surah'.tr),
              Tab(key: const Key('tab-para'), text: 'Para'.tr),
            ],
          ),
        ),
        body: TabBarView(children: [_SurahTab(controller), const _ParaTab()]),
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
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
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
              return const LoadingView();
            }
            if (controller.error.value != null) {
              return EmptyState.error(message: controller.error.value!);
            }
            final list = controller.filteredSurahs;
            if (list.isEmpty) {
              return EmptyState(
                message: 'No surah matches your search.'.tr,
                icon: Icons.search_off_rounded,
              );
            }
            final lastId = controller.lastRead.value?.surahId;
            return ListView.separated(
              padding: const EdgeInsets.only(bottom: 24),
              itemCount: list.length,
              separatorBuilder: (_, _) =>
                  const Divider(height: 1, indent: 72, endIndent: 16),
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

class _ParaTab extends StatelessWidget {
  const _ParaTab();

  @override
  Widget build(BuildContext context) {
    final q = Get.find<QuranController>();
    // Rebuilt once the surah names are loaded (shown in each para's range).
    return Obx(() {
      q.surahs.length;
      return _list();
    });
  }

  Widget _list() {
    return ListView.separated(
      key: const Key('para-list'),
      padding: const EdgeInsets.only(top: 6, bottom: 24),
      itemCount: QuranJuz.all.length,
      separatorBuilder: (_, _) =>
          const Divider(height: 1, indent: 72, endIndent: 16),
      itemBuilder: (_, i) {
        final j = QuranJuz.all[i];
        return JuzTile(juz: j, onTap: () => SurahListPage.openJuz(j));
      },
    );
  }
}

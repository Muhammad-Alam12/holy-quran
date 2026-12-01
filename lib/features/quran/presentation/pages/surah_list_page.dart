import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../app/routes/app_routes.dart';
import '../controllers/quran_controller.dart';
import '../widgets/surah_tile.dart';

class SurahListPage extends GetView<QuranController> {
  const SurahListPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Holy Quran'),
        actions: [
          IconButton(
            tooltip: 'Search ayahs',
            icon: const Icon(Icons.manage_search_rounded),
            onPressed: () => Get.toNamed(AppRoutes.quranSearch),
          ),
          IconButton(
            tooltip: 'Bookmarks',
            icon: const Icon(Icons.bookmarks_outlined),
            onPressed: () => Get.toNamed(AppRoutes.quranBookmarks),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              onChanged: (v) => controller.surahQuery.value = v,
              textInputAction: TextInputAction.search,
              decoration: const InputDecoration(
                hintText: 'Search surah by name or number',
                prefixIcon: Icon(Icons.search_rounded),
              ),
            ),
          ),
          Expanded(
            child: Obx(() {
              if (controller.isLoading.value && controller.surahs.isEmpty) {
                return const Center(child: CircularProgressIndicator());
              }
              if (controller.error.value != null) {
                return Center(child: Text(controller.error.value!));
              }
              final list = controller.filteredSurahs;
              if (list.isEmpty) {
                return const Center(child: Text('No surah matches your search.'));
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
      ),
    );
  }
}

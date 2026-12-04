import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../app/routes/app_routes.dart';
import '../../../../core/theme/app_fonts.dart';
import '../controllers/bookmarks_controller.dart';

class BookmarksPage extends GetView<BookmarksController> {
  const BookmarksPage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text('Quran Bookmarks'.tr)),
      body: Obx(() {
        if (controller.isLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }
        if (controller.items.isEmpty) {
          return Center(
            child: Padding(
              padding: EdgeInsets.all(32),
              child: Text(
                'No bookmarks yet. Tap the bookmark icon on any ayah to save it.'
                    .tr,
                textAlign: TextAlign.center,
              ),
            ),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.symmetric(vertical: 8),
          itemCount: controller.items.length,
          itemBuilder: (_, i) {
            final item = controller.items[i];
            return Dismissible(
              key: ValueKey(item.bookmark.key),
              direction: DismissDirection.endToStart,
              background: Container(
                alignment: AlignmentDirectional.centerEnd,
                padding: const EdgeInsetsDirectional.only(end: 24),
                color: theme.colorScheme.error.withValues(alpha: 0.15),
                child: Icon(
                  Icons.delete_outline_rounded,
                  color: theme.colorScheme.error,
                ),
              ),
              onDismissed: (_) => controller.remove(item),
              child: Card(
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  title: Text(
                    '${item.surah.displayName} ${item.ayah.key}',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  subtitle: Text(
                    item.ayah.arabic,
                    textDirection: TextDirection.rtl,
                    textAlign: TextAlign.right,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: AppFonts.quran,
                      fontSize: 20,
                      height: 1.9,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  onTap: () async {
                    await Get.toNamed(
                      AppRoutes.surahReader,
                      arguments: {
                        'surahId': item.ayah.surahId,
                        'ayahId': item.ayah.number,
                      },
                    );
                    controller.load();
                  },
                ),
              ),
            );
          },
        );
      }),
    );
  }
}

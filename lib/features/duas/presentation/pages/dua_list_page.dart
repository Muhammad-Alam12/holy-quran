import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../data/dua_models.dart';
import '../controllers/duas_controller.dart';
import '../widgets/dua_tile.dart';
import '../../../../core/i18n/l10n.dart';
import '../../../../core/widgets/ui_kit.dart';

/// A category of the library, or the favourites list.
class DuaListPage extends GetView<DuasController> {
  const DuaListPage({super.key});

  @override
  Widget build(BuildContext context) {
    final args = (Get.arguments as Map?) ?? const {};
    final favourites = args['favourites'] == true;
    final history = args['history'] == true;
    final category = args['category'] as String? ?? 'famous';
    final collectionKey = args['collection'] as String?;
    final collection = collectionKey == null
        ? null
        : controller.collectionByKey(collectionKey);
    final title = collection != null
        ? collection.title(L10n.isUrdu)
        : history
        ? 'Reading history'.tr
        : favourites
        ? 'Favourites'.tr
        : DuaCategory.byKey(category).title.tr;
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Obx(() {
        if (controller.isLoading.value) {
          return const LoadingView();
        }
        final items = collectionKey != null
            ? controller.inCollection(collectionKey)
            : history
            ? controller.recentItems
            : favourites
            ? controller.favouriteItems
            : controller.inCategory(category);
        if (items.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Text(
                favourites
                    ? 'Tap the star on any dua or ziyarat to keep it here.'.tr
                    : 'Nothing here yet.'.tr,
                textAlign: TextAlign.center,
              ),
            ),
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.only(top: 4, bottom: 24),
          itemCount: items.length,
          separatorBuilder: (_, _) => const SizedBox.shrink(),
          itemBuilder: (_, i) => FadeSlideIn(
            index: i,
            child: DuaTile(
              dua: items[i],
              showCategory: favourites || history || collectionKey != null,
            ),
          ),
        );
      }),
    );
  }
}

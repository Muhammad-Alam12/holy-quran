import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../data/dua_models.dart';
import '../controllers/duas_controller.dart';
import '../widgets/dua_tile.dart';

/// A category of the library, or the favourites list.
class DuaListPage extends GetView<DuasController> {
  const DuaListPage({super.key});

  @override
  Widget build(BuildContext context) {
    final args = (Get.arguments as Map?) ?? const {};
    final favourites = args['favourites'] == true;
    final category = args['category'] as String? ?? 'famous';
    final title =
        favourites ? 'Favourites' : DuaCategory.byKey(category).title;
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Obx(() {
        if (controller.isLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }
        final items = favourites
            ? controller.favouriteItems
            : controller.inCategory(category);
        if (items.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Text(
                favourites
                    ? 'Tap the star on any dua or ziyarat to keep it here.'
                    : 'Nothing here yet.',
                textAlign: TextAlign.center,
              ),
            ),
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.only(bottom: 24),
          itemCount: items.length,
          separatorBuilder: (_, _) => const Divider(height: 1),
          itemBuilder: (_, i) =>
              DuaTile(dua: items[i], showCategory: favourites),
        );
      }),
    );
  }
}

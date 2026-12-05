import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/services/settings_service.dart';
import '../../../../core/widgets/premium.dart';
import '../../data/dua_models.dart';
import '../controllers/duas_controller.dart';
import '../widgets/dua_tile.dart';

/// A curated collection, a library section, or the favourites list.
///
/// Arguments: {'key': collectionKey} | {'category': sectionKey} |
/// {'favourites': true}.
class DuaListPage extends GetView<DuasController> {
  const DuaListPage({super.key});

  @override
  Widget build(BuildContext context) {
    final args = (Get.arguments as Map?) ?? const {};
    final favourites = args['favourites'] == true;
    final key = args['key'] as String?;
    final category = args['category'] as String? ?? 'famous';
    final urdu = Get.find<SettingsService>().isUrdu;
    return Scaffold(
      appBar: AppBar(
        title: Obx(() {
          if (favourites) return Text('Favourites'.tr);
          final col = key == null ? null : controller.collection(key);
          return Text(
            col?.title(urdu) ?? DuaCategory.byKey(category).localTitle(urdu),
          );
        }),
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }
        final col = key == null ? null : controller.collection(key);
        final items = favourites
            ? controller.favouriteItems
            : col != null
            ? controller.byIds(col.ids)
            : controller.inCategory(category);
        if (items.isEmpty) {
          return EmptyState(
            icon: favourites ? Icons.star_border_rounded : Icons.inbox_outlined,
            message: favourites
                ? 'Tap the star on any dua or ziyarat to keep it here.'
                : 'Nothing here yet.',
          );
        }
        final subtitle = col?.subtitle(urdu);
        return ListView.builder(
          padding: const EdgeInsets.only(top: 4, bottom: 28),
          itemCount: items.length + 1,
          itemBuilder: (_, i) {
            if (i == 0) {
              return Padding(
                padding: const EdgeInsets.fromLTRB(
                  kPagePadding + 4,
                  0,
                  kPagePadding,
                  6,
                ),
                child: Text(
                  [
                    if (subtitle != null && subtitle.isNotEmpty) subtitle,
                    'items_count'.trParams({'n': '${items.length}'}),
                  ].join(' • '),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              );
            }
            return FadeSlideIn(
              index: i,
              child: DuaTile(
                dua: items[i - 1],
                number: i,
                showCategory: favourites || col != null,
              ),
            );
          },
        );
      }),
    );
  }
}

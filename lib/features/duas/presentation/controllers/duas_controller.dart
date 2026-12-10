import 'package:get/get.dart';

import '../../../../core/i18n/urdu_content.dart';
import '../../../../core/utils/arabic_utils.dart';
import '../../data/dua_models.dart';
import '../../data/dua_repository.dart';
import '../../../../core/services/ads_service.dart';

/// Library-wide state: index, search, favourites, recently opened.
class DuasController extends GetxController {
  DuasController(this.repo);

  final DuaRepository repo;

  final RxList<DuaInfo> all = <DuaInfo>[].obs;
  final RxBool isLoading = true.obs;
  final RxnString error = RxnString();
  final RxString query = ''.obs;
  final RxSet<int> favourites = <int>{}.obs;
  final RxList<int> recent = <int>[].obs;
  final RxList<DuaCollection> collections = <DuaCollection>[].obs;

  @override
  void onInit() {
    super.onInit();
    favourites.addAll(repo.favourites());
    recent.assignAll(repo.recent());
    load();
  }

  Future<void> load() async {
    try {
      isLoading.value = true;
      all.assignAll(await repo.loadIndex());
      final ids = {for (final d in all) d.id};
      // Only ids that exist in the library index are shown.
      collections.assignAll([
        for (final c in await repo.loadCollections())
          if (c.ids.any(ids.contains)) c,
      ]);
      error.value = null;
    } catch (e) {
      error.value = 'Could not load the dua library.'.tr;
    } finally {
      isLoading.value = false;
    }
  }

  /// Category keys in the order they first appear in the data.
  List<String> get categories {
    final seen = <String>[];
    for (final d in all) {
      if (!seen.contains(d.category)) seen.add(d.category);
    }
    return seen;
  }

  int countIn(String category) =>
      all.where((d) => d.category == category).length;

  List<DuaInfo> inCategory(String category) =>
      all.where((d) => d.category == category).toList();

  List<DuaInfo> get favouriteItems =>
      all.where((d) => favourites.contains(d.id)).toList();

  List<DuaInfo> get recentItems => [
    for (final id in recent) ...all.where((d) => d.id == id),
  ];

  DuaCollection? collectionByKey(String key) =>
      collections.firstWhereOrNull((c) => c.key == key);

  /// Texts of a curated collection, in the collection's order.
  List<DuaInfo> inCollection(String key) {
    final c = collectionByKey(key);
    if (c == null) return const [];
    return [for (final id in c.ids) ?byId(id)];
  }

  DuaInfo? byId(int id) => all.firstWhereOrNull((d) => d.id == id);

  /// Title search (English name, Arabic opening line).
  List<DuaInfo> search(String q) {
    final s = q.trim().toLowerCase();
    if (s.isEmpty) return const [];
    if (ArabicUtils.containsArabic(s)) {
      final key = ArabicUtils.searchKey(s);
      // Arabic script: opening line, Arabic title or Urdu title.
      return all
          .where(
            (d) =>
                ArabicUtils.searchKey(d.opening).contains(key) ||
                ArabicUtils.searchKey(d.nameArabic ?? '').contains(key) ||
                (d.nameUrdu ?? '').contains(s) ||
                (urduContent[d.name] ?? '').contains(s),
          )
          .toList();
    }
    final words = s.split(RegExp(r'\s+'));
    return all.where((d) {
      final n = '${d.name} ${DuaCategory.byKey(d.category).title}'
          .toLowerCase()
          .replaceAll('ziyarat', 'ziarat');
      return words
          .map((w) => w.replaceAll('ziyarat', 'ziarat'))
          .every(n.contains);
    }).toList();
  }

  bool isFavourite(int id) => favourites.contains(id);

  Future<void> toggleFavourite(int id) async {
    final added = !favourites.remove(id);
    if (added) favourites.add(id);
    await repo.saveFavourites(favourites.toSet());
    // v1.7.0: after the favourite is saved (never in the dua reader).
    if (added) adsService()?.onAction(AdActions.favourite);
  }

  Future<void> markOpened(int id) async {
    await repo.pushRecent(id);
    recent.assignAll(repo.recent());
  }
}

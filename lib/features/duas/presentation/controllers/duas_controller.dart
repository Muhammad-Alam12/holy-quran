import 'package:get/get.dart';

import '../../../../core/utils/arabic_utils.dart';
import '../../data/dua_models.dart';
import '../../data/dua_repository.dart';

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
      error.value = null;
    } catch (e) {
      error.value = 'Could not load the dua library.';
    } finally {
      isLoading.value = false;
    }
  }

  int countIn(String category) =>
      all.where((d) => d.category == category).length;

  List<DuaInfo> inCategory(String category) =>
      all.where((d) => d.category == category).toList();

  List<DuaInfo> get favouriteItems =>
      all.where((d) => favourites.contains(d.id)).toList();

  List<DuaInfo> get recentItems => [
        for (final id in recent)
          ...all.where((d) => d.id == id),
      ];

  DuaInfo? byId(int id) => all.firstWhereOrNull((d) => d.id == id);

  /// Title search (English name, Arabic opening line).
  List<DuaInfo> search(String q) {
    final s = q.trim().toLowerCase();
    if (s.isEmpty) return const [];
    if (ArabicUtils.containsArabic(s)) {
      final key = ArabicUtils.searchKey(s);
      return all
          .where((d) => ArabicUtils.searchKey(d.opening).contains(key))
          .toList();
    }
    final words = s.split(RegExp(r'\s+'));
    return all.where((d) {
      final n = d.name.toLowerCase();
      return words.every(n.contains);
    }).toList();
  }

  bool isFavourite(int id) => favourites.contains(id);

  Future<void> toggleFavourite(int id) async {
    if (!favourites.remove(id)) favourites.add(id);
    await repo.saveFavourites(favourites.toSet());
  }

  Future<void> markOpened(int id) async {
    await repo.pushRecent(id);
    recent.assignAll(repo.recent());
  }
}

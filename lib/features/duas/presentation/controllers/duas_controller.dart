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
  final RxList<DuaCollection> collections = <DuaCollection>[].obs;
  final RxList<MonthAmal> months = <MonthAmal>[].obs;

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
      collections.assignAll(await repo.loadCollections());
      months.assignAll(await repo.loadMonthlyAmal());
      error.value = null;
    } catch (e) {
      error.value = 'Could not load the dua library.';
    } finally {
      isLoading.value = false;
    }
  }

  int countIn(String category) =>
      all.where((d) => d.category == category).length;

  /// Items of a library section in a predictable order: texts with the same
  /// stem ("Ramadhan Dua Day", "Dua … Sahifa") are grouped and numbered
  /// ascending; otherwise the curated data order is kept.
  List<DuaInfo> inCategory(String category) {
    final items = all.where((d) => d.category == category).toList();
    final firstPos = <String, int>{};
    for (var i = 0; i < items.length; i++) {
      firstPos.putIfAbsent(items[i].sortStem, () => i);
    }
    final order = {for (var i = 0; i < items.length; i++) items[i].id: i};
    items.sort((a, b) {
      final g = firstPos[a.sortStem]!.compareTo(firstPos[b.sortStem]!);
      if (g != 0) return g;
      final n = a.sortNumber.compareTo(b.sortNumber);
      return n != 0 ? n : order[a.id]!.compareTo(order[b.id]!);
    });
    return items;
  }

  DuaCollection? collection(String key) =>
      collections.firstWhereOrNull((c) => c.key == key);

  /// Resolves ids to records, keeping the given order.
  List<DuaInfo> byIds(Iterable<int> ids) => [for (final id in ids) ?byId(id)];

  MonthAmal? monthAmal(int month) =>
      months.firstWhereOrNull((m) => m.month == month);

  /// Texts linked to one of the Fourteen, ziyarat first.
  List<DuaInfo> forMasum(String key) {
    final extra = masumExtra[key] ?? const <int>[];
    final list = <DuaInfo>[
      ...all.where((d) => d.meta.masum == key),
      for (final id in extra) ?byId(id),
    ];
    final seen = <int>{};
    final unique = [
      for (final d in list)
        if (seen.add(d.id)) d,
    ];
    unique.sort((a, b) {
      final za = a.category == 'ziyarat' ? 0 : 1;
      final zb = b.category == 'ziyarat' ? 0 : 1;
      return za.compareTo(zb);
    });
    return unique;
  }

  /// Texts associated with a masum by their title (the data does not carry
  /// a masum tag for these): "2nd Imam Ziarat", day-of-week ziyarat, etc.
  static const masumExtra = <String, List<int>>{
    'prophet': [114, 115, 304, 320],
    'ali': [108, 192, 193, 154, 306],
    'fatima': [121, 122, 454],
    'hasan': [46, 308],
    'husayn': [419, 420, 421, 422, 424],
    'sajjad': [43, 44, 364, 310],
    'baqir': [123],
    'sadiq': [116],
    'kazim': [47, 312],
    'rida': [117, 428, 429, 430, 431, 432, 433, 434],
    'jawad': [47, 49, 50, 51, 52],
    'hadi': [152, 21],
    'askari': [119, 314],
    'mahdi': [22, 316, 12],
  };

  List<DuaInfo> get favouriteItems =>
      all.where((d) => favourites.contains(d.id)).toList();

  List<DuaInfo> get recentItems => [
    for (final id in recent) ...all.where((d) => d.id == id),
  ];

  DuaInfo? byId(int id) => all.firstWhereOrNull((d) => d.id == id);

  /// Title search (English name, Arabic opening line).
  List<DuaInfo> search(String q) {
    final s = q.trim().toLowerCase();
    if (s.isEmpty) return const [];
    if (ArabicUtils.containsArabic(s)) {
      final key = ArabicUtils.searchKey(s);
      return all
          .where(
            (d) => ArabicUtils.searchKey(
              '${d.opening} ${d.nameArabic ?? ''} ${d.nameUrdu ?? ''}',
            ).contains(key),
          )
          .toList();
    }
    final words = s.split(RegExp(r'\s+'));
    return all.where((d) {
      final n = '${d.name} ${d.nameUrdu ?? ''}'.toLowerCase();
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

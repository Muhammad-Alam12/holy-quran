import 'dart:async';

import 'package:get/get.dart';

import '../../../../core/services/settings_service.dart';
import '../../domain/entities/ayah_search_result.dart';
import '../../domain/repositories/quran_repository.dart';
import '../../../../core/services/ads_service.dart';

class QuranSearchController extends GetxController {
  final QuranRepository _repo = Get.find<QuranRepository>();
  final SettingsService _settings = Get.find<SettingsService>();

  final RxString query = ''.obs;
  final RxList<AyahSearchResult> results = <AyahSearchResult>[].obs;
  final RxBool isSearching = false.obs;
  final RxBool hasSearched = false.obs;

  static const int limit = 200;
  Timer? _debounce;
  int _token = 0;

  void onQueryChanged(String value) {
    query.value = value;
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), _run);
  }

  /// v1.7.0: the keyboard's search button: searches now, then (once per
  /// submit) the configured interstitial may follow.
  Future<void> submit(String value) async {
    query.value = value;
    _debounce?.cancel();
    await _run();
    if (hasSearched.value) adsService()?.onAction(AdActions.searchAyahs);
  }

  Future<void> _run() async {
    final q = query.value.trim();
    final token = ++_token;
    if (q.length < 2 && !RegExp(r'^\d').hasMatch(q)) {
      results.clear();
      hasSearched.value = false;
      return;
    }
    isSearching.value = true;
    try {
      final found = await _repo.searchAyahs(
        q,
        lang: _settings.translationLang.value,
        limit: limit,
      );
      if (token != _token) return; // a newer query is running
      results.assignAll(found);
      hasSearched.value = true;
    } finally {
      if (token == _token) isSearching.value = false;
    }
  }

  @override
  void onClose() {
    _debounce?.cancel();
    super.onClose();
  }
}

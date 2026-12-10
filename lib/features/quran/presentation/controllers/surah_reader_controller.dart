import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/services/settings_service.dart';
import '../../domain/entities/ayah.dart';
import '../../domain/entities/juz.dart';
import '../../domain/entities/surah.dart';
import '../../domain/repositories/quran_repository.dart';
import 'quran_controller.dart';
import '../../../../core/services/ads_service.dart';

/// Reader state for one surah at a time. Next/previous surah reloads in place.
class SurahReaderController extends GetxController {
  SurahReaderController({
    required this.initialSurahId,
    this.initialAyahId,
    this.initialJuz,
  });

  final int initialSurahId;
  final int? initialAyahId;

  /// Opened from the Para tab: the reader shows the para banner.
  final int? initialJuz;

  final QuranRepository _repo = Get.find<QuranRepository>();
  final QuranController quran = Get.find<QuranController>();
  final SettingsService settings = Get.find<SettingsService>();

  final ItemScrollController itemScrollController = ItemScrollController();
  final ItemPositionsListener positionsListener =
      ItemPositionsListener.create();

  final Rxn<Surah> surah = Rxn<Surah>();
  final RxString bismillah = ''.obs;
  final RxBool isLoading = true.obs;
  final RxnString error = RxnString();
  final RxInt currentAyah = 1.obs;
  final RxInt highlightedAyah = 0.obs;

  /// Para mode (opened from the Para tab): the banner shows the para of
  /// the ayah being read, with its start and end, and previous/next para.
  final RxBool paraMode = false.obs;

  /// The para that holds the ayah at the top of the screen.
  JuzInfo get currentJuz =>
      QuranJuz.of(surah.value?.info.id ?? initialSurahId, currentAyah.value);

  /// Opens para [n] at its first ayah (in place, like next/previous surah).
  Future<void> openJuz(int n) async {
    final j = QuranJuz.byNumber(n);
    paraMode.value = true;
    await loadSurah(j.startSurah, ayahId: j.startAyah);
    quran.saveLastRead(j.startSurah, j.startAyah);
  }

  /// Index 0 in the list is the surah header; ayah n sits at index n.
  int? _pendingJumpAyah;
  Timer? _saveDebounce;
  Worker? _langWorker;

  double get surahProgress {
    final s = surah.value;
    if (s == null || s.ayahs.isEmpty) return 0;
    return currentAyah.value / s.ayahs.length;
  }

  bool get hasNext => (surah.value?.info.id ?? 114) < 114;
  bool get hasPrevious => (surah.value?.info.id ?? 1) > 1;

  @override
  void onInit() {
    super.onInit();
    positionsListener.itemPositions.addListener(_onPositionsChanged);
    _langWorker = ever(settings.translationLang, (_) {
      final id = surah.value?.info.id;
      if (id != null) loadSurah(id, ayahId: currentAyah.value);
    });
    paraMode.value = initialJuz != null;
    loadSurah(initialSurahId, ayahId: initialAyahId);
  }

  Future<void> loadSurah(int surahId, {int? ayahId}) async {
    try {
      isLoading.value = true;
      error.value = null;
      if (bismillah.value.isEmpty) {
        bismillah.value = await _repo.getBismillah();
      }
      final loaded = await _repo.getSurah(
        surahId,
        lang: settings.translationLang.value,
      );
      surah.value = loaded;
      currentAyah.value = ayahId ?? 1;
      highlightedAyah.value = ayahId ?? 0;
      _pendingJumpAyah = ayahId;
    } catch (e) {
      error.value = '${'Could not open this surah.'.tr} $e';
    } finally {
      isLoading.value = false;
    }
    if (_pendingJumpAyah != null) {
      // Wait for the list to be laid out before jumping.
      WidgetsBinding.instance.addPostFrameCallback((_) => _jumpPending());
    }
  }

  void _jumpPending() {
    final a = _pendingJumpAyah;
    if (a == null) return;
    if (!itemScrollController.isAttached) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _jumpPending());
      return;
    }
    _pendingJumpAyah = null;
    itemScrollController.jumpTo(index: a);
    Future.delayed(const Duration(seconds: 3), () {
      if (highlightedAyah.value == a) highlightedAyah.value = 0;
    });
  }

  void scrollToAyah(int ayahId) {
    if (!itemScrollController.isAttached) return;
    highlightedAyah.value = ayahId;
    itemScrollController.scrollTo(
      index: ayahId,
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeOutCubic,
    );
    Future.delayed(const Duration(seconds: 3), () {
      if (highlightedAyah.value == ayahId) highlightedAyah.value = 0;
    });
  }

  void _onPositionsChanged() {
    final s = surah.value;
    if (s == null) return;
    final visible = positionsListener.itemPositions.value.where(
      (p) => p.itemTrailingEdge > 0.15 && p.index > 0,
    );
    if (visible.isEmpty) return;
    final top = visible
        .reduce((a, b) => a.itemLeadingEdge < b.itemLeadingEdge ? a : b)
        .index;
    final ayah = top.clamp(1, s.ayahs.length);
    if (ayah != currentAyah.value) {
      currentAyah.value = ayah;
      _saveDebounce?.cancel();
      _saveDebounce = Timer(const Duration(milliseconds: 800), () {
        quran.saveLastRead(s.info.id, ayah);
      });
    }
  }

  void nextSurah() {
    final id = surah.value?.info.id;
    if (id != null && id < 114) _switchTo(id + 1);
  }

  void previousSurah() {
    final id = surah.value?.info.id;
    if (id != null && id > 1) _switchTo(id - 1);
  }

  void _switchTo(int id) {
    loadSurah(id).then((_) {
      if (itemScrollController.isAttached) {
        itemScrollController.jumpTo(index: 0);
      }
      quran.saveLastRead(id, 1);
    });
  }

  String _formatAyah(Ayah ayah) {
    final s = surah.value!;
    final buffer = StringBuffer()..writeln(ayah.arabic);
    if (ayah.translation != null && ayah.translation!.isNotEmpty) {
      buffer
        ..writeln()
        ..writeln(ayah.translation);
    }
    buffer
      ..writeln()
      ..write(
        '— @surah (@ref)'.trParams({
          'surah': '${'Surah'.tr} ${s.info.displayName}',
          'ref': '${s.info.id}:${ayah.number}',
        }),
      );
    return buffer.toString();
  }

  Future<void> copyAyah(Ayah ayah) async {
    await Clipboard.setData(ClipboardData(text: _formatAyah(ayah)));
    Get.snackbar(
      'Copied'.tr,
      'Ayah @key copied to clipboard'.trParams({'key': ayah.key}),
      snackPosition: SnackPosition.BOTTOM,
      duration: const Duration(seconds: 2),
    );
  }

  Future<void> shareAyah(Ayah ayah) async {
    await SharePlus.instance.share(ShareParams(text: _formatAyah(ayah)));
  }

  Future<void> toggleBookmark(Ayah ayah) async {
    final added = await quran.toggleBookmark(ayah.surahId, ayah.number);
    // v1.7.0: saved first; in the reader the action is only counted (no ad
    // interrupts reading).
    if (added) adsService()?.onAction(AdActions.bookmark);
    Get.snackbar(
      added ? 'Bookmarked'.tr : 'Bookmark removed'.tr,
      'Ayah @key'.trParams({'key': ayah.key}),
      snackPosition: SnackPosition.BOTTOM,
      duration: const Duration(seconds: 2),
    );
  }

  @override
  void onClose() {
    final s = surah.value;
    if (s != null) quran.saveLastRead(s.info.id, currentAyah.value);
    _saveDebounce?.cancel();
    _langWorker?.dispose();
    positionsListener.itemPositions.removeListener(_onPositionsChanged);
    super.onClose();
  }
}

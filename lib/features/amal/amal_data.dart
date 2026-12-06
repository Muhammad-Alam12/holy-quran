import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../core/i18n/l10n.dart';
import '../../core/utils/hijri_utils.dart';
import '../duas/data/dua_models.dart';

/// One step of an a'mal entry, verbatim from Mafatih al-Jinan
/// (assets/data/monthly_amal.json).
class AmalStep {
  const AmalStep(this.j);
  final Map<String, dynamic> j;

  /// An instruction or rubric, in the published Urdu translation.
  String? get instructionUr => j['i'] as String?;

  /// A recited line: Arabic + published Urdu.
  bool get isRecited => j['a'] != null;

  /// A text that is already in the dua library (not duplicated here).
  int? get linkId => (j['link'] as num?)?.toInt();

  /// A surah to open in the Quran reader.
  int? get surah => (j['surah'] as num?)?.toInt();

  /// Another a'mal entry.
  String? get entry => j['entry'] as String?;

  DuaLine get line => DuaLine(
    arabic: j['a'] as String?,
    urdu: j['u'] as String?,
    urduSource: j['us'] as String?,
  );
}

/// One section of Mafatih al-Jinan's a'mal of a month (a day, a night or
/// the month as a whole).
class AmalEntry {
  const AmalEntry(this.j);
  final Map<String, dynamic> j;

  String get id => j['id'] as String;
  int get month => j['month'] as int;

  /// Day of the month, 'last', or null (the whole month).
  Object? get day => j['day'];

  /// 'day', 'night' or null.
  String? get time => j['time'] as String?;
  String get titleEn => j['title_en'] as String;
  String get titleUr => j['title_ur'] as String;

  /// Title in the UI language (the Urdu title is Mafatih's own heading).
  String get title => L10n.isUrdu ? titleUr : titleEn;
  String? get summaryEn => j['summary_en'] as String?;

  /// present | completed | added (state before v1.3.0; see the audit).
  String get status => j['status'] as String;
  List<int> get ids => [for (final x in (j['ids'] as List)) (x as num).toInt()];
  List<AmalStep> get steps => [
    for (final s in (j['steps'] as List)) AmalStep(s as Map<String, dynamic>),
  ];
  Map<String, dynamic> get source => j['source'] as Map<String, dynamic>;
  String get sourceUrl => source['url'] as String;

  /// Sort key inside a month: month-wide first, then by day, nights
  /// before their day, the last day at the end.
  double get order {
    final d = day;
    final base = d is int ? d.toDouble() : (d == 'last' ? 31.0 : 0.0);
    return base + (time == 'night' ? 0 : 0.5);
  }

  /// "15th night", "Day 10" … in the UI language.
  String? get dayLabel {
    final d = day;
    if (d == null) return null;
    final n = d == 'last' ? 'Last'.tr : '$d';
    return switch (time) {
      'night' => 'Night @n'.trParams({'n': n}),
      'day' => 'Day @n'.trParams({'n': n}),
      _ => d == 'last' ? 'End of the month'.tr : 'Day @n'.trParams({'n': n}),
    };
  }
}

class AmalMonth {
  const AmalMonth(this.month, this.nameEn, this.nameAr, this.entries);
  final int month;
  final String nameEn;
  final String nameAr;
  final List<AmalEntry> entries;

  String get name => HijriUtils.monthNames[month - 1].tr;
}

/// Loads assets/data/monthly_amal.json once.
class AmalRepository {
  AmalRepository._();

  static const asset = 'assets/data/monthly_amal.json';
  static List<AmalMonth>? _months;
  static Map<String, AmalEntry> _byId = {};

  static Future<List<AmalMonth>> load([AssetBundle? bundle]) async {
    if (_months != null) return _months!;
    final j = jsonDecode(
      await (bundle ?? rootBundle).loadString(asset),
    ) as Map<String, dynamic>;
    final months = <AmalMonth>[];
    for (final m in (j['months'] as List).cast<Map<String, dynamic>>()) {
      final entries = [
        for (final e in (m['entries'] as List))
          AmalEntry(e as Map<String, dynamic>),
      ];
      final ordered = [...entries]..sort((a, b) => a.order.compareTo(b.order));
      months.add(
        AmalMonth(
          m['month'] as int,
          m['name_en'] as String,
          m['name_ar'] as String,
          ordered,
        ),
      );
    }
    _byId = {
      for (final m in months)
        for (final e in m.entries) e.id: e,
    };
    return _months = months;
  }

  static AmalEntry? byId(String id) => _byId[id];

  /// Clears the cache (tests).
  static void reset() {
    _months = null;
    _byId = {};
  }
}

/// Loaded a'mal for the pages.
class AmalController extends GetxController {
  final RxList<AmalMonth> months = <AmalMonth>[].obs;
  final RxBool isLoading = true.obs;
  final RxnString error = RxnString();

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    try {
      months.assignAll(await AmalRepository.load());
    } catch (_) {
      error.value = 'Could not load the a\'mal.'.tr;
    } finally {
      isLoading.value = false;
    }
  }

  static AmalController get to => Get.isRegistered<AmalController>()
      ? Get.find<AmalController>()
      : Get.put(AmalController(), permanent: true);
}

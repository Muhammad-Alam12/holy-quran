import 'dart:async';

import 'package:get/get.dart';
import 'package:hijri/hijri_calendar.dart';

import '../../../../core/services/settings_service.dart';
import '../../../../core/utils/hijri_utils.dart';
import '../../../quran/domain/entities/ayah.dart';
import '../../../quran/domain/entities/surah_info.dart';
import '../../../quran/domain/repositories/quran_repository.dart';
import '../../../quran/presentation/controllers/quran_controller.dart';

class HomeController extends GetxController {
  final SettingsService settings = Get.find<SettingsService>();
  final QuranController quran = Get.find<QuranController>();
  final QuranRepository _repo = Get.find<QuranRepository>();

  final Rx<DateTime> today = DateTime.now().obs;
  final Rx<HijriCalendar> hijri = HijriCalendar.now().obs;

  final Rxn<Ayah> dailyAyah = Rxn<Ayah>();
  final Rxn<SurahInfo> dailyAyahSurah = Rxn<SurahInfo>();

  Timer? _clock;

  String get greeting {
    final h = today.value.hour;
    if (h < 12) return 'Good morning'.tr;
    if (h < 17) return 'Good afternoon'.tr;
    return 'Good evening'.tr;
  }

  @override
  void onInit() {
    super.onInit();
    _refreshDates();
    ever(settings.hijriAdjustment, (_) => _refreshDates());
    ever(settings.translationLang, (_) => _loadDailyAyah());
    _loadDailyAyah();
    // Roll the dates over at midnight while the app stays open.
    _clock = Timer.periodic(const Duration(minutes: 1), (_) {
      final now = DateTime.now();
      if (now.day != today.value.day) {
        _refreshDates();
        _loadDailyAyah();
      } else {
        today.value = now;
      }
    });
  }

  void _refreshDates() {
    final now = DateTime.now();
    today.value = now;
    hijri.value = HijriUtils.fromGregorian(
      now,
      adjustment: settings.hijriAdjustment.value,
    );
  }

  /// Picks one ayah per calendar day (same for everyone on that date),
  /// straight from the bundled Quran JSON.
  Future<void> _loadDailyAyah() async {
    final total = await _repo.totalAyahCount();
    if (total == 0) return;
    final now = DateTime.now();
    final dayNumber =
        DateTime.utc(now.year, now.month, now.day).millisecondsSinceEpoch ~/
        Duration.millisecondsPerDay;
    final ordinal = (dayNumber * 7919) % total + 1; // prime stride

    final surahs = await _repo.getSurahList(
      lang: settings.translationLang.value,
    );
    var remaining = ordinal;
    for (final s in surahs) {
      if (remaining <= s.totalVerses) {
        dailyAyahSurah.value = s;
        dailyAyah.value = await _repo.getAyah(
          s.id,
          remaining,
          lang: settings.translationLang.value,
        );
        return;
      }
      remaining -= s.totalVerses;
    }
  }

  @override
  void onClose() {
    _clock?.cancel();
    super.onClose();
  }
}

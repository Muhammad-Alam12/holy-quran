import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../constants/quran_languages.dart';
import '../constants/storage_keys.dart';
import '../theme/app_fonts.dart';

/// A prayer-time calculation method (angles in degrees below the horizon).
class PrayerMethod {
  const PrayerMethod(this.key, this.label, this.fajr, this.maghrib, this.isha);
  final String key;
  final String label;
  final double fajr;
  final double maghrib;
  final double isha;

  /// Both are Shia Ithna-Ashari methods (praytimes.org parameter tables).
  static const all = [
    PrayerMethod(
      'jafari',
      'Shia Ithna-Ashari (Jafari), Leva Institute, Qum',
      16,
      4,
      14,
    ),
    PrayerMethod(
      'tehran',
      'Institute of Geophysics, University of Tehran',
      17.7,
      4.5,
      14,
    ),
  ];

  static PrayerMethod byKey(String k) =>
      all.firstWhere((m) => m.key == k, orElse: () => all.first);
}

/// Simple, reactive user settings backed by SharedPreferences.
class SettingsService extends GetxService {
  late final SharedPreferences _prefs;

  static const double minArabicSize = 20;
  static const double maxArabicSize = 44;
  static const double minTranslationSize = 12;
  static const double maxTranslationSize = 26;
  static const double minUrduSize = 14;
  static const double maxUrduSize = 30;

  static const double defaultArabicSize = 28;
  static const double defaultTranslationSize = 16;
  static const double defaultUrduSize = 19;

  static const prayerNames = ['Fajr', 'Dhuhr', 'Asr', 'Maghrib', 'Isha'];

  final Rx<ThemeMode> themeMode = ThemeMode.system.obs;
  final RxDouble arabicFontSize = defaultArabicSize.obs;
  final RxDouble translationFontSize = defaultTranslationSize.obs;
  final RxDouble urduFontSize = defaultUrduSize.obs;
  final RxString translationLang = QuranLanguages.primaryCode.obs;
  final RxBool showTranslation = true.obs;
  final RxBool showTransliteration = false.obs;

  /// App interface language: 'en' or 'ur'.
  final RxString appLanguage = 'en'.obs;

  final RxString quranFont = AppFonts.defaultQuran.obs;
  final RxString urduFont = AppFonts.defaultUrdu.obs;
  final RxString englishFont = AppFonts.defaultEnglish.obs;

  /// Dua translation shown under the Arabic: 'en', 'ur' or 'both'.
  final RxString duaTranslation = 'both'.obs;

  /// Days added to the calculated Hijri date (-2..+2) for local moon sighting.
  final RxInt hijriAdjustment = 0.obs;

  final RxString prayerMethod = 'jafari'.obs;

  /// Minutes added to each prayer time, keyed by prayer name.
  final RxMap<String, int> prayerOffsets = <String, int>{}.obs;

  Future<SettingsService> init() async {
    _prefs = await SharedPreferences.getInstance();
    themeMode.value =
        ThemeMode.values[_prefs.getInt(StorageKeys.themeMode) ?? 0];
    arabicFontSize.value =
        _prefs.getDouble(StorageKeys.arabicFontSize) ?? defaultArabicSize;
    translationFontSize.value =
        _prefs.getDouble(StorageKeys.translationFontSize) ??
        defaultTranslationSize;
    urduFontSize.value =
        _prefs.getDouble(StorageKeys.urduFontSize) ?? defaultUrduSize;
    translationLang.value =
        _prefs.getString(StorageKeys.translationLang) ??
        QuranLanguages.primaryCode;
    showTranslation.value = _prefs.getBool(StorageKeys.showTranslation) ?? true;
    showTransliteration.value =
        _prefs.getBool(StorageKeys.showTransliteration) ?? false;
    hijriAdjustment.value = _prefs.getInt(StorageKeys.hijriAdjustment) ?? 0;
    duaTranslation.value =
        _prefs.getString(StorageKeys.duaTranslation) ?? 'both';
    appLanguage.value = _prefs.getString(StorageKeys.appLanguage) ?? 'en';
    quranFont.value = _valid(
      _prefs.getString(StorageKeys.quranFont),
      AppFonts.quranFonts,
      AppFonts.defaultQuran,
    );
    urduFont.value = _valid(
      _prefs.getString(StorageKeys.urduFont),
      AppFonts.urduFonts,
      AppFonts.defaultUrdu,
    );
    englishFont.value = _valid(
      _prefs.getString(StorageKeys.englishFont),
      AppFonts.englishFonts,
      AppFonts.defaultEnglish,
    );
    prayerMethod.value = _prefs.getString(StorageKeys.prayerMethod) ?? 'jafari';
    for (final p in prayerNames) {
      prayerOffsets[p] = _prefs.getInt('${StorageKeys.prayerOffset}_$p') ?? 0;
    }
    return this;
  }

  static String _valid(String? v, List<FontOption> opts, String def) =>
      opts.any((o) => o.family == v) ? v! : def;

  SharedPreferences get prefs => _prefs;

  Locale get locale => appLanguage.value == 'ur'
      ? const Locale('ur', 'PK')
      : const Locale('en', 'US');

  bool get isUrdu => appLanguage.value == 'ur';

  Future<void> setThemeMode(ThemeMode mode) async {
    themeMode.value = mode;
    Get.changeThemeMode(mode);
    await _prefs.setInt(StorageKeys.themeMode, mode.index);
  }

  Future<void> setAppLanguage(String code) async {
    appLanguage.value = code;
    await _prefs.setString(StorageKeys.appLanguage, code);
    await Get.updateLocale(locale);
  }

  Future<void> setQuranFont(String family) async {
    quranFont.value = family;
    await _prefs.setString(StorageKeys.quranFont, family);
    _refreshFonts();
  }

  Future<void> setUrduFont(String family) async {
    urduFont.value = family;
    await _prefs.setString(StorageKeys.urduFont, family);
    _refreshFonts();
  }

  Future<void> setEnglishFont(String family) async {
    englishFont.value = family;
    await _prefs.setString(StorageKeys.englishFont, family);
    _refreshFonts();
  }

  /// Rebuilds every widget so text styles that read [AppFonts] pick up
  /// the new family at once — no restart needed.
  void _refreshFonts() {
    if (Get.context != null) Get.forceAppUpdate();
  }

  Future<void> resetFonts() async {
    quranFont.value = AppFonts.defaultQuran;
    urduFont.value = AppFonts.defaultUrdu;
    englishFont.value = AppFonts.defaultEnglish;
    arabicFontSize.value = defaultArabicSize;
    translationFontSize.value = defaultTranslationSize;
    urduFontSize.value = defaultUrduSize;
    for (final k in [
      StorageKeys.quranFont,
      StorageKeys.urduFont,
      StorageKeys.englishFont,
      StorageKeys.arabicFontSize,
      StorageKeys.translationFontSize,
      StorageKeys.urduFontSize,
    ]) {
      await _prefs.remove(k);
    }
    _refreshFonts();
  }

  Future<void> setArabicFontSize(double size) async {
    arabicFontSize.value = size.clamp(minArabicSize, maxArabicSize);
    await _prefs.setDouble(StorageKeys.arabicFontSize, arabicFontSize.value);
  }

  Future<void> setTranslationFontSize(double size) async {
    translationFontSize.value = size.clamp(
      minTranslationSize,
      maxTranslationSize,
    );
    await _prefs.setDouble(
      StorageKeys.translationFontSize,
      translationFontSize.value,
    );
  }

  Future<void> setUrduFontSize(double size) async {
    urduFontSize.value = size.clamp(minUrduSize, maxUrduSize);
    await _prefs.setDouble(StorageKeys.urduFontSize, urduFontSize.value);
  }

  Future<void> setTranslationLang(String code) async {
    translationLang.value = code;
    await _prefs.setString(StorageKeys.translationLang, code);
  }

  Future<void> setShowTranslation(bool value) async {
    showTranslation.value = value;
    await _prefs.setBool(StorageKeys.showTranslation, value);
  }

  Future<void> setShowTransliteration(bool value) async {
    showTransliteration.value = value;
    await _prefs.setBool(StorageKeys.showTransliteration, value);
  }

  Future<void> setHijriAdjustment(int days) async {
    hijriAdjustment.value = days.clamp(-2, 2);
    await _prefs.setInt(StorageKeys.hijriAdjustment, hijriAdjustment.value);
  }

  Future<void> setDuaTranslation(String mode) async {
    duaTranslation.value = mode;
    await _prefs.setString(StorageKeys.duaTranslation, mode);
  }

  Future<void> setPrayerMethod(String key) async {
    prayerMethod.value = key;
    await _prefs.setString(StorageKeys.prayerMethod, key);
  }

  Future<void> setPrayerOffset(String prayer, int minutes) async {
    prayerOffsets[prayer] = minutes.clamp(-30, 30);
    await _prefs.setInt(
      '${StorageKeys.prayerOffset}_$prayer',
      prayerOffsets[prayer]!,
    );
  }
}

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../constants/quran_languages.dart';
import '../constants/storage_keys.dart';

/// Simple, reactive user settings backed by SharedPreferences.
class SettingsService extends GetxService {
  late final SharedPreferences _prefs;

  static const double minArabicSize = 20;
  static const double maxArabicSize = 44;
  static const double minTranslationSize = 12;
  static const double maxTranslationSize = 26;
  static const double minUrduSize = 12;
  static const double maxUrduSize = 28;
  static const double defaultArabicSize = 28;
  static const double defaultTranslationSize = 16;
  static const double defaultUrduSize = 16;

  /// Font family keys (see AppFontChoices): pubspec family names.
  static const String defaultUrduFont = 'NotoNastaliqUrdu';
  static const String defaultEnglishFont = 'Roboto';
  static const String defaultQuranFont = 'AmiriQuran';

  final Rx<ThemeMode> themeMode = ThemeMode.system.obs;

  /// Quranic Arabic (and dua Arabic) size.
  final RxDouble arabicFontSize = defaultArabicSize.obs;

  /// English text size (translations, English reading text).
  final RxDouble translationFontSize = defaultTranslationSize.obs;

  /// Urdu reading text size (translations, duas, biographies).
  final RxDouble urduFontSize = defaultUrduSize.obs;

  final RxString urduFont = defaultUrduFont.obs;
  final RxString englishFont = defaultEnglishFont.obs;
  final RxString quranFont = defaultQuranFont.obs;
  final RxString translationLang = QuranLanguages.primaryCode.obs;
  final RxBool showTranslation = true.obs;
  final RxBool showTransliteration = false.obs;

  /// Dua translation shown under the Arabic: 'en', 'ur' or 'both'.
  final RxString duaTranslation = 'both'.obs;

  /// Show the Arabic text of duas and library texts.
  final RxBool showArabic = true.obs;

  /// App interface language: 'en' or 'ur'.
  final RxString language = 'en'.obs;

  /// Days added to the calculated Hijri date (-2..+2) for local moon sighting.
  final RxInt hijriAdjustment = 0.obs;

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
    urduFont.value = _prefs.getString(StorageKeys.urduFont) ?? defaultUrduFont;
    englishFont.value =
        _prefs.getString(StorageKeys.englishFont) ?? defaultEnglishFont;
    quranFont.value =
        _prefs.getString(StorageKeys.quranFont) ?? defaultQuranFont;
    translationLang.value =
        _prefs.getString(StorageKeys.translationLang) ??
        QuranLanguages.primaryCode;
    showTranslation.value = _prefs.getBool(StorageKeys.showTranslation) ?? true;
    showTransliteration.value =
        _prefs.getBool(StorageKeys.showTransliteration) ?? false;
    hijriAdjustment.value = _prefs.getInt(StorageKeys.hijriAdjustment) ?? 0;
    language.value = _prefs.getString(StorageKeys.language) ?? 'en';
    // Without a saved choice the translations follow the UI language.
    duaTranslation.value =
        _prefs.getString(StorageKeys.duaTranslation) ??
        (language.value == 'ur' ? 'ur' : 'both');
    if (language.value == 'ur' &&
        _prefs.getString(StorageKeys.translationLang) == null) {
      translationLang.value = 'ur';
    }
    showArabic.value = _prefs.getBool(StorageKeys.showArabic) ?? true;
    return this;
  }

  SharedPreferences get prefs => _prefs;

  bool get isUrdu => language.value == 'ur';

  Locale get locale =>
      isUrdu ? const Locale('ur', 'PK') : const Locale('en', 'US');

  /// Switches the interface language at once (no restart) and saves it.
  /// The Quran and dua translations follow: Urdu UI reads the Urdu
  /// translation, English UI the English one. A reader who wants both can
  /// still turn them on in Reading settings afterwards.
  Future<void> setLanguage(String code) async {
    final next = code == 'ur' ? 'ur' : 'en';
    if (next != language.value) {
      if (next == 'ur') {
        if (duaTranslation.value != 'ur') await setDuaTranslation('ur');
        await setShowTranslation(true);
        if (translationLang.value == 'en') await setTranslationLang('ur');
      } else {
        if (duaTranslation.value == 'ur') await setDuaTranslation('both');
        if (translationLang.value == 'ur') await setTranslationLang('en');
      }
    }
    language.value = next;
    await _prefs.setString(StorageKeys.language, language.value);
    await Get.updateLocale(locale);
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    themeMode.value = mode;
    Get.changeThemeMode(mode);
    await _prefs.setInt(StorageKeys.themeMode, mode.index);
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

  /// Urdu reading font; never touches the Quran or English font.
  Future<void> setUrduFont(String key) async {
    urduFont.value = key;
    await _prefs.setString(StorageKeys.urduFont, key);
  }

  /// English font; never touches the Quran or Urdu font.
  Future<void> setEnglishFont(String key) async {
    englishFont.value = key;
    await _prefs.setString(StorageKeys.englishFont, key);
  }

  /// Quranic Arabic font; never touches the Urdu or English font.
  Future<void> setQuranFont(String key) async {
    quranFont.value = key;
    await _prefs.setString(StorageKeys.quranFont, key);
  }

  /// Back to the bundled default fonts and sizes.
  Future<void> resetTypography() async {
    await setUrduFont(defaultUrduFont);
    await setEnglishFont(defaultEnglishFont);
    await setQuranFont(defaultQuranFont);
    await setArabicFontSize(defaultArabicSize);
    await setTranslationFontSize(defaultTranslationSize);
    await setUrduFontSize(defaultUrduSize);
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

  bool get showEnglishTr =>
      showTranslation.value && duaTranslation.value != 'ur';
  bool get showUrduTr => showTranslation.value && duaTranslation.value != 'en';

  /// Turns the English and Urdu translations on or off independently.
  Future<void> setTranslations({
    required bool english,
    required bool urdu,
  }) async {
    if (!english && !urdu) {
      await setShowTranslation(false);
      return;
    }
    await setShowTranslation(true);
    await setDuaTranslation(
      english && urdu
          ? 'both'
          : english
          ? 'en'
          : 'ur',
    );
  }

  Future<void> setShowArabic(bool v) async {
    showArabic.value = v;
    await _prefs.setBool(StorageKeys.showArabic, v);
  }

  Future<void> setDuaTranslation(String mode) async {
    duaTranslation.value = mode;
    await _prefs.setString(StorageKeys.duaTranslation, mode);
  }
}

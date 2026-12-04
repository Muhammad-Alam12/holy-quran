import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/constants/storage_keys.dart';
import '../../core/services/settings_service.dart';

/// One phrase of dhikr with its target count.
class Dhikr {
  const Dhikr(
    this.arabic,
    this.transliteration,
    this.english,
    this.urdu,
    this.target,
  );
  final String arabic;
  final String transliteration;
  final String english;
  final String urdu;

  /// 0 = no target (free count).
  final int target;

  Dhikr withTarget(int t) => Dhikr(arabic, transliteration, english, urdu, t);

  Map<String, dynamic> toJson() => {
    'a': arabic,
    't': transliteration,
    'e': english,
    'u': urdu,
    'n': target,
  };

  factory Dhikr.fromJson(Map<String, dynamic> j) => Dhikr(
    (j['a'] as String?) ?? '',
    (j['t'] as String?) ?? '',
    (j['e'] as String?) ?? '',
    (j['u'] as String?) ?? '',
    (j['n'] as num?)?.toInt() ?? 0,
  );
}

/// A tasbeeh: one or more dhikr recited in order.
class TasbeehPreset {
  const TasbeehPreset(
    this.id,
    this.name,
    this.steps, {
    this.note,
    this.custom = false,
  });
  final String id;

  /// English name (a translation key for built-ins; free text for custom).
  final String name;
  final List<Dhikr> steps;
  final String? note;
  final bool custom;

  bool get multiStep => steps.length > 1;
  int get total => steps.fold(0, (a, s) => a + s.target);

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'steps': [for (final s in steps) s.toJson()],
  };

  factory TasbeehPreset.fromJson(Map<String, dynamic> j) =>
      TasbeehPreset(j['id'] as String, j['name'] as String, [
        for (final s in (j['steps'] as List))
          Dhikr.fromJson(s as Map<String, dynamic>),
      ], custom: true);
}

/// Built-in dhikr commonly recited by Shia Muslims.
class TasbeehPresets {
  TasbeehPresets._();

  static const fatima = TasbeehPreset(
    'fatima',
    'Tasbih of Fatima al-Zahra (a)',
    [
      Dhikr(
        'اللّٰهُ أَكْبَرُ',
        'Allahu Akbar',
        'Allah is the Greatest',
        'اللہ سب سے بڑا ہے',
        34,
      ),
      Dhikr(
        'الْحَمْدُ لِلّٰهِ',
        'Alhamdu lillah',
        'All praise is for Allah',
        'تمام تعریفیں اللہ کے لیے ہیں',
        33,
      ),
      Dhikr(
        'سُبْحَانَ اللّٰهِ',
        'Subhan Allah',
        'Glory be to Allah',
        'اللہ پاک ہے',
        33,
      ),
    ],
    note: 'After every obligatory prayer and before sleeping',
  );

  static const builtIn = <TasbeehPreset>[
    fatima,
    TasbeehPreset('salawat', 'Salawat', [
      Dhikr(
        'اللّٰهُمَّ صَلِّ عَلَىٰ مُحَمَّدٍ وَآلِ مُحَمَّدٍ',
        'Allahumma salli \'ala Muhammadin wa ali Muhammad',
        'O Allah, bless Muhammad and the family of Muhammad',
        'اے اللہ! محمد اور آلِ محمد پر رحمت نازل فرما',
        100,
      ),
    ]),
    TasbeehPreset('istighfar', 'Istighfar', [
      Dhikr(
        'أَسْتَغْفِرُ اللّٰهَ رَبِّي وَأَتُوبُ إِلَيْهِ',
        'Astaghfirullaha rabbi wa atubu ilayh',
        'I seek forgiveness from Allah, my Lord, and turn to Him',
        'میں اپنے رب اللہ سے مغفرت چاہتا ہوں اور اسی کی طرف رجوع کرتا ہوں',
        70,
      ),
    ], note: '70 times, e.g. after Asr'),
    TasbeehPreset('tahlil', 'Tahlil', [
      Dhikr(
        'لَا إِلٰهَ إِلَّا اللّٰهُ',
        'La ilaha illallah',
        'There is no god but Allah',
        'اللہ کے سوا کوئی معبود نہیں',
        100,
      ),
    ]),
    TasbeehPreset('hawqala', 'Hawqala', [
      Dhikr(
        'لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللّٰهِ',
        'La hawla wa la quwwata illa billah',
        'There is no power and no strength except with Allah',
        'اللہ کے سوا نہ کوئی طاقت ہے نہ قوت',
        100,
      ),
    ]),
    TasbeehPreset('tasbih', 'Subhan Allah wa bihamdihi', [
      Dhikr(
        'سُبْحَانَ اللّٰهِ وَبِحَمْدِهِ',
        'Subhan Allahi wa bihamdihi',
        'Glory be to Allah and praise be to Him',
        'اللہ پاک ہے اور اسی کی حمد ہے',
        100,
      ),
    ]),
    TasbeehPreset('afw', 'Al-\'Afw (Salat al-Layl)', [
      Dhikr(
        'الْعَفْوَ',
        'Al-\'Afw',
        '(I ask) pardon',
        'معافی (چاہتا ہوں)',
        300,
      ),
    ], note: '300 times in the Witr of the night prayer'),
    TasbeehPreset('faraj', 'Dua for the Faraj', [
      Dhikr(
        'اللّٰهُمَّ عَجِّلْ لِوَلِيِّكَ الْفَرَجَ',
        'Allahumma \'ajjil li-waliyyika al-faraj',
        'O Allah, hasten the relief of Your guardian',
        'اے اللہ! اپنے ولی کے ظہور میں جلدی فرما',
        100,
      ),
    ]),
    TasbeehPreset('free', 'Free count', [Dhikr('', '', '', '', 0)]),
  ];

  /// Targets offered for single-phrase tasbeeh.
  static const targets = [33, 34, 100, 1000, 0];
}

/// Tasbeeh state. Every change is written to SharedPreferences straight
/// away (its in-memory cache updates synchronously), so a count is never
/// lost when the app is closed and never counted twice.
class TasbeehController extends GetxController {
  TasbeehController({SharedPreferences? prefs, this.hapticsEnabled = true})
    : _prefsOverride = prefs;

  final SharedPreferences? _prefsOverride;
  late final SharedPreferences _prefs;
  bool hapticsEnabled;

  static const _presetKey = 'tasbeeh_preset';
  static const _stepKey = 'tasbeeh_step';
  static const _targetKey = 'tasbeeh_target';
  static const _historyKey = 'tasbeeh_history';
  static const _roundsKey = 'tasbeeh_rounds';
  static const _customKey = 'tasbeeh_custom';
  static const _hapticsKey = 'tasbeeh_haptics';
  static const _doneKey = 'tasbeeh_done';

  final RxString presetId = 'fatima'.obs;
  final RxInt step = 0.obs;
  final RxInt count = 0.obs;
  final RxInt total = 0.obs;

  /// Target chosen for a single-phrase preset (null = its own target).
  final RxnInt targetOverride = RxnInt();
  final RxBool completed = false.obs;
  final RxBool haptics = true.obs;
  final RxMap<String, int> history = <String, int>{}.obs;
  final RxMap<String, int> rounds = <String, int>{}.obs;
  final RxList<TasbeehPreset> custom = <TasbeehPreset>[].obs;

  /// Changes since the page opened, newest last: (step, count, completed,
  /// wasTap).
  final List<(int, int, bool, bool)> _undo = [];
  final RxBool canUndo = false.obs;

  /// Bumped after a step or round completes, for UI feedback.
  final RxInt milestone = 0.obs;

  @override
  void onInit() {
    super.onInit();
    _prefs = _prefsOverride ?? Get.find<SettingsService>().prefs;
    _load();
  }

  void _load() {
    final p = _prefs;
    try {
      final raw = p.getString(_customKey);
      if (raw != null) {
        custom.assignAll([
          for (final e in jsonDecode(raw) as List)
            TasbeehPreset.fromJson(e as Map<String, dynamic>),
        ]);
      }
    } catch (_) {}
    presetId.value = p.getString(_presetKey) ?? 'fatima';
    if (presets.every((x) => x.id != presetId.value)) presetId.value = 'fatima';
    targetOverride.value = p.getInt(_targetKey);
    step.value = (p.getInt(_stepKey) ?? 0).clamp(0, preset.steps.length - 1);
    count.value = p.getInt(StorageKeys.tasbeehCount) ?? 0;
    total.value = p.getInt(StorageKeys.tasbeehTotal) ?? 0;
    completed.value = p.getBool(_doneKey) ?? false;
    haptics.value = p.getBool(_hapticsKey) ?? hapticsEnabled;
    history.assignAll(_readMap(_historyKey));
    rounds.assignAll(_readMap(_roundsKey));
  }

  Map<String, int> _readMap(String key) {
    try {
      final raw = _prefs.getString(key);
      if (raw == null) return {};
      return (jsonDecode(raw) as Map).map(
        (k, v) => MapEntry(k as String, (v as num).toInt()),
      );
    } catch (_) {
      return {};
    }
  }

  List<TasbeehPreset> get presets => [...TasbeehPresets.builtIn, ...custom];

  TasbeehPreset get preset => presets.firstWhere(
    (p) => p.id == presetId.value,
    orElse: () => TasbeehPresets.fatima,
  );

  Dhikr get dhikr {
    final p = preset;
    final s = p.steps[step.value.clamp(0, p.steps.length - 1)];
    final o = targetOverride.value;
    return (!p.multiStep && o != null) ? s.withTarget(o) : s;
  }

  int get target => dhikr.target;

  static String dayKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  int get todayCount => history[dayKey(DateTime.now())] ?? 0;
  int get todayRounds => rounds[dayKey(DateTime.now())] ?? 0;

  void _save() {
    _prefs.setString(_presetKey, presetId.value);
    _prefs.setInt(_stepKey, step.value);
    _prefs.setInt(StorageKeys.tasbeehCount, count.value);
    _prefs.setInt(StorageKeys.tasbeehTotal, total.value);
    _prefs.setBool(_doneKey, completed.value);
    final o = targetOverride.value;
    o == null ? _prefs.remove(_targetKey) : _prefs.setInt(_targetKey, o);
    _prefs.setString(_historyKey, jsonEncode(history));
    _prefs.setString(_roundsKey, jsonEncode(rounds));
  }

  void _pushUndo(bool tap) {
    _undo.add((step.value, count.value, completed.value, tap));
    if (_undo.length > 200) _undo.removeAt(0);
    canUndo.value = true;
  }

  void _buzz(int level) {
    if (!haptics.value) return;
    switch (level) {
      case 0:
        HapticFeedback.selectionClick();
      case 1:
        HapticFeedback.mediumImpact();
      default:
        HapticFeedback.heavyImpact();
    }
  }

  /// One tap of the counter.
  void increment() {
    _pushUndo(true);
    if (completed.value) {
      // A tap after completion starts a new round and counts.
      completed.value = false;
      step.value = 0;
      count.value = 0;
    }
    count.value++;
    total.value++;
    final k = dayKey(DateTime.now());
    history[k] = (history[k] ?? 0) + 1;
    final t = target;
    if (t > 0 && count.value >= t) {
      if (step.value < preset.steps.length - 1) {
        step.value++;
        count.value = 0;
        milestone.value++;
        _buzz(1);
      } else {
        completed.value = true;
        rounds[k] = (rounds[k] ?? 0) + 1;
        milestone.value++;
        _buzz(2);
      }
    } else {
      _buzz(0);
    }
    _save();
  }

  /// Reverts the last tap or reset.
  void undo() {
    if (_undo.isEmpty) return;
    final (s, c, done, tap) = _undo.removeLast();
    if (tap) {
      total.value = (total.value - 1).clamp(0, 1 << 31);
      final k = dayKey(DateTime.now());
      final v = (history[k] ?? 0) - 1;
      v <= 0 ? history.remove(k) : history[k] = v;
      if (completed.value && !done) {
        final r = (rounds[k] ?? 0) - 1;
        r <= 0 ? rounds.remove(k) : rounds[k] = r;
      }
    }
    step.value = s;
    count.value = c;
    completed.value = done;
    canUndo.value = _undo.isNotEmpty;
    _buzz(0);
    _save();
  }

  /// Back to the first phrase at zero. Totals are kept; undo restores.
  void reset() {
    _pushUndo(false);
    step.value = 0;
    count.value = 0;
    completed.value = false;
    _save();
  }

  void select(String id) {
    if (id == presetId.value) return;
    presetId.value = id;
    targetOverride.value = null;
    step.value = 0;
    count.value = 0;
    completed.value = false;
    _undo.clear();
    canUndo.value = false;
    _save();
  }

  void setTarget(int t) {
    targetOverride.value = t;
    if (t > 0 && count.value >= t) count.value = 0;
    completed.value = false;
    _save();
  }

  void setHaptics(bool v) {
    haptics.value = v;
    _prefs.setBool(_hapticsKey, v);
  }

  Future<TasbeehPreset> addCustom(
    String name,
    String arabic,
    int target,
  ) async {
    final p = TasbeehPreset(
      'custom_${DateTime.now().millisecondsSinceEpoch}',
      name.trim().isEmpty ? 'My tasbeeh'.tr : name.trim(),
      [Dhikr(arabic.trim(), name.trim(), '', '', target)],
      custom: true,
    );
    custom.add(p);
    await _prefs.setString(
      _customKey,
      jsonEncode([for (final c in custom) c.toJson()]),
    );
    select(p.id);
    return p;
  }

  Future<void> deleteCustom(String id) async {
    custom.removeWhere((c) => c.id == id);
    await _prefs.setString(
      _customKey,
      jsonEncode([for (final c in custom) c.toJson()]),
    );
    if (presetId.value == id) select('fatima');
  }

  /// Last [days] days, oldest first: (day, count).
  List<(DateTime, int)> lastDays(int days) {
    final now = DateTime.now();
    return [
      for (var i = days - 1; i >= 0; i--)
        () {
          final d = DateTime(now.year, now.month, now.day - i);
          return (d, history[dayKey(d)] ?? 0);
        }(),
    ];
  }
}

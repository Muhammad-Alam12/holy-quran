import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:hijri/hijri_calendar.dart';

import '../../core/services/notification_service.dart';
import '../../core/services/settings_service.dart';
import '../../core/utils/hijri_utils.dart';
import '../../core/utils/prayer_calc.dart';
import '../calendar/calendar.dart';
import '../duas/presentation/controllers/duas_controller.dart';
import '../home/daily_recommendation.dart';
import 'location_service.dart';
import '../../core/i18n/l10n.dart';

/// Next prayer and the time left until it.
class NextPrayer {
  const NextPrayer(this.name, this.at);
  final String name;
  final DateTime at;
  Duration left(DateTime now) => at.difference(now);
}

/// Pure planner for every scheduled notification. Kept free of plugins so
/// it can be unit tested.
class AlarmPlanner {
  AlarmPlanner._();

  /// Id ranges: prayers 1000+, before-reminders 3000+, occasions 6000+,
  /// daily dua 8000+.
  static List<PlannedNotification> prayers({
    required DateTime now,
    required List<Map<String, DateTime?>> days,
    required Set<String> enabled,
    required int minutesBefore,
    required String sound,
    required String Function(String prayer) title,
    required String Function(String prayer) body,
    required String Function(String prayer, int minutes) beforeTitle,
  }) {
    final out = <PlannedNotification>[];
    for (var d = 0; d < days.length; d++) {
      for (var i = 0; i < PrayerCalc.obligatory.length; i++) {
        final name = PrayerCalc.obligatory[i];
        if (!enabled.contains(name)) continue;
        final at = days[d][name];
        if (at == null) continue;
        if (at.isAfter(now)) {
          out.add(
            PlannedNotification(
              id: 1000 + d * 10 + i,
              when: at,
              title: title(name),
              body: body(name),
              channel: NotificationService.channelForSound(sound),
            ),
          );
        }
        if (minutesBefore > 0) {
          final pre = at.subtract(Duration(minutes: minutesBefore));
          if (pre.isAfter(now)) {
            out.add(
              PlannedNotification(
                id: 3000 + d * 10 + i,
                when: pre,
                title: beforeTitle(name, minutesBefore),
                body: body(name),
                channel: NotificationService.chPrayerBefore,
              ),
            );
          }
        }
      }
    }
    return out;
  }
}

/// Prayer settings, today's times, next-prayer countdown and the schedule
/// of prayer alarms and reminders.
class PrayerService extends GetxService with WidgetsBindingObserver {
  static const _methodKey = 'prayer_method';
  static const _offsetsKey = 'prayer_offsets';
  static const _alarmsKey = 'alarm_enabled';
  static const _alarmPrayersKey = 'alarm_prayers';
  static const _beforeKey = 'alarm_before_min';
  static const _soundKey = 'alarm_sound';
  static const _occasionKey = 'remind_occasions';
  static const _dailyDuaKey = 'remind_daily_dua';
  static const _dailyDuaHourKey = 'remind_daily_dua_hour';
  static const _setupKey = 'prayer_setup_done';

  /// Days of prayer alarms kept scheduled ahead (re-planned on each launch,
  /// resume, day change and settings change).
  static const daysAhead = 10;

  final RxString methodKey = PrayerMethod.jafari.key.obs;
  final RxMap<String, int> offsets = <String, int>{}.obs;
  final RxBool alarmsEnabled = true.obs;
  final RxSet<String> alarmPrayers = {...PrayerCalc.obligatory}.obs;
  final RxInt minutesBefore = 0.obs;
  final RxString sound = 'adhan'.obs;
  final RxBool occasionReminders = true.obs;
  final RxBool dailyDua = false.obs;
  final RxInt dailyDuaHour = 8.obs;

  final RxMap<String, DateTime?> today = <String, DateTime?>{}.obs;
  final Rx<DateTime> now = DateTime.now().obs;
  final Rxn<NextPrayer> next = Rxn<NextPrayer>();

  Timer? _ticker;
  Timer? _debounce;
  DateTime _day = DateTime.now();
  Duration _offset = DateTime.now().timeZoneOffset;
  bool _started = false;

  SettingsService get _s => Get.find<SettingsService>();
  LocationService get _loc => Get.find<LocationService>();
  NotificationService? get _n => Get.isRegistered<NotificationService>()
      ? Get.find<NotificationService>()
      : null;

  PrayerMethod get method => PrayerMethod.byKey(methodKey.value);

  /// The alert sound to use: the saved one, else 'default' for a user who
  /// already used the app before v1.3.0 (any prayer key saved), else the
  /// adhan for a new install. An unknown saved value falls back to
  /// 'default'.
  static String soundFromPrefs(String? saved, Set<String> keys) {
    if (saved != null) {
      return NotificationService.sounds.contains(saved) ? saved : 'default';
    }
    const earlier = {
      _setupKey,
      _alarmsKey,
      _alarmPrayersKey,
      _methodKey,
      _offsetsKey,
      _beforeKey,
      _occasionKey,
      _dailyDuaKey,
    };
    return keys.any(earlier.contains) ? 'default' : 'adhan';
  }

  PrayerService init() {
    final p = _s.prefs;
    methodKey.value = p.getString(_methodKey) ?? PrayerMethod.jafari.key;
    final raw = p.getString(_offsetsKey);
    if (raw != null) {
      try {
        offsets.assignAll(
          (jsonDecode(raw) as Map).map(
            (k, v) => MapEntry(k as String, (v as num).toInt()),
          ),
        );
      } catch (_) {}
    }
    alarmsEnabled.value = p.getBool(_alarmsKey) ?? true;
    final ap = p.getStringList(_alarmPrayersKey);
    if (ap != null) alarmPrayers.assignAll(ap);
    minutesBefore.value = p.getInt(_beforeKey) ?? 0;
    // v1.3.0: a new install starts with the bundled adhan. A saved choice
    // (same key as before) is kept, and an existing user who never chose a
    // sound keeps the phone's notification sound they had (migration).
    sound.value = soundFromPrefs(p.getString(_soundKey), p.getKeys());
    if (p.getString(_soundKey) == null && sound.value == 'default') {
      p.setString(_soundKey, 'default');
    }
    occasionReminders.value = p.getBool(_occasionKey) ?? true;
    dailyDua.value = p.getBool(_dailyDuaKey) ?? false;
    dailyDuaHour.value = p.getInt(_dailyDuaHourKey) ?? 8;
    recompute();
    everAll([_loc.lat, _loc.lng], (_) {
      recompute();
      scheduleSoon();
    });
    // Notification texts follow the UI language; dates follow the Hijri
    // adjustment.
    everAll([_s.language, _s.hijriAdjustment], (_) => scheduleSoon());
    ever(_s.language, (_) => _n?.refreshChannels());
    return this;
  }

  /// Starts the clock, lifecycle hooks and the first-run setup. Called once
  /// from main(); tests skip it.
  Future<void> start() async {
    if (_started) return;
    _started = true;
    WidgetsBinding.instance.addObserver(this);
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
    await _firstRunOrRefresh();
  }

  @override
  void onClose() {
    _ticker?.cancel();
    _debounce?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.onClose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Time, time zone or permissions may have changed while away.
      _n?.refreshPermissions();
      recompute();
      if (_loc.auto.value) _loc.detect(prompt: false);
      scheduleSoon();
    }
  }

  /// Whether the one-tap setup (location + notification permission) has
  /// been run. Until then Home shows a setup card; the app never opens a
  /// system permission dialog without the user asking for it.
  final RxBool setupDone = false.obs;

  Future<void> _firstRunOrRefresh() async {
    setupDone.value = _s.prefs.getBool(_setupKey) ?? false;
    // Follow the device location silently when permission already exists.
    if (_loc.auto.value && await _loc.hasPermission()) {
      await _loc.detect(prompt: false);
    }
    recompute();
    await reschedule();
  }

  /// One tap: ask for location and notification permission, find the
  /// location and schedule the azan alerts.
  Future<LocateResult> runSetup() async {
    await _s.prefs.setBool(_setupKey, true);
    setupDone.value = true;
    final r = await _loc.detect(prompt: true);
    if (alarmsEnabled.value) await _n?.requestNotificationPermission();
    recompute();
    await reschedule();
    return r;
  }

  void _tick() {
    final t = DateTime.now();
    now.value = t;
    final dayChanged =
        t.day != _day.day || t.month != _day.month || t.year != _day.year;
    final tzChanged = t.timeZoneOffset != _offset;
    if (dayChanged || tzChanged) {
      _day = t;
      _offset = t.timeZoneOffset;
      recompute();
      scheduleSoon();
    } else {
      _updateNext(t);
    }
  }

  /// Times for a local calendar day with the chosen method and offsets.
  Map<String, DateTime?> timesFor(DateTime day) {
    if (!_loc.hasLocation) return const {};
    return PrayerCalc.computeLocal(
      day,
      _loc.lat.value!,
      _loc.lng.value!,
      method: method,
      offsets: offsets,
    );
  }

  void recompute() {
    final t = DateTime.now();
    _day = t;
    today.assignAll(timesFor(t));
    _updateNext(t);
  }

  void _updateNext(DateTime t) {
    if (!_loc.hasLocation) {
      next.value = null;
      return;
    }
    for (final k in PrayerCalc.obligatory) {
      final at = today[k];
      if (at != null && at.isAfter(t)) {
        if (next.value?.name != k || next.value?.at != at) {
          next.value = NextPrayer(k, at);
        }
        return;
      }
    }
    final tomorrow = timesFor(t.add(const Duration(days: 1)))['Fajr'];
    if (tomorrow != null && next.value?.at != tomorrow) {
      next.value = NextPrayer('Fajr', tomorrow);
    }
  }

  // ------------------------------------------------------------ settings --

  Future<void> setMethod(String key) async {
    methodKey.value = key;
    await _s.prefs.setString(_methodKey, key);
    _changed();
  }

  Future<void> setOffset(String prayer, int minutes) async {
    offsets[prayer] = minutes.clamp(-30, 30);
    if (offsets[prayer] == 0) offsets.remove(prayer);
    await _s.prefs.setString(_offsetsKey, jsonEncode(offsets));
    _changed();
  }

  Future<void> setAlarmsEnabled(bool v) async {
    alarmsEnabled.value = v;
    await _s.prefs.setBool(_alarmsKey, v);
    if (v) await _n?.requestNotificationPermission();
    _changed();
  }

  Future<void> togglePrayerAlarm(String prayer, bool v) async {
    v ? alarmPrayers.add(prayer) : alarmPrayers.remove(prayer);
    await _s.prefs.setStringList(_alarmPrayersKey, alarmPrayers.toList());
    _changed();
  }

  Future<void> setMinutesBefore(int m) async {
    minutesBefore.value = m;
    await _s.prefs.setInt(_beforeKey, m);
    _changed();
  }

  Future<void> setSound(String s) async {
    sound.value = s;
    await _s.prefs.setString(_soundKey, s);
    _changed();
  }

  Future<void> setOccasionReminders(bool v) async {
    occasionReminders.value = v;
    await _s.prefs.setBool(_occasionKey, v);
    if (v) await _n?.requestNotificationPermission();
    _changed();
  }

  Future<void> setDailyDua(bool v) async {
    dailyDua.value = v;
    await _s.prefs.setBool(_dailyDuaKey, v);
    if (v) await _n?.requestNotificationPermission();
    _changed();
  }

  Future<void> setDailyDuaHour(int h) async {
    dailyDuaHour.value = h;
    await _s.prefs.setInt(_dailyDuaHourKey, h);
    _changed();
  }

  void _changed() {
    recompute();
    scheduleSoon();
  }

  // ---------------------------------------------------------- scheduling --

  void scheduleSoon() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 800), reschedule);
  }

  /// Everything to schedule from now on, in the current UI language.
  List<PlannedNotification> plan() {
    final t = DateTime.now();
    final out = <PlannedNotification>[];
    if (alarmsEnabled.value && _loc.hasLocation) {
      final days = [
        for (var d = 0; d < daysAhead; d++)
          timesFor(DateTime(t.year, t.month, t.day + d)),
      ];
      out.addAll(
        AlarmPlanner.prayers(
          now: t,
          days: days,
          enabled: alarmPrayers.toSet(),
          minutesBefore: minutesBefore.value,
          sound: sound.value,
          title: (p) => 'Time for @prayer prayer'.trParams({'prayer': p.tr}),
          body: (p) => '@place • @prayer'.trParams({
            'place': L10n.place(_loc.label.value),
            'prayer': p.tr,
          }),
          beforeTitle: (p, m) =>
              '@prayer in @min minutes'.trParams({'prayer': p.tr, 'min': '$m'}),
        ),
      );
    }
    if (occasionReminders.value && Get.isRegistered<CalendarService>()) {
      out.addAll(_occasions(t));
    }
    if (dailyDua.value && Get.isRegistered<DuasController>()) {
      out.addAll(_dailyDuas(t));
    }
    return out;
  }

  List<PlannedNotification> _occasions(DateTime t) {
    final cal = Get.find<CalendarService>();
    final adj = _s.hijriAdjustment.value;
    final todayH = HijriUtils.fromGregorian(t, adjustment: adj);
    final out = <PlannedNotification>[];
    var id = 6000;
    for (final e in cal.events) {
      final masumEvent =
          e.masum != null && (e.type == 'birth' || e.type == 'martyrdom');
      if (!masumEvent && e.type != 'eid') continue;
      for (final y in [todayH.hYear, todayH.hYear + 1]) {
        DateTime g;
        try {
          g = HijriCalendar()
              .hijriToGregorian(y, e.month, e.day)
              .subtract(Duration(days: adj));
        } catch (_) {
          continue;
        }
        final at = DateTime(g.year, g.month, g.day, 8);
        if (!at.isAfter(t) || at.difference(t).inDays > 60) continue;
        out.add(
          PlannedNotification(
            id: id++,
            when: at,
            title: 'Today: @event'.trParams({'event': e.title}),
            body: e.type == 'martyrdom'
                ? 'A day of mourning. Open the calendar for its a\'maal.'.tr
                : 'Open the calendar for details and recommended a\'maal.'.tr,
            channel: NotificationService.chReminders,
          ),
        );
      }
    }
    return out;
  }

  List<PlannedNotification> _dailyDuas(DateTime t) {
    final duas = Get.find<DuasController>();
    final out = <PlannedNotification>[];
    for (var d = 0; d < daysAhead; d++) {
      final day = DateTime(t.year, t.month, t.day + d, dailyDuaHour.value);
      if (!day.isAfter(t)) continue;
      final rec = DailyRecommendation.forDay(day, duas.all);
      if (rec.dua == null && rec.ziyarat == null) continue;
      out.add(
        PlannedNotification(
          id: 8000 + d,
          when: day,
          title: 'Today\'s dua & ziyarat'.tr,
          body: [
            rec.dua?.title,
            rec.ziyarat?.title,
          ].whereType<String>().join(' • '),
          channel: NotificationService.chReminders,
        ),
      );
    }
    return out;
  }

  /// Re-plans and replaces every scheduled notification. Never throws.
  Future<int> reschedule() async {
    final n = _n;
    if (n == null) return 0;
    try {
      return await n.replaceAll(plan());
    } catch (_) {
      return 0;
    }
  }
}

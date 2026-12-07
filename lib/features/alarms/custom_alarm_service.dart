import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../../core/i18n/l10n.dart';
import '../../core/services/notification_service.dart';
import '../../core/services/settings_service.dart';
import 'custom_alarm.dart';

/// The user's own alarms: stored under their own key, scheduled in their
/// own notification id range (20000+) and re-armed at every app start and
/// resume (and by the plugin's boot receiver after a restart). Has nothing
/// to do with the prayer adhan settings.
class CustomAlarmService extends GetxService with WidgetsBindingObserver {
  static const storageKey = 'custom_alarms_v1';

  final RxList<CustomAlarm> alarms = <CustomAlarm>[].obs;
  final RxInt scheduledCount = 0.obs;
  bool _started = false;
  Timer? _debounce;

  SettingsService get _s => Get.find<SettingsService>();
  NotificationService? get _n => Get.isRegistered<NotificationService>()
      ? Get.find<NotificationService>()
      : null;

  CustomAlarmService init() {
    final raw = _s.prefs.getString(storageKey);
    if (raw != null) {
      try {
        alarms.assignAll(
          (jsonDecode(raw) as List).whereType<Map<String, dynamic>>().map(
            CustomAlarm.fromJson,
          ),
        );
      } catch (_) {}
    }
    _sort();
    // Notification texts follow the UI language.
    ever(_s.language, (_) => scheduleSoon());
    return this;
  }

  /// Lifecycle hook and first scheduling; called once from main().
  Future<void> start() async {
    if (_started) return;
    _started = true;
    WidgetsBinding.instance.addObserver(this);
    await _expireOnce();
    await reschedule();
  }

  @override
  void onClose() {
    _debounce?.cancel();
    if (_started) WidgetsBinding.instance.removeObserver(this);
    super.onClose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _expireOnce().then((_) => scheduleSoon());
    }
  }

  /// A one-time alarm whose time has passed is switched off.
  Future<void> _expireOnce() async {
    final now = DateTime.now();
    var changed = false;
    for (var i = 0; i < alarms.length; i++) {
      final a = alarms[i];
      if (a.enabled &&
          a.repeat == AlarmRepeat.once &&
          a.date != null &&
          CustomAlarmPlanner.onceAt(a, now) == null) {
        alarms[i] = a.copyWith(enabled: false);
        changed = true;
      }
    }
    if (changed) await _save();
  }

  void _sort() => alarms.sort(
    (a, b) => (a.hour * 60 + a.minute).compareTo(b.hour * 60 + b.minute),
  );

  Future<void> _save() async {
    await _s.prefs.setString(
      storageKey,
      jsonEncode([for (final a in alarms) a.toJson()]),
    );
  }

  /// A new alarm with a free id (not yet saved).
  CustomAlarm draft() {
    final t = DateTime.now().add(const Duration(hours: 1));
    return CustomAlarm(
      id: CustomAlarmPlanner.nextId(alarms),
      title: '',
      hour: t.hour,
      minute: 0,
    );
  }

  /// Adds or replaces (same id) an alarm and re-arms the alarms.
  Future<void> save(CustomAlarm a) async {
    var alarm = a;
    if (alarm.repeat == AlarmRepeat.once && alarm.date == null) {
      // Pin a one-time alarm to its next occurrence.
      final at = CustomAlarmPlanner.nextDaily(
        DateTime.now(),
        alarm.hour,
        alarm.minute,
      );
      alarm = alarm.copyWith(date: DateTime(at.year, at.month, at.day));
    }
    if (alarm.repeat == AlarmRepeat.weekdays && alarm.weekdays.isEmpty) {
      alarm = alarm.copyWith(repeat: AlarmRepeat.daily);
    }
    final i = alarms.indexWhere((x) => x.id == alarm.id);
    if (i >= 0) {
      alarms[i] = alarm;
    } else {
      alarms.add(alarm);
    }
    _sort();
    await _save();
    await reschedule();
  }

  Future<void> setEnabled(int id, bool v) async {
    final i = alarms.indexWhere((x) => x.id == id);
    if (i < 0) return;
    var a = alarms[i].copyWith(enabled: v);
    if (v && a.repeat == AlarmRepeat.once) {
      // Re-enabling a passed one-time alarm sets it for the next time.
      a = a.copyWith(clearDate: true);
      final at = CustomAlarmPlanner.nextDaily(DateTime.now(), a.hour, a.minute);
      a = a.copyWith(date: DateTime(at.year, at.month, at.day));
    }
    alarms[i] = a;
    await _save();
    if (v) await _n?.requestNotificationPermission();
    await reschedule();
  }

  Future<void> delete(int id) async {
    alarms.removeWhere((x) => x.id == id);
    await _save();
    for (final nid in CustomAlarmPlanner.idsOf(id)) {
      await _n?.cancel(nid);
    }
    await reschedule();
  }

  void scheduleSoon() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 600), reschedule);
  }

  List<PlannedNotification> plan([DateTime? now]) => CustomAlarmPlanner.plan(
    alarms,
    now: now ?? DateTime.now(),
    title: (a) => a.title.trim().isEmpty ? 'Alarm'.tr : a.title.trim(),
    body: (a) => L10n.time(DateTime(2000, 1, 1, a.hour, a.minute)),
  );

  /// Cancels this range's pending alarms and schedules the enabled ones.
  Future<int> reschedule() async {
    final n = _n;
    if (n == null) return 0;
    try {
      return await n.replaceRange(
        NotificationService.customIdBase,
        NotificationService.customIdEnd,
        plan(),
        count: scheduledCount,
      );
    } catch (_) {
      return 0;
    }
  }
}

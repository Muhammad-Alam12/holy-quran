import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

enum NotificationRepeat { none, daily, weekly }

/// A sound an alert can play. [rawName] is the Android res/raw resource,
/// used both by the notification channel and (v1.3.1) by the in-app
/// preview.
class AlarmSound {
  const AlarmSound(this.key, this.label, {this.rawName, this.system});
  final String key;

  /// English label (translated with .tr where shown).
  final String label;
  final String? rawName;

  /// 'notification' | 'alarm' | 'silent' for the phone's own sounds.
  final String? system;

  bool get bundled => rawName != null;
  bool get playSound => system != 'silent';

  AndroidNotificationSound? get androidSound => rawName != null
      ? RawResourceAndroidNotificationSound(rawName)
      : (system == 'alarm'
            ? const UriAndroidNotificationSound(
                'content://settings/system/alarm_alert',
              )
            : null);

  AudioAttributesUsage get usage => (bundled || system == 'alarm')
      ? AudioAttributesUsage.alarm
      : AudioAttributesUsage.notification;
}

class AlarmSounds {
  AlarmSounds._();

  static const all = [
    AlarmSound('adhan', 'Adhan (full)', rawName: 'adhan_sobhdel'),
    AlarmSound('adhan_short', 'Adhan (short)', rawName: 'adhan_sobhdel_short'),
    AlarmSound('default', 'Notification sound', system: 'notification'),
    AlarmSound('alarm', 'Alarm sound', system: 'alarm'),
    AlarmSound('silent', 'Vibrate only', system: 'silent'),
  ];

  static List<String> get keys => [for (final s in all) s.key];

  static AlarmSound byKey(String key) =>
      all.firstWhere((s) => s.key == key, orElse: () => all[2]);
}

/// One Android notification channel.
class ChannelSpec {
  const ChannelSpec(
    this.id,
    this.name,
    this.sound, {
    this.description,
    this.importance = Importance.max,
    this.nameParams = const {},
  });
  final String id;
  final String name;
  final String? description;
  final AlarmSound sound;
  final Importance importance;
  final Map<String, String> nameParams;

  /// Channel name in the UI language (parameters are English labels).
  String get localizedName =>
      name.trParams({for (final e in nameParams.entries) e.key: e.value.tr});
}

/// One notification to schedule at a local time.
class PlannedNotification {
  const PlannedNotification({
    required this.id,
    required this.when,
    required this.title,
    required this.body,
    required this.channel,
    this.repeat = NotificationRepeat.none,
  });

  final int id;
  final DateTime when;
  final String title;
  final String body;

  /// One of [NotificationService] channel ids.
  final String channel;

  /// Repeats at the same (UTC) time every day / every week. Re-planned
  /// at each app start so a change of the device time zone is followed.
  final NotificationRepeat repeat;

  @override
  String toString() => 'PlannedNotification($id, $when, $title, $channel)';
}

/// Thin wrapper around flutter_local_notifications. Every platform call is
/// guarded: a denied permission or a missing plugin (tests, unsupported
/// platform) never throws to the caller.
class NotificationService extends GetxService {
  NotificationService({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;

  static const chPrayerDefault = 'prayer_default_v1';
  static const chPrayerAlarm = 'prayer_alarm_v1';
  static const chPrayerSilent = 'prayer_silent_v1';
  static const chPrayerBefore = 'prayer_before_v1';
  static const chReminders = 'reminders_v1';

  /// v1.3.0: the bundled Shia adhan (full and short) as the prayer sound.
  static const chPrayerAdhan = 'prayer_adhan_v1';
  static const chPrayerAdhanShort = 'prayer_adhan_short_v1';

  /// Custom alarms have their own channels (one per sound), so the user can
  /// tune them in Android settings apart from the prayer alerts.
  static String customChannel(String sound) =>
      'custom_${AlarmSounds.byKey(sound).key}_v1';

  /// Sound choices for prayer alarms. 'adhan' / 'adhan_short' play the
  /// bundled adhan (Hossein Sobhdel, CC BY-SA 4.0, see SOURCES.md); the
  /// others use the phone's own sounds.
  static List<String> get sounds => AlarmSounds.keys;

  static String channelForSound(String sound) => switch (sound) {
    'adhan' => chPrayerAdhan,
    'adhan_short' => chPrayerAdhanShort,
    'alarm' => chPrayerAlarm,
    'silent' => chPrayerSilent,
    _ => chPrayerDefault,
  };

  /// Notification ids at or above this belong to custom alarms; prayer
  /// alerts and reminders stay below it.
  static const customIdBase = 20000;
  static const customIdEnd = 30000;

  final RxBool ready = false.obs;
  final RxBool notificationsAllowed = false.obs;
  final RxBool exactAllowed = false.obs;
  final RxInt scheduledCount = 0.obs;
  final RxnString lastError = RxnString();

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  static bool _tzLoaded = false;

  /// Loads the time-zone database once, before the first schedule.
  static void _ensureTimeZones() {
    if (_tzLoaded) return;
    _tzLoaded = true;
    try {
      tzdata.initializeTimeZones();
      tz.setLocalLocation(tz.UTC);
    } catch (_) {}
  }

  bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<NotificationService> init() async {
    try {
      // Scheduled instants are absolute (TZDateTime.from keeps the moment),
      // so UTC is a safe base location whatever the device zone is. UTC is
      // built in; the full time-zone database is loaded only when
      // something is scheduled (v1.3.1: no longer on the start-up path).
      tz.setLocalLocation(tz.UTC);
      final ok = await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@drawable/ic_stat_notify'),
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
      );
      ready.value = ok ?? false;
      await refreshPermissions();
    } catch (e) {
      lastError.value = '$e';
      ready.value = false;
    }
    return this;
  }

  /// Re-reads whether notifications and exact alarms are allowed.
  Future<void> refreshPermissions() async {
    if (!ready.value) return;
    try {
      if (_isAndroid) {
        notificationsAllowed.value =
            await _android?.areNotificationsEnabled() ?? false;
        exactAllowed.value =
            await _android?.canScheduleExactNotifications() ?? false;
      } else {
        notificationsAllowed.value = true;
        exactAllowed.value = true;
      }
    } catch (e) {
      lastError.value = '$e';
    }
  }

  /// Asks for the notification permission (Android 13+ / iOS).
  Future<bool> requestNotificationPermission() async {
    if (!ready.value) return false;
    try {
      if (_isAndroid) {
        await _android?.requestNotificationsPermission();
      } else {
        await _plugin
            .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin
            >()
            ?.requestPermissions(alert: true, sound: true, badge: true);
      }
    } catch (e) {
      lastError.value = '$e';
    }
    await refreshPermissions();
    return notificationsAllowed.value;
  }

  /// Opens the system "Alarms & reminders" screen (Android 12+).
  Future<bool> requestExactAlarmPermission() async {
    if (!ready.value || !_isAndroid) return exactAllowed.value;
    try {
      await _android?.requestExactAlarmsPermission();
    } catch (e) {
      lastError.value = '$e';
    }
    await refreshPermissions();
    return exactAllowed.value;
  }

  /// Re-creates the channels so their names follow the UI language
  /// (Android updates the name and description of an existing channel).
  Future<void> refreshChannels() async {
    if (!ready.value) return;
    try {
      await _ensureChannels();
    } catch (_) {}
  }

  Future<void> _ensureChannels() async {
    final a = _android;
    if (a == null) return;
    for (final c in channelSpecs()) {
      await a.createNotificationChannel(
        AndroidNotificationChannel(
          c.id,
          c.localizedName,
          description: c.description?.tr,
          importance: c.importance,
          playSound: c.sound.playSound,
          sound: c.sound.androidSound,
          audioAttributesUsage: c.sound.usage,
        ),
      );
    }
  }

  /// Every notification channel the app uses.
  static List<ChannelSpec> channelSpecs() => [
    ChannelSpec(
      chPrayerAdhan,
      'Prayer time (adhan)',
      AlarmSounds.byKey('adhan'),
      description: 'Alerts at each prayer time',
    ),
    ChannelSpec(
      chPrayerAdhanShort,
      'Prayer time (short adhan)',
      AlarmSounds.byKey('adhan_short'),
      description: 'Alerts at each prayer time',
    ),
    ChannelSpec(
      chPrayerDefault,
      'Prayer time (notification sound)',
      AlarmSounds.byKey('default'),
      description: 'Alerts at each prayer time',
    ),
    ChannelSpec(
      chPrayerAlarm,
      'Prayer time (alarm sound)',
      AlarmSounds.byKey('alarm'),
      description: 'Alerts at each prayer time',
    ),
    ChannelSpec(
      chPrayerSilent,
      'Prayer time (vibrate only)',
      AlarmSounds.byKey('silent'),
      description: 'Alerts at each prayer time',
      importance: Importance.high,
    ),
    ChannelSpec(
      chPrayerBefore,
      'Before prayer reminder',
      AlarmSounds.byKey('default'),
      importance: Importance.high,
    ),
    ChannelSpec(
      chReminders,
      'Occasions and daily dua',
      AlarmSounds.byKey('default'),
      importance: Importance.defaultImportance,
    ),
    for (final k in AlarmSounds.keys)
      ChannelSpec(
        customChannel(k),
        'My alarms (@sound)',
        AlarmSounds.byKey(k),
        description: 'Alarms you set yourself',
        nameParams: {'sound': AlarmSounds.byKey(k).label},
        importance: k == 'silent' ? Importance.high : Importance.max,
      ),
  ];

  static ChannelSpec specFor(String channel) => channelSpecs().firstWhere(
    (c) => c.id == channel,
    orElse: () => channelSpecs().firstWhere((c) => c.id == chPrayerDefault),
  );

  NotificationDetails _details(String channel) {
    final c = specFor(channel);
    final alarmLike = c.sound.usage == AudioAttributesUsage.alarm;
    final android = AndroidNotificationDetails(
      c.id,
      c.localizedName,
      importance: c.importance,
      priority: c.importance == Importance.max
          ? Priority.max
          : (c.importance == Importance.high
                ? Priority.high
                : Priority.defaultPriority),
      category: channel == chReminders
          ? null
          : (alarmLike
                ? AndroidNotificationCategory.alarm
                : AndroidNotificationCategory.reminder),
      playSound: c.sound.playSound,
      sound: c.sound.androidSound,
      audioAttributesUsage: c.sound.usage,
      visibility: channel == chReminders ? null : NotificationVisibility.public,
      styleInformation: channel == chReminders
          ? const BigTextStyleInformation('')
          : null,
    );
    return NotificationDetails(
      android: android,
      iOS: DarwinNotificationDetails(presentSound: c.sound.playSound),
    );
  }

  /// Replaces every pending prayer alert and reminder (ids below
  /// [customIdBase]) with [items]. Custom alarms are left alone. Returns
  /// how many were scheduled. Never throws.
  Future<int> replaceAll(List<PlannedNotification> items) =>
      replaceRange(0, customIdBase, items, count: scheduledCount);

  /// Cancels the pending notifications whose id is in [from, to) and
  /// schedules [items] (cancel-before-schedule, so an id is never doubled).
  /// Items may repeat daily or weekly ([PlannedNotification.repeat]).
  Future<int> replaceRange(
    int from,
    int to,
    List<PlannedNotification> items, {
    RxInt? count,
  }) async {
    if (!ready.value) return 0;
    var n = 0;
    try {
      await refreshPermissions();
      final pending = await _plugin.pendingNotificationRequests();
      for (final p in pending) {
        if (p.id >= from && p.id < to) await _plugin.cancel(id: p.id);
      }
      if (!notificationsAllowed.value) {
        count?.value = 0;
        return 0;
      }
      await _ensureChannels();
      _ensureTimeZones();
      final mode = exactAllowed.value
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle;
      final now = DateTime.now();
      for (final p in items) {
        if (p.id < from || p.id >= to) continue;
        if (!p.when.isAfter(now)) continue;
        try {
          await _plugin.zonedSchedule(
            id: p.id,
            scheduledDate: tz.TZDateTime.from(p.when, tz.local),
            notificationDetails: _details(p.channel),
            androidScheduleMode: mode,
            title: p.title,
            body: p.body,
            matchDateTimeComponents: switch (p.repeat) {
              NotificationRepeat.daily => DateTimeComponents.time,
              NotificationRepeat.weekly => DateTimeComponents.dayOfWeekAndTime,
              NotificationRepeat.none => null,
            },
          );
          n++;
        } catch (e) {
          lastError.value = '$e';
        }
      }
    } catch (e) {
      lastError.value = '$e';
    }
    count?.value = n;
    return n;
  }

  /// Cancels one shown or pending notification (e.g. stops a preview).
  Future<void> cancel(int id) async {
    if (!ready.value) return;
    try {
      await _plugin.cancel(id: id);
    } catch (e) {
      lastError.value = '$e';
    }
  }

  /// Shows a notification now (used by "Test alarm").
  Future<void> showNow(
    String title,
    String body,
    String channel, {
    int id = 999999,
  }) async {
    if (!ready.value) return;
    try {
      await _ensureChannels();
      await _plugin.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: _details(channel),
      );
    } catch (e) {
      lastError.value = '$e';
    }
  }
}

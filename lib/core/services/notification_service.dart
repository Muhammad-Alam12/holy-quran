import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// One notification to schedule at a local time.
class PlannedNotification {
  const PlannedNotification({
    required this.id,
    required this.when,
    required this.title,
    required this.body,
    required this.channel,
  });

  final int id;
  final DateTime when;
  final String title;
  final String body;

  /// One of [NotificationService] channel ids.
  final String channel;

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

  /// Sound choices for prayer alarms (system sounds only; no azan audio is
  /// bundled because no clearly licensed recording was available).
  static const sounds = ['default', 'alarm', 'silent'];

  static String channelForSound(String sound) => switch (sound) {
    'alarm' => chPrayerAlarm,
    'silent' => chPrayerSilent,
    _ => chPrayerDefault,
  };

  final RxBool ready = false.obs;
  final RxBool notificationsAllowed = false.obs;
  final RxBool exactAllowed = false.obs;
  final RxInt scheduledCount = 0.obs;
  final RxnString lastError = RxnString();

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<NotificationService> init() async {
    try {
      tzdata.initializeTimeZones();
      // Scheduled instants are absolute (TZDateTime.from keeps the moment),
      // so UTC is a safe base location whatever the device zone is.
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
    await a.createNotificationChannel(
      AndroidNotificationChannel(
        chPrayerDefault,
        'Prayer time (notification sound)'.tr,
        description: 'Alerts at each prayer time'.tr,
        importance: Importance.max,
      ),
    );
    await a.createNotificationChannel(
      AndroidNotificationChannel(
        chPrayerAlarm,
        'Prayer time (alarm sound)'.tr,
        description: 'Alerts at each prayer time'.tr,
        importance: Importance.max,
        sound: const UriAndroidNotificationSound(
          'content://settings/system/alarm_alert',
        ),
        audioAttributesUsage: AudioAttributesUsage.alarm,
      ),
    );
    await a.createNotificationChannel(
      AndroidNotificationChannel(
        chPrayerSilent,
        'Prayer time (vibrate only)'.tr,
        description: 'Alerts at each prayer time'.tr,
        importance: Importance.high,
        playSound: false,
      ),
    );
    await a.createNotificationChannel(
      AndroidNotificationChannel(
        chPrayerBefore,
        'Before prayer reminder'.tr,
        importance: Importance.high,
      ),
    );
    await a.createNotificationChannel(
      AndroidNotificationChannel(
        chReminders,
        'Occasions and daily dua'.tr,
        importance: Importance.defaultImportance,
      ),
    );
  }

  NotificationDetails _details(String channel) {
    final android = switch (channel) {
      chPrayerAlarm => AndroidNotificationDetails(
        chPrayerAlarm,
        'Prayer time (alarm sound)'.tr,
        importance: Importance.max,
        priority: Priority.max,
        category: AndroidNotificationCategory.alarm,
        sound: const UriAndroidNotificationSound(
          'content://settings/system/alarm_alert',
        ),
        audioAttributesUsage: AudioAttributesUsage.alarm,
        visibility: NotificationVisibility.public,
      ),
      chPrayerSilent => AndroidNotificationDetails(
        chPrayerSilent,
        'Prayer time (vibrate only)'.tr,
        importance: Importance.high,
        priority: Priority.high,
        playSound: false,
        visibility: NotificationVisibility.public,
      ),
      chPrayerBefore => AndroidNotificationDetails(
        chPrayerBefore,
        'Before prayer reminder'.tr,
        importance: Importance.high,
        priority: Priority.high,
      ),
      chReminders => AndroidNotificationDetails(
        chReminders,
        'Occasions and daily dua'.tr,
        styleInformation: const BigTextStyleInformation(''),
      ),
      _ => AndroidNotificationDetails(
        chPrayerDefault,
        'Prayer time (notification sound)'.tr,
        importance: Importance.max,
        priority: Priority.max,
        category: AndroidNotificationCategory.reminder,
        visibility: NotificationVisibility.public,
      ),
    };
    return NotificationDetails(
      android: android,
      iOS: DarwinNotificationDetails(presentSound: channel != chPrayerSilent),
    );
  }

  /// Replaces every pending notification with [items]. Returns how many
  /// were scheduled. Never throws.
  Future<int> replaceAll(List<PlannedNotification> items) async {
    if (!ready.value) return 0;
    var n = 0;
    try {
      await refreshPermissions();
      await _plugin.cancelAllPendingNotifications();
      if (!notificationsAllowed.value) {
        scheduledCount.value = 0;
        return 0;
      }
      await _ensureChannels();
      final mode = exactAllowed.value
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle;
      final now = DateTime.now();
      for (final p in items) {
        if (!p.when.isAfter(now)) continue;
        try {
          await _plugin.zonedSchedule(
            id: p.id,
            scheduledDate: tz.TZDateTime.from(p.when, tz.local),
            notificationDetails: _details(p.channel),
            androidScheduleMode: mode,
            title: p.title,
            body: p.body,
          );
          n++;
        } catch (e) {
          lastError.value = '$e';
        }
      }
    } catch (e) {
      lastError.value = '$e';
    }
    scheduledCount.value = n;
    return n;
  }

  /// Shows a notification now (used by "Test alarm").
  Future<void> showNow(String title, String body, String channel) async {
    if (!ready.value) return;
    try {
      await _ensureChannels();
      await _plugin.show(
        id: 999999,
        title: title,
        body: body,
        notificationDetails: _details(channel),
      );
    } catch (e) {
      lastError.value = '$e';
    }
  }
}

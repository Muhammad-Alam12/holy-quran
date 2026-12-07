import '../../core/services/notification_service.dart';

/// How a custom alarm repeats.
enum AlarmRepeat { once, daily, weekdays }

/// An alarm the user sets (a time of day, a title and a sound). Fully
/// independent of the prayer adhan settings: own storage key, own
/// notification id range and own channels.
class CustomAlarm {
  const CustomAlarm({
    required this.id,
    required this.title,
    required this.hour,
    required this.minute,
    this.repeat = AlarmRepeat.daily,
    this.weekdays = const {},
    this.enabled = true,
    this.sound = 'adhan_short',
    this.date,
  });

  /// Stable number 1..[CustomAlarmPlanner.maxAlarms]; the notification ids
  /// of this alarm are computed from it.
  final int id;
  final String title;
  final int hour;
  final int minute;
  final AlarmRepeat repeat;

  /// ISO weekdays (DateTime.monday = 1 … DateTime.sunday = 7), used when
  /// [repeat] is [AlarmRepeat.weekdays].
  final Set<int> weekdays;
  final bool enabled;

  /// One of [AlarmSounds.keys].
  final String sound;

  /// For [AlarmRepeat.once]: the day it rings (null = next occurrence of
  /// the time from when it was saved).
  final DateTime? date;

  CustomAlarm copyWith({
    String? title,
    int? hour,
    int? minute,
    AlarmRepeat? repeat,
    Set<int>? weekdays,
    bool? enabled,
    String? sound,
    DateTime? date,
    bool clearDate = false,
  }) => CustomAlarm(
    id: id,
    title: title ?? this.title,
    hour: hour ?? this.hour,
    minute: minute ?? this.minute,
    repeat: repeat ?? this.repeat,
    weekdays: weekdays ?? this.weekdays,
    enabled: enabled ?? this.enabled,
    sound: sound ?? this.sound,
    date: clearDate ? null : (date ?? this.date),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'hour': hour,
    'minute': minute,
    'repeat': repeat.name,
    'weekdays': (weekdays.toList()..sort()),
    'enabled': enabled,
    'sound': sound,
    if (date != null)
      'date':
          '${date!.year.toString().padLeft(4, '0')}-'
          '${date!.month.toString().padLeft(2, '0')}-'
          '${date!.day.toString().padLeft(2, '0')}',
  };

  factory CustomAlarm.fromJson(Map<String, dynamic> j) {
    DateTime? date;
    final d = j['date'];
    if (d is String) date = DateTime.tryParse(d);
    final repeat = AlarmRepeat.values.firstWhere(
      (r) => r.name == j['repeat'],
      orElse: () => AlarmRepeat.daily,
    );
    final sound = (j['sound'] as String?) ?? 'adhan_short';
    return CustomAlarm(
      id: (j['id'] as num).toInt(),
      title: (j['title'] as String?) ?? '',
      hour: ((j['hour'] as num?)?.toInt() ?? 0).clamp(0, 23),
      minute: ((j['minute'] as num?)?.toInt() ?? 0).clamp(0, 59),
      repeat: repeat,
      weekdays: {
        for (final w in (j['weekdays'] as List? ?? const []))
          if (w is num && w >= 1 && w <= 7) w.toInt(),
      },
      enabled: (j['enabled'] as bool?) ?? true,
      sound: AlarmSounds.keys.contains(sound) ? sound : 'default',
      date: date,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is CustomAlarm &&
      other.id == id &&
      other.title == title &&
      other.hour == hour &&
      other.minute == minute &&
      other.repeat == repeat &&
      other.enabled == enabled &&
      other.sound == sound &&
      other.date == date &&
      other.weekdays.length == weekdays.length &&
      other.weekdays.containsAll(weekdays);

  @override
  int get hashCode => Object.hash(id, title, hour, minute, repeat, enabled);
}

/// Pure planning of custom alarms (no plugins, unit tested).
class CustomAlarmPlanner {
  CustomAlarmPlanner._();

  static const maxAlarms = 999;

  /// Notification id of [alarm] for one weekday (1..7), or slot 0 for a
  /// once / daily alarm. Ids: 20000 + alarm.id * 10 + slot, all inside
  /// [NotificationService.customIdBase, NotificationService.customIdEnd).
  static int notificationId(int alarmId, [int slot = 0]) {
    assert(alarmId >= 1 && alarmId <= maxAlarms);
    assert(slot >= 0 && slot <= 7);
    return NotificationService.customIdBase + alarmId * 10 + slot;
  }

  /// Every notification id an alarm may use (to cancel it).
  static List<int> idsOf(int alarmId) => [
    for (var s = 0; s <= 7; s++) notificationId(alarmId, s),
  ];

  /// The next time ≥ [from] at hour:minute on [weekday] (1..7), local.
  static DateTime nextOn(DateTime from, int hour, int minute, int weekday) {
    var d = DateTime(from.year, from.month, from.day, hour, minute);
    final add = (weekday - d.weekday) % 7;
    d = DateTime(d.year, d.month, d.day + add, hour, minute);
    if (!d.isAfter(from)) {
      d = DateTime(d.year, d.month, d.day + 7, hour, minute);
    }
    return d;
  }

  /// The next time after [from] at hour:minute, local.
  static DateTime nextDaily(DateTime from, int hour, int minute) {
    var d = DateTime(from.year, from.month, from.day, hour, minute);
    if (!d.isAfter(from)) {
      d = DateTime(from.year, from.month, from.day + 1, hour, minute);
    }
    return d;
  }

  /// When a once-alarm rings: its date at hour:minute, or (no date) the
  /// next such time after [from]. Null when it is in the past.
  static DateTime? onceAt(CustomAlarm a, DateTime from) {
    final at = a.date == null
        ? nextDaily(from, a.hour, a.minute)
        : DateTime(a.date!.year, a.date!.month, a.date!.day, a.hour, a.minute);
    return at.isAfter(from) ? at : null;
  }

  static List<PlannedNotification> plan(
    List<CustomAlarm> alarms, {
    required DateTime now,
    required String Function(CustomAlarm a) title,
    required String Function(CustomAlarm a) body,
  }) {
    final out = <PlannedNotification>[];
    for (final a in alarms) {
      if (!a.enabled || a.id < 1 || a.id > maxAlarms) continue;
      final ch = NotificationService.customChannel(a.sound);
      switch (a.repeat) {
        case AlarmRepeat.once:
          final at = onceAt(a, now);
          if (at != null) {
            out.add(
              PlannedNotification(
                id: notificationId(a.id),
                when: at,
                title: title(a),
                body: body(a),
                channel: ch,
              ),
            );
          }
        case AlarmRepeat.daily:
          out.add(
            PlannedNotification(
              id: notificationId(a.id),
              when: nextDaily(now, a.hour, a.minute),
              title: title(a),
              body: body(a),
              channel: ch,
              repeat: NotificationRepeat.daily,
            ),
          );
        case AlarmRepeat.weekdays:
          final days = a.weekdays.toList()..sort();
          for (final w in days) {
            out.add(
              PlannedNotification(
                id: notificationId(a.id, w),
                when: nextOn(now, a.hour, a.minute, w),
                title: title(a),
                body: body(a),
                channel: ch,
                repeat: NotificationRepeat.weekly,
              ),
            );
          }
      }
    }
    return out;
  }

  /// Smallest free alarm id.
  static int nextId(Iterable<CustomAlarm> alarms) {
    final used = {for (final a in alarms) a.id};
    for (var i = 1; i <= maxAlarms; i++) {
      if (!used.contains(i)) return i;
    }
    throw StateError('too many alarms');
  }
}

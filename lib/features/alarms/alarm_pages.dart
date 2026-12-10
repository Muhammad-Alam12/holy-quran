import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/routes/app_routes.dart';
import '../../core/i18n/l10n.dart';
import '../../core/services/notification_service.dart';
import '../../core/services/sound_preview.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/ui_kit.dart';
import 'custom_alarm.dart';
import 'custom_alarm_service.dart';
import '../../core/services/ads_service.dart';

/// The shared alarm service (created on first use, e.g. in tests).
CustomAlarmService customAlarms() => Get.isRegistered<CustomAlarmService>()
    ? Get.find<CustomAlarmService>()
    : Get.put(CustomAlarmService().init(), permanent: true);

/// Short weekday names, Monday first (ISO 1..7).
List<String> weekdayShort() => [
  'Mon'.tr,
  'Tue'.tr,
  'Wed'.tr,
  'Thu'.tr,
  'Fri'.tr,
  'Sat'.tr,
  'Sun'.tr,
];

/// "Every day", "Once", or "Mon, Wed, Fri".
String repeatLabel(CustomAlarm a) {
  switch (a.repeat) {
    case AlarmRepeat.once:
      return 'Once'.tr;
    case AlarmRepeat.daily:
      return 'Every day'.tr;
    case AlarmRepeat.weekdays:
      final days = a.weekdays.toList()..sort();
      if (days.length == 7) return 'Every day'.tr;
      final names = weekdayShort();
      return days.map((d) => names[d - 1]).join(L10n.isUrdu ? '، ' : ', ');
  }
}

String _time(CustomAlarm a) =>
    L10n.time(DateTime(2000, 1, 1, a.hour, a.minute));

/// List of the user's alarms: time, title, repeat, sound, on/off switch.
class CustomAlarmsPage extends StatelessWidget {
  const CustomAlarmsPage({super.key});

  /// v1.7.0: opens the new alarm first; the configured interstitial may
  /// follow without blocking it.
  static void _add() {
    Get.toNamed(AppRoutes.alarmEdit);
    adsService()?.onAction(AdActions.addAlarm);
  }

  @override
  Widget build(BuildContext context) {
    final svc = customAlarms();
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text('My alarms'.tr)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _add,
        icon: const Icon(Icons.add_alarm_rounded),
        label: Text('Add alarm'.tr),
      ),
      body: Obx(() {
        if (svc.alarms.isEmpty) {
          return EmptyState(
            icon: Icons.alarm_rounded,
            message: 'No alarms yet. Set an alarm for tahajjud, a dua or anything else. It is separate from the prayer adhan alerts.'
                .tr,
            actionLabel: 'Add alarm'.tr,
            onAction: _add,
          );
        }
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(4, 4, 4, 8),
              child: Text(
                'Separate from the prayer adhan alerts.'.tr,
                style: theme.textTheme.bodySmall,
              ),
            ),
            for (var i = 0; i < svc.alarms.length; i++)
              FadeSlideIn(
                index: i,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _AlarmCard(alarm: svc.alarms[i]),
                ),
              ),
          ],
        );
      }),
    );
  }
}

class _AlarmCard extends StatelessWidget {
  const _AlarmCard({required this.alarm});
  final CustomAlarm alarm;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final on = alarm.enabled;
    final faded = theme.colorScheme.onSurface.withValues(alpha: 0.45);
    return PremiumCard(
      padding: EdgeInsets.zero,
      onTap: () => Get.toNamed(AppRoutes.alarmEdit, arguments: alarm),
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 8, 12),
        child: Row(
          children: [
            IconBadge(
              on ? Icons.alarm_on_rounded : Icons.alarm_off_rounded,
              color: on ? AppColors.accent : faded,
              size: 44,
              iconSize: 24,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Directionality(
                    textDirection: TextDirection.ltr,
                    child: Text(
                      _time(alarm),
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: on ? null : faded,
                      ),
                    ),
                  ),
                  Text(
                    alarm.title.trim().isEmpty ? 'Alarm'.tr : alarm.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: on ? null : faded,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${repeatLabel(alarm)} • ${AlarmSounds.byKey(alarm.sound).label.tr}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            Switch(
              value: on,
              onChanged: (v) => customAlarms().setEnabled(alarm.id, v),
            ),
          ],
        ),
      ),
    );
  }
}

/// Create / edit one alarm: title, time, repeat, sound (with preview),
/// on/off, delete.
class CustomAlarmEditorPage extends StatefulWidget {
  const CustomAlarmEditorPage({super.key});

  @override
  State<CustomAlarmEditorPage> createState() => _CustomAlarmEditorPageState();
}

class _CustomAlarmEditorPageState extends State<CustomAlarmEditorPage> {
  late CustomAlarm _a;
  late final bool _isNew;
  late final TextEditingController _title;

  @override
  void initState() {
    super.initState();
    final arg = Get.arguments;
    _isNew = arg is! CustomAlarm;
    _a = arg is CustomAlarm ? arg : customAlarms().draft();
    _title = TextEditingController(text: _a.title);
  }

  @override
  void dispose() {
    _title.dispose();
    SoundPreview.to.stop();
    super.dispose();
  }

  Future<void> _pickTime() async {
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: _a.hour, minute: _a.minute),
    );
    if (t != null) {
      setState(
        () => _a = _a.copyWith(hour: t.hour, minute: t.minute, clearDate: true),
      );
    }
  }

  bool _saving = false;

  Future<void> _save() async {
    // v1.7.0: one tap saves once, even when tapped twice.
    if (_saving) return;
    _saving = true;
    try {
      await SoundPreview.to.stop();
      // Saved and scheduled first; an ad can never block or undo it.
      await customAlarms().save(
        _a.copyWith(title: _title.text.trim(), clearDate: true),
      );
    } finally {
      _saving = false;
    }
    Get.back();
    adsService()?.onAction(AdActions.saveAlarm, closing: 'alarm_edit');
  }

  Future<void> _delete() async {
    final ok = await Get.dialog<bool>(
      AlertDialog(
        title: Text('Delete this alarm?'.tr),
        content: Text('This cannot be undone.'.tr),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: Text('Cancel'.tr),
          ),
          FilledButton(
            onPressed: () => Get.back(result: true),
            child: Text('Delete'.tr),
          ),
        ],
      ),
    );
    if (ok == true) {
      await customAlarms().delete(_a.id);
      Get.back();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final names = weekdayShort();
    return Scaffold(
      appBar: AppBar(
        title: Text(_isNew ? 'New alarm'.tr : 'Edit alarm'.tr),
        actions: [
          if (!_isNew)
            IconButton(
              tooltip: 'Delete'.tr,
              icon: const Icon(Icons.delete_outline_rounded),
              onPressed: _delete,
            ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton.icon(
            onPressed: _save,
            icon: const Icon(Icons.check_rounded),
            label: Text('Save'.tr),
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          const SizedBox(height: 12),
          HeroPanel(
            child: InkWell(
              onTap: _pickTime,
              borderRadius: BorderRadius.circular(20),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 18),
                child: Column(
                  children: [
                    Directionality(
                      textDirection: TextDirection.ltr,
                      child: Text(
                        _time(_a),
                        style: theme.textTheme.displaySmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Tap to change the time'.tr,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          SectionCard(
            title: 'Alarm title'.tr,
            icon: Icons.edit_note_rounded,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            children: [
              TextField(
                controller: _title,
                maxLength: 60,
                textInputAction: TextInputAction.done,
                decoration: InputDecoration(hintText: 'e.g. Tahajjud'.tr),
              ),
            ],
          ),
          SectionCard(
            title: 'Repeat'.tr,
            icon: Icons.repeat_rounded,
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
            children: [
              SegmentedButton<AlarmRepeat>(
                // The check mark made "Every day" wrap on 360 dp phones.
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(
                    value: AlarmRepeat.once,
                    label: Text('Once'.tr),
                  ),
                  ButtonSegment(
                    value: AlarmRepeat.daily,
                    label: Text('Every day'.tr),
                  ),
                  ButtonSegment(
                    value: AlarmRepeat.weekdays,
                    label: Text('Days'.tr),
                  ),
                ],
                selected: {_a.repeat},
                onSelectionChanged: (s) => setState(() {
                  _a = _a.copyWith(repeat: s.first, clearDate: true);
                  if (s.first == AlarmRepeat.weekdays && _a.weekdays.isEmpty) {
                    _a = _a.copyWith(weekdays: {DateTime.now().weekday});
                  }
                }),
              ),
              if (_a.repeat == AlarmRepeat.weekdays) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (var d = 1; d <= 7; d++)
                      FilterChip(
                        label: Text(names[d - 1]),
                        selected: _a.weekdays.contains(d),
                        onSelected: (v) => setState(() {
                          final w = {..._a.weekdays};
                          v ? w.add(d) : w.remove(d);
                          _a = _a.copyWith(weekdays: w);
                        }),
                      ),
                  ],
                ),
              ],
            ],
          ),
          SectionCard(
            title: 'Sound'.tr,
            icon: Icons.music_note_rounded,
            children: [
              SoundChoiceList(
                selected: _a.sound,
                onChanged: (k) => setState(() => _a = _a.copyWith(sound: k)),
              ),
            ],
          ),
          SectionCard(
            title: 'Alarm'.tr,
            icon: Icons.alarm_rounded,
            children: [
              SwitchListTile(
                title: Text('Alarm on'.tr),
                value: _a.enabled,
                onChanged: (v) => setState(() => _a = _a.copyWith(enabled: v)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Alarms ring even when the app is closed. Android may delay them if exact alarms are not allowed (see Notifications in Settings).'
                .tr,
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

/// Radio list of the alert sounds with a play / stop preview button each.
class SoundChoiceList extends StatelessWidget {
  const SoundChoiceList({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  final String selected;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final preview = SoundPreview.to;
    return RadioGroup<String>(
      groupValue: selected,
      onChanged: (v) => onChanged(v!),
      child: Obx(
        () => Column(
          children: [
            for (final s in AlarmSounds.all)
              RadioListTile<String>(
                value: s.key,
                title: Text(s.label.tr),
                subtitle: s.bundled ? Text(adhanCredit()) : null,
                secondary: s.system == 'silent'
                    ? null
                    : IconButton(
                        tooltip: preview.playing.value == s.key
                            ? 'Stop'.tr
                            : 'Preview'.tr,
                        icon: Icon(
                          preview.playing.value == s.key
                              ? Icons.stop_circle_outlined
                              : Icons.play_circle_outline_rounded,
                        ),
                        onPressed: () => preview.toggle(s.key),
                      ),
              ),
          ],
        ),
      ),
    );
  }
}

/// One-line credit of the bundled adhan recording.
String adhanCredit() => 'Hossein Sobhdel • CC BY-SA 4.0'.tr;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../core/services/settings_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_fonts.dart';
import '../../core/widgets/ui_kit.dart';
import 'tasbeeh_controller.dart';
import '../../core/services/ads_service.dart';

TasbeehController _controller() => Get.isRegistered<TasbeehController>()
    ? Get.find<TasbeehController>()
    : Get.put(TasbeehController(), permanent: true);

String _targetLabel(int t) => t == 0 ? '∞' : '$t';

/// Digital tasbeeh: presets, auto-advancing Tasbih of Fatima (a), custom
/// dhikr, undo, history and a distraction-free mode.
class TasbeehPage extends StatelessWidget {
  const TasbeehPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = _controller();
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text('Tasbeeh'.tr),
        actions: [
          IconButton(
            tooltip: 'History'.tr,
            icon: const Icon(Icons.insights_rounded),
            onPressed: () => _showHistory(context, c),
          ),
          IconButton(
            tooltip: 'Focus mode'.tr,
            icon: const Icon(Icons.fullscreen_rounded),
            onPressed: () =>
                Get.to(() => const TasbeehFocusPage(), fullscreenDialog: true),
          ),
          PopupMenuButton<String>(
            onSelected: (v) {
              switch (v) {
                case 'custom':
                  _showCustomDialog(c);
                case 'haptics':
                  c.setHaptics(!c.haptics.value);
                case 'reset':
                  c.reset();
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'custom',
                child: Text('Create custom tasbeeh'.tr),
              ),
              PopupMenuItem(
                value: 'haptics',
                child: Text(
                  c.haptics.value
                      ? 'Turn vibration off'.tr
                      : 'Turn vibration on'.tr,
                ),
              ),
              PopupMenuItem(value: 'reset', child: Text('Reset'.tr)),
            ],
          ),
        ],
      ),
      body: Obx(() {
        final p = c.preset;
        final d = c.dhikr;
        final urdu = Get.find<SettingsService>().isUrdu;
        return ListView(
          padding: const EdgeInsets.only(bottom: 28),
          children: [
            SizedBox(
              height: 46,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: [
                  for (final x in c.presets)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 8),
                      child: GestureDetector(
                        onLongPress: x.custom
                            ? () => _confirmDelete(c, x)
                            : null,
                        child: ChoiceChip(
                          label: Text(x.custom ? x.name : x.name.tr),
                          selected: c.presetId.value == x.id,
                          onSelected: (_) => c.select(x.id),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: HeroPanel(
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
                child: Column(
                  children: [
                    if (d.arabic.isNotEmpty)
                      Text(
                        d.arabic,
                        textAlign: TextAlign.center,
                        textDirection: TextDirection.rtl,
                        style: const TextStyle(
                          fontFamily: AppFonts.arabic,
                          fontSize: 30,
                          height: 1.6,
                          color: Colors.white,
                        ),
                      )
                    else
                      Text(
                        p.custom ? p.name : 'Free count'.tr,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    // Transliteration is Latin script: English UI only.
                    if (!urdu &&
                        d.transliteration.isNotEmpty &&
                        d.transliteration != p.name)
                      Text(
                        d.transliteration,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppColors.accent,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    if (d.urdu.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          d.urdu,
                          textAlign: TextAlign.center,
                          textDirection: TextDirection.rtl,
                          style: AppFonts.urduReadingStyle(
                            15,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    if (!urdu && d.english.isNotEmpty)
                      Text(
                        d.english,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white70),
                      ),
                    if (p.note != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          p.note!.tr,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white60,
                            fontSize: 12,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            if (p.multiStep) _Steps(c: c),
            const SizedBox(height: 18),
            const Center(child: TasbeehCounter(size: 260)),
            const SizedBox(height: 18),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  OutlinedButton.icon(
                    onPressed: c.canUndo.value ? c.undo : null,
                    icon: const Icon(Icons.undo_rounded),
                    label: Text('Undo'.tr),
                  ),
                  const SizedBox(width: 12),
                  OutlinedButton.icon(
                    onPressed: () => _confirmReset(c),
                    icon: const Icon(Icons.restart_alt_rounded),
                    label: Text('Reset'.tr),
                  ),
                ],
              ),
            ),
            if (!p.multiStep) ...[
              const SizedBox(height: 14),
              Center(
                child: Wrap(
                  spacing: 8,
                  children: [
                    for (final t in TasbeehPresets.targets)
                      ChoiceChip(
                        label: Text(_targetLabel(t)),
                        selected: c.target == t,
                        onSelected: (_) => c.setTarget(t),
                      ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  _Stat(label: 'Today'.tr, value: '${c.todayCount}'),
                  const SizedBox(width: 10),
                  _Stat(label: 'Rounds today'.tr, value: '${c.todayRounds}'),
                  const SizedBox(width: 10),
                  _Stat(label: 'Lifetime count'.tr, value: '${c.total.value}'),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Tip: long-press a custom tasbeeh to delete it.'.tr,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall,
            ),
          ],
        );
      }),
    );
  }

  static void _confirmReset(TasbeehController c) {
    if (c.count.value == 0 && c.step.value == 0) return;
    Get.dialog(
      AlertDialog(
        title: Text('Reset counter?'.tr),
        content: Text('The counter goes back to zero. You can undo this.'.tr),
        actions: [
          TextButton(onPressed: Get.back, child: Text('Cancel'.tr)),
          FilledButton(
            onPressed: () {
              c.reset();
              Get.back();
            },
            child: Text('Reset'.tr),
          ),
        ],
      ),
    );
  }

  static void _confirmDelete(TasbeehController c, TasbeehPreset p) {
    Get.dialog(
      AlertDialog(
        title: Text('Delete "@name"?'.trParams({'name': p.name})),
        actions: [
          TextButton(onPressed: Get.back, child: Text('Cancel'.tr)),
          FilledButton(
            onPressed: () {
              c.deleteCustom(p.id);
              Get.back();
            },
            child: Text('Delete'.tr),
          ),
        ],
      ),
    );
  }

  static void _showCustomDialog(TasbeehController c) {
    final name = TextEditingController();
    final arabic = TextEditingController();
    final target = 100.obs;
    var saving = false;
    // v1.7.0: the dialog opens first; the configured interstitial (create
    // tasbeeh) may follow without blocking it.
    Future<void>.delayed(
      const Duration(milliseconds: 300),
      () => adsService()?.onAction(AdActions.createTasbeeh),
    );
    Get.dialog(
      AlertDialog(
        title: Text('Create custom tasbeeh'.tr),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: name,
                decoration: InputDecoration(labelText: 'Name'.tr),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: arabic,
                textDirection: TextDirection.rtl,
                decoration: InputDecoration(
                  labelText: 'Arabic text (optional)'.tr,
                ),
              ),
              const SizedBox(height: 12),
              Text('Target'.tr),
              Obx(
                () => Wrap(
                  spacing: 6,
                  children: [
                    for (final t in TasbeehPresets.targets)
                      ChoiceChip(
                        label: Text(_targetLabel(t)),
                        selected: target.value == t,
                        onSelected: (_) => target.value = t,
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: Get.back, child: Text('Cancel'.tr)),
          FilledButton(
            onPressed: () async {
              if (name.text.trim().isEmpty && arabic.text.trim().isEmpty) {
                return;
              }
              // v1.7.0: saved once (double taps ignored), then the dialog
              // closes; the configured interstitial may follow the save.
              if (saving) return;
              saving = true;
              await c.addCustom(
                name.text.trim().isEmpty ? arabic.text : name.text,
                arabic.text,
                target.value,
              );
              Get.back();
              adsService()?.onAction(AdActions.saveTasbeeh);
            },
            child: Text('Save'.tr),
          ),
        ],
      ),
    );
  }

  static void _showHistory(BuildContext context, TasbeehController c) {
    final theme = Theme.of(context);
    final days = c.lastDays(14);
    final maxV = days.fold<int>(1, (a, e) => e.$2 > a ? e.$2 : a);
    final week = days.skip(7).fold<int>(0, (a, e) => a + e.$2);
    Get.bottomSheet(
      Container(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
        decoration: BoxDecoration(
          color: theme.scaffoldBackgroundColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Dhikr history'.tr, style: theme.textTheme.titleLarge),
              const SizedBox(height: 12),
              Row(
                children: [
                  _Stat(label: 'Today'.tr, value: '${c.todayCount}'),
                  const SizedBox(width: 10),
                  _Stat(label: 'Last 7 days'.tr, value: '$week'),
                  const SizedBox(width: 10),
                  _Stat(label: 'Lifetime count'.tr, value: '${c.total.value}'),
                ],
              ),
              const SizedBox(height: 18),
              SizedBox(
                height: 120,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (final (d, v) in days)
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            if (v > 0)
                              Text(
                                '$v',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  fontSize: 9,
                                ),
                              ),
                            Container(
                              height: 80 * v / maxV + 2,
                              margin: const EdgeInsets.symmetric(horizontal: 3),
                              decoration: BoxDecoration(
                                color: v > 0
                                    ? theme.colorScheme.primary
                                    : theme.dividerColor,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${d.day}',
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Steps extends StatelessWidget {
  const _Steps({required this.c});
  final TasbeehController c;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = c.preset;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Row(
        children: [
          for (var i = 0; i < p.steps.length; i++)
            Expanded(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                margin: const EdgeInsets.symmetric(horizontal: 4),
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: i == c.step.value && !c.completed.value
                      ? theme.colorScheme.primary.withValues(alpha: 0.12)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: i < c.step.value || c.completed.value
                        ? AppColors.accent
                        : theme.dividerColor,
                  ),
                ),
                child: Column(
                  children: [
                    Text(
                      p.steps[i].arabic,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textDirection: TextDirection.rtl,
                      style: const TextStyle(
                        fontFamily: AppFonts.arabic,
                        fontSize: 15,
                      ),
                    ),
                    Text(
                      i < c.step.value || c.completed.value
                          ? '✓ ${p.steps[i].target}'
                          : i == c.step.value
                          ? '${c.count.value}/${p.steps[i].target}'
                          : '${p.steps[i].target}',
                      style: theme.textTheme.labelMedium,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: theme.cardTheme.color,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: theme.dividerColor),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall,
            ),
          ],
        ),
      ),
    );
  }
}

/// The big round counter with progress ring and tap animation.
class TasbeehCounter extends StatefulWidget {
  const TasbeehCounter({super.key, this.size = 260, this.dark = false});
  final double size;
  final bool dark;

  @override
  State<TasbeehCounter> createState() => _TasbeehCounterState();
}

class _TasbeehCounterState extends State<TasbeehCounter>
    with SingleTickerProviderStateMixin {
  late final AnimationController _press = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 90),
  );

  @override
  void dispose() {
    _press.dispose();
    super.dispose();
  }

  void _tap(TasbeehController c) {
    c.increment();
    _press.forward(from: 0).then((_) {
      if (mounted) _press.reverse();
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = _controller();
    final theme = Theme.of(context);
    final s = widget.size;
    return Obx(() {
      final t = c.target;
      final done = c.completed.value;
      final progress = done
          ? 1.0
          : t > 0
          ? c.count.value / t
          : (c.count.value % 100) / 100;
      return Semantics(
        button: true,
        label: 'Tap to count'.tr,
        value: '${c.count.value}',
        child: GestureDetector(
          key: const ValueKey('tasbeeh-counter'),
          behavior: HitTestBehavior.opaque,
          onTap: () => _tap(c),
          child: AnimatedBuilder(
            animation: _press,
            builder: (_, child) =>
                Transform.scale(scale: 1 - _press.value * 0.04, child: child),
            child: SizedBox(
              width: s,
              height: s,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  TweenAnimationBuilder<double>(
                    tween: Tween(end: progress),
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOut,
                    builder: (_, v, _) => CustomPaint(
                      size: Size.square(s),
                      painter: ProgressRingPainter(
                        progress: v,
                        track: widget.dark
                            ? Colors.white12
                            : theme.colorScheme.primary.withValues(alpha: 0.10),
                        color: done ? AppColors.accent : AppColors.accent,
                        stroke: s * 0.055,
                        segments: t > 0 && t <= 100 ? t : 0,
                      ),
                    ),
                  ),
                  Container(
                    width: s * 0.78,
                    height: s * 0.78,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: AppColors.headerGradient,
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withValues(alpha: 0.35),
                          blurRadius: 26,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 140),
                          transitionBuilder: (w, a) =>
                              ScaleTransition(scale: a, child: w),
                          child: Text(
                            '${c.count.value}',
                            key: ValueKey('${c.step.value}-${c.count.value}'),
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: s * 0.24,
                              fontWeight: FontWeight.w800,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                        Text(
                          t > 0
                              ? 'of @n'.trParams({'n': '$t'})
                              : 'Tap to count'.tr,
                          style: const TextStyle(color: Colors.white70),
                        ),
                        if (done)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              'Completed ✓'.tr,
                              style: const TextStyle(
                                color: AppColors.accent,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    });
  }
}

/// Distraction-free full-screen counter: tap anywhere.
class TasbeehFocusPage extends StatefulWidget {
  const TasbeehFocusPage({super.key});

  @override
  State<TasbeehFocusPage> createState() => _TasbeehFocusPageState();
}

class _TasbeehFocusPageState extends State<TasbeehFocusPage> {
  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  @override
  void dispose() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _controller();
    final size = MediaQuery.sizeOf(context);
    return Scaffold(
      backgroundColor: AppColors.darkBackground,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: c.increment,
        child: SafeArea(
          child: Stack(
            children: [
              Center(
                child: Obx(() {
                  final d = c.dhikr;
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (d.arabic.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          child: Text(
                            d.arabic,
                            textAlign: TextAlign.center,
                            textDirection: TextDirection.rtl,
                            style: const TextStyle(
                              fontFamily: AppFonts.arabic,
                              fontSize: 28,
                              color: Colors.white70,
                            ),
                          ),
                        ),
                      const SizedBox(height: 24),
                      IgnorePointer(
                        child: TasbeehCounter(
                          size: size.shortestSide * 0.72,
                          dark: true,
                        ),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        'Tap anywhere to count'.tr,
                        style: const TextStyle(color: Colors.white38),
                      ),
                    ],
                  );
                }),
              ),
              PositionedDirectional(
                top: 4,
                start: 4,
                child: IconButton(
                  tooltip: 'Close'.tr,
                  color: Colors.white54,
                  icon: const Icon(Icons.close_rounded),
                  onPressed: Get.back,
                ),
              ),
              PositionedDirectional(
                top: 4,
                end: 4,
                child: Obx(
                  () => IconButton(
                    tooltip: 'Undo'.tr,
                    color: Colors.white54,
                    icon: const Icon(Icons.undo_rounded),
                    onPressed: c.canUndo.value ? c.undo : null,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

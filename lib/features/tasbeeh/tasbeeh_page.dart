import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../core/constants/storage_keys.dart';
import '../../core/services/settings_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_fonts.dart';

class _Step {
  const _Step(this.arabic, this.english, this.target);
  final String arabic;
  final String english;
  final int target;
}

class _Preset {
  const _Preset(this.name, this.steps);
  final String name;
  final List<_Step> steps;
}

/// Digital tasbeeh with Tasbih of Lady Fatima (s) and simple counters.
class TasbeehPage extends StatefulWidget {
  const TasbeehPage({super.key});

  @override
  State<TasbeehPage> createState() => _TasbeehPageState();
}

class _TasbeehPageState extends State<TasbeehPage> {
  static const presets = [
    _Preset('Tasbih of Lady Fatima (s)', [
      _Step('اللهُ أَكْبَر', 'Allahu Akbar', 34),
      _Step('الْحَمْدُ لِلّٰه', 'Alhamdulillah', 33),
      _Step('سُبْحَانَ الله', 'Subhan Allah', 33),
    ]),
    _Preset('Salawat (100)', [
      _Step(
        'اللّٰهُمَّ صَلِّ عَلَى مُحَمَّدٍ وَآلِ مُحَمَّد',
        'Allahumma salli ala Muhammadin wa ali Muhammad',
        100,
      ),
    ]),
    _Preset('Istighfar (70)', [
      _Step(
        'أَسْتَغْفِرُ اللهَ رَبِّي وَأَتُوبُ إِلَيْه',
        'Astaghfirullaha rabbi wa atubu ilayh',
        70,
      ),
    ]),
    _Preset('Free count', [_Step('', 'Counter', 0)]),
  ];

  final s = Get.find<SettingsService>();
  int preset = 0;
  int step = 0;
  int count = 0;
  late int total;

  @override
  void initState() {
    super.initState();
    total = s.prefs.getInt(StorageKeys.tasbeehTotal) ?? 0;
  }

  void _tap() {
    final st = presets[preset].steps[step];
    HapticFeedback.lightImpact();
    setState(() {
      count++;
      total++;
      if (st.target > 0 && count >= st.target) {
        HapticFeedback.heavyImpact();
        if (step < presets[preset].steps.length - 1) {
          step++;
          count = 0;
        }
      }
    });
    s.prefs.setInt(StorageKeys.tasbeehTotal, total);
  }

  void _reset() => setState(() {
    step = 0;
    count = 0;
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = presets[preset];
    final st = p.steps[step];
    final done =
        st.target > 0 && count >= st.target && step == p.steps.length - 1;
    return Scaffold(
      appBar: AppBar(
        title: Text('Tasbeeh'.tr),
        actions: [
          IconButton(
            tooltip: 'Reset'.tr,
            onPressed: _reset,
            icon: const Icon(Icons.restart_alt_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                for (var i = 0; i < presets.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(presets[i].name),
                      selected: preset == i,
                      onSelected: (_) => setState(() {
                        preset = i;
                        _reset();
                      }),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (st.arabic.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Text(
                st.arabic,
                textAlign: TextAlign.center,
                textDirection: TextDirection.rtl,
                style: TextStyle(
                  fontFamily: AppFonts.arabic,
                  fontSize: 30,
                  color: AppColors.accent,
                ),
              ),
            ),
          Text(st.english, style: theme.textTheme.titleMedium),
          if (p.steps.length > 1)
            Text(
              'Step ${step + 1} of ${p.steps.length}',
              style: theme.textTheme.bodySmall,
            ),
          Expanded(
            child: Center(
              child: GestureDetector(
                onTap: done ? null : _tap,
                child: Container(
                  width: 230,
                  height: 230,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: AppColors.headerGradient,
                    border: Border.all(color: AppColors.gold, width: 3),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.35),
                        blurRadius: 24,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '$count',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 64,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (st.target > 0)
                        Text(
                          'of ${st.target}',
                          style: const TextStyle(color: Colors.white70),
                        ),
                      if (done)
                        Text(
                          'Completed'.tr,
                          style: TextStyle(
                            color: AppColors.accent,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 28),
            child: Text(
              'Lifetime count: $total',
              style: theme.textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}

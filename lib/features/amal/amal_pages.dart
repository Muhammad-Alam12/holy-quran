import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/routes/app_routes.dart';
import '../../core/i18n/l10n.dart';
import '../../core/services/settings_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_fonts.dart';
import '../../core/utils/hijri_utils.dart';
import '../../core/widgets/reader_actions.dart';
import '../../core/widgets/ui_kit.dart';
import '../quran/presentation/controllers/quran_controller.dart';
import '../duas/presentation/controllers/duas_controller.dart';
import '../duas/presentation/widgets/dua_line_view.dart';
import 'amal_data.dart';

/// Current Hijri month (with the user's moon-sighting adjustment).
int currentHijriMonth() {
  final adj = Get.isRegistered<SettingsService>()
      ? Get.find<SettingsService>().hijriAdjustment.value
      : 0;
  return HijriUtils.fromGregorian(DateTime.now(), adjustment: adj).hMonth;
}

/// The 12 Hijri months, each with its number of a'mal (Mafatih al-Jinan).
class AmalMonthsPage extends StatelessWidget {
  const AmalMonthsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = AmalController.to;
    final theme = Theme.of(context);
    final now = currentHijriMonth();
    return Scaffold(
      appBar: AppBar(title: Text('A\'mal of the months'.tr)),
      body: Obx(() {
        if (c.isLoading.value) return const LoadingView();
        if (c.error.value != null) {
          return EmptyState.error(message: c.error.value!);
        }
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 4, 4, 10),
              child: Text(
                'From Mafatih al-Jinan (Shaykh Abbas Qummi), with its published Urdu translation.'
                    .tr,
                style: theme.textTheme.bodySmall,
              ),
            ),
            for (final m in c.months)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: PremiumCard(
                  padding: EdgeInsets.zero,
                  onTap: () =>
                      Get.toNamed(AppRoutes.amalMonth, arguments: m.month),
                  child: ListTile(
                    contentPadding: const EdgeInsetsDirectional.fromSTEB(
                      12,
                      6,
                      12,
                      6,
                    ),
                    leading: StarNumber(m.month, size: 44),
                    title: Text(
                      m.name,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      [
                        '@n a\'mal'.trParams({'n': '${m.entries.length}'}),
                        if (m.month == now) 'This month'.tr,
                      ].join(' • '),
                    ),
                    trailing: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 110),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          m.nameAr,
                          textDirection: TextDirection.rtl,
                          style: TextStyle(
                            fontFamily: AppFonts.arabic,
                            fontSize: 17,
                            color: m.month == now
                                ? AppColors.accent
                                : theme.colorScheme.primary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      }),
    );
  }
}

/// The a'mal of one month, in Mafatih order (month-wide first, then by day).
class AmalMonthPage extends StatelessWidget {
  const AmalMonthPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = AmalController.to;
    final month = (Get.arguments as int?) ?? currentHijriMonth();
    final theme = Theme.of(context);
    return Obx(() {
      final m = c.months.firstWhereOrNull((x) => x.month == month);
      return Scaffold(
        appBar: AppBar(
          title: Text(
            m == null
                ? 'A\'mal of the months'.tr
                : 'A\'mal of @month'.trParams({'month': m.name}),
          ),
        ),
        body: c.isLoading.value
            ? const LoadingView()
            : m == null
            ? EmptyState(message: 'Nothing here yet.'.tr)
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: [
                  HeroPanel(
                    child: Column(
                      children: [
                        Text(
                          m.nameAr,
                          textDirection: TextDirection.rtl,
                          style: const TextStyle(
                            fontFamily: AppFonts.arabic,
                            fontSize: 30,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '@n a\'mal'.trParams({'n': '${m.entries.length}'}),
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: Colors.white70,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  for (var i = 0; i < m.entries.length; i++)
                    FadeSlideIn(
                      index: i,
                      child: _EntryTile(entry: m.entries[i]),
                    ),
                ],
              ),
      );
    });
  }
}

class _EntryTile extends StatelessWidget {
  const _EntryTile({required this.entry});
  final AmalEntry entry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final label = entry.dayLabel;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: PremiumCard(
        padding: EdgeInsets.zero,
        onTap: () => Get.toNamed(AppRoutes.amalEntry, arguments: entry.id),
        child: ListTile(
          leading: IconBadge(
            entry.time == 'night'
                ? Icons.nights_stay_rounded
                : entry.day == null
                ? Icons.date_range_rounded
                : Icons.wb_sunny_rounded,
            // Deep green is invisible on the dark card: gold there.
            color: entry.time == 'night'
                ? (theme.brightness == Brightness.dark
                      ? AppColors.accent
                      : AppColors.secondary)
                : null,
          ),
          title: Text(
            entry.title,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          // No day: month-wide unless Mafatih ties it to nights or days
          // (e.g. Laylat al-Raghaib, every night of Ramadan).
          subtitle: Text(
            label ??
                switch (entry.time) {
                  'night' => 'Night a\'mal'.tr,
                  'day' => 'Day a\'mal'.tr,
                  _ => 'Whole month'.tr,
                },
            style: theme.textTheme.bodySmall,
          ),
          trailing: const Icon(Icons.chevron_right_rounded),
        ),
      ),
    );
  }
}

/// One a'mal entry: what to do (instructions in the published Urdu of
/// Mafatih), the recited lines, and links to texts already in the library.
class AmalEntryPage extends StatelessWidget {
  const AmalEntryPage({super.key});

  @override
  Widget build(BuildContext context) {
    final id = Get.arguments as String?;
    final c = AmalController.to;
    final s = Get.find<SettingsService>();
    return Obx(() {
      if (c.isLoading.value) {
        return Scaffold(appBar: AppBar(), body: const LoadingView());
      }
      final e = id == null ? null : AmalRepository.byId(id);
      if (e == null) {
        return Scaffold(
          appBar: AppBar(),
          body: EmptyState(message: 'Nothing here yet.'.tr),
        );
      }
      final duas = Get.isRegistered<DuasController>()
          ? Get.find<DuasController>()
          : null;
      final steps = e.steps;
      return Scaffold(
        appBar: AppBar(
          title: Text(e.title),
          actions: [
            // v1.6.0: listen to the whole a'mal (recited Arabic with the
            // Arabic voice, the Urdu instructions and translation with the
            // Urdu voice) and ask AI about it.
            ListenAction(
              title: e.title,
              text: () => WholeText.join(
                arabic: [
                  for (final st in steps)
                    if (st.isRecited) st.line.arabic,
                ],
                urdu: [
                  for (final st in steps)
                    st.isRecited ? st.line.urdu : st.instructionUr,
                ],
                english: [if (!L10n.isUrdu) e.summaryEn],
              ),
            ),
            AskAiAction(
              prompt: () => 'Tell me about the a\'mal "@name": what to do, when, and its virtues.'
                  .trParams({'name': e.titleEn}),
            ),
          ],
        ),
        body: ListView.builder(
          padding: const EdgeInsets.only(bottom: 32),
          itemCount: steps.length + 1,
          itemBuilder: (_, i) {
            if (i == 0) return _EntryHeader(entry: e);
            final st = steps[i - 1];
            if (st.isRecited) {
              return DuaLineView(
                line: st.line,
                arabicSize: s.arabicFontSize.value,
                translationSize: s.translationFontSize.value,
                showTransliteration: false,
                showTranslation: true,
                translationMode: 'ur',
                showArabic: true,
                showMissingNote: false,
              );
            }
            if (st.linkId != null) {
              final d = duas?.all.firstWhereOrNull((x) => x.id == st.linkId);
              return _LinkCard(
                icon: Icons.menu_book_rounded,
                title: d?.title ?? '#${st.linkId}',
                subtitle: d?.nameArabic,
                onTap: () => Get.toNamed(
                  AppRoutes.duaReader,
                  arguments: {'id': st.linkId},
                ),
              );
            }
            if (st.surah != null) {
              return _LinkCard(
                icon: Icons.auto_stories_rounded,
                title: L10n.isUrdu
                    ? st.instructionUr!
                    : (Get.isRegistered<QuranController>()
                              ? Get.find<QuranController>()
                                    .surahById(st.surah!)
                                    ?.displayName
                              : null) ??
                          'Surah @n'.trParams({'n': '${st.surah}'}),
                subtitle: 'Open in the Quran reader'.tr,
                onTap: () => Get.toNamed(
                  AppRoutes.surahReader,
                  arguments: {'surahId': st.surah},
                ),
              );
            }
            if (st.entry != null) {
              final other = AmalRepository.byId(st.entry!);
              return _LinkCard(
                icon: Icons.event_note_rounded,
                title: other?.title ?? st.instructionUr ?? '',
                onTap: () =>
                    Get.toNamed(AppRoutes.amalEntry, arguments: st.entry),
              );
            }
            return _Instruction(text: st.instructionUr ?? '');
          },
        ),
      );
    });
  }
}

class _EntryHeader extends StatelessWidget {
  const _EntryHeader({required this.entry});
  final AmalEntry entry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final label = entry.dayLabel;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          HeroPanel(
            child: Column(
              children: [
                Text(
                  entry.titleUr,
                  textAlign: TextAlign.center,
                  textDirection: TextDirection.rtl,
                  style: AppFonts.urduReadingStyle(20, color: Colors.white),
                ),
                if (!L10n.isUrdu) ...[
                  const SizedBox(height: 4),
                  Text(
                    entry.titleEn,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: Colors.white70,
                    ),
                  ),
                ],
                const SizedBox(height: 6),
                Text(
                  [
                    HijriUtils.monthNames[entry.month - 1].tr,
                    ?label,
                  ].join(' • '),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.white70,
                  ),
                ),
              ],
            ),
          ),
          if (!L10n.isUrdu && entry.summaryEn != null) ...[
            const SizedBox(height: 12),
            PremiumCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('In short'.tr, style: theme.textTheme.titleSmall),
                  const SizedBox(height: 6),
                  Text(
                    entry.summaryEn!,
                    style: theme.textTheme.bodyMedium?.copyWith(height: 1.5),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Summary written for this app. The full instructions below are the published Urdu translation of Mafatih al-Jinan.'
                        .tr,
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          PremiumCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.verified_outlined,
                      size: 18,
                      color: AppColors.accent,
                    ),
                    const SizedBox(width: 6),
                    Text('Source'.tr, style: theme.textTheme.titleSmall),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Mafatih al-Jinan (Shaykh Abbas Qummi), a\'mal of the months'
                      .tr,
                  style: theme.textTheme.bodyMedium,
                ),
                Text(
                  'Urdu: tr. Allama Riaz Hussain Najafi et al. (mafatih.duas.co)'
                      .tr,
                  style: theme.textTheme.bodySmall,
                ),
                SelectableText(
                  entry.sourceUrl,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.primary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// An instruction / rubric of Mafatih in its published Urdu translation.
class _Instruction extends StatelessWidget {
  const _Instruction({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      decoration: BoxDecoration(
        color: AppColors.accent.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        text,
        textDirection: TextDirection.rtl,
        textAlign: TextAlign.start,
        style: AppFonts.urduReadingStyle(
          null,
          color: theme.colorScheme.onSurface.withValues(alpha: 0.9),
        ),
      ),
    );
  }
}

class _LinkCard extends StatelessWidget {
  const _LinkCard({
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      child: PremiumCard(
        padding: EdgeInsets.zero,
        onTap: onTap,
        child: ListTile(
          leading: IconBadge(icon, color: AppColors.accent),
          title: Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          subtitle: subtitle == null
              ? Text('Open'.tr)
              : Text(
                  subtitle!,
                  textDirection: TextDirection.rtl,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontFamily: AppFonts.arabic),
                ),
          trailing: const Icon(Icons.chevron_right_rounded),
        ),
      ),
    );
  }
}

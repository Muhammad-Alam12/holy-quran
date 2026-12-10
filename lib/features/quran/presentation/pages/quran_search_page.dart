import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../app/routes/app_routes.dart';
import '../../../../core/constants/quran_languages.dart';
import '../../../../core/services/settings_service.dart';
import '../../../../core/theme/app_fonts.dart';
import '../../domain/entities/ayah_search_result.dart';
import '../controllers/quran_search_controller.dart';
import '../../../../core/widgets/ui_kit.dart';

class QuranSearchPage extends GetView<QuranSearchController> {
  const QuranSearchPage({super.key});

  @override
  Widget build(BuildContext context) {
    final lang = QuranLanguages.byCode(
      Get.find<SettingsService>().translationLang.value,
    );
    return Scaffold(
      appBar: AppBar(title: Text('Search the Quran'.tr)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              autofocus: true,
              onChanged: controller.onQueryChanged,
              onSubmitted: controller.submit,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Arabic, @lang, transliteration or 2:255'.trParams({
                  'lang': 'language.${lang.code}'.tr,
                }),
                prefixIcon: const Icon(Icons.search_rounded),
              ),
            ),
          ),
          Expanded(
            child: Obx(() {
              if (controller.isSearching.value) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircularProgressIndicator(),
                      SizedBox(height: 12),
                      Text('Searching 6,236 ayahs…'.tr),
                    ],
                  ),
                );
              }
              if (!controller.hasSearched.value) {
                return const _Hint();
              }
              if (controller.results.isEmpty) {
                return EmptyState(message: 'No ayah found.'.tr);
              }
              final count = controller.results.length;
              return ListView.builder(
                padding: const EdgeInsets.only(bottom: 24),
                itemCount: count + 1,
                itemBuilder: (_, i) {
                  if (i == 0) {
                    return Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                      child: Text(
                        count >= QuranSearchController.limit
                            ? 'Showing first @n results'.trParams({
                                'n': '$count',
                              })
                            : '@n results'.trParams({'n': '$count'}),
                        style: Theme.of(context).textTheme.labelLarge,
                      ),
                    );
                  }
                  return _ResultTile(
                    result: controller.results[i - 1],
                    translationRtl: lang.isRtl,
                  );
                },
              );
            }),
          ),
        ],
      ),
    );
  }
}

class _Hint extends StatelessWidget {
  const _Hint();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Text(
        'Type a word in Arabic (with or without harakat), a word from the translation or transliteration, or a reference like 2:255.'
            .tr,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.bodyMedium,
      ),
    );
  }
}

class _ResultTile extends StatelessWidget {
  const _ResultTile({required this.result, required this.translationRtl});

  final AyahSearchResult result;
  final bool translationRtl;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => Get.toNamed(
          AppRoutes.surahReader,
          arguments: {'surahId': result.surah.id, 'ayahId': result.ayah.number},
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '${result.surah.displayName} ${result.ayah.key}',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                result.ayah.arabic,
                textDirection: TextDirection.rtl,
                textAlign: TextAlign.right,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: AppFonts.quranStyle(size: 20, height: 1.9),
              ),
              if (result.ayah.translation != null) ...[
                const SizedBox(height: 4),
                Text(
                  result.ayah.translation!,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textDirection: translationRtl
                      ? TextDirection.rtl
                      : TextDirection.ltr,
                  style: translationRtl
                      ? AppFonts.urduReadingStyle(
                          14,
                          color: theme.colorScheme.onSurface.withValues(
                            alpha: 0.75,
                          ),
                        )
                      : AppFonts.englishReadingStyle(
                          size: 14,
                          color: theme.colorScheme.onSurface.withValues(
                            alpha: 0.75,
                          ),
                        ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

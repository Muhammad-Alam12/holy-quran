import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/services/settings_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/dua_models.dart';
import '../controllers/dua_reader_controller.dart';
import '../controllers/duas_controller.dart';
import '../widgets/dua_line_view.dart';
import '../widgets/dua_settings_sheet.dart';

class DuaReaderPage extends GetView<DuaReaderController> {
  const DuaReaderPage({super.key});

  String _plain(DuaText t) => [
        t.name,
        for (final l in t.lines)
          [l.arabic, l.english, l.urdu].whereType<String>().join('\n'),
      ].join('\n\n');

  @override
  Widget build(BuildContext context) {
    final s = Get.find<SettingsService>();
    final lib = Get.find<DuasController>();
    final info = lib.byId(controller.duaId);
    return Scaffold(
      appBar: AppBar(
        title: Text(info?.name ?? 'Dua'),
        actions: [
          Obx(() {
            final fav = lib.isFavourite(controller.duaId);
            return IconButton(
              tooltip: 'Favourite',
              icon: Icon(fav ? Icons.star_rounded : Icons.star_border_rounded,
                  color: fav ? AppColors.accent : null),
              onPressed: () => lib.toggleFavourite(controller.duaId),
            );
          }),
          PopupMenuButton<String>(
            onSelected: (v) async {
              final t = controller.text.value;
              if (t == null) return;
              if (v == 'copy') {
                await Clipboard.setData(ClipboardData(text: _plain(t)));
                Get.snackbar('Copied', t.name,
                    snackPosition: SnackPosition.BOTTOM);
              } else if (v == 'share') {
                await SharePlus.instance.share(ShareParams(text: _plain(t)));
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'copy', child: Text('Copy all')),
              PopupMenuItem(value: 'share', child: Text('Share')),
            ],
          ),
          IconButton(
            tooltip: 'Reading settings',
            icon: const Icon(Icons.tune_rounded),
            onPressed: DuaSettingsSheet.show,
          ),
        ],
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }
        final t = controller.text.value;
        if (t == null) {
          return Center(child: Text(controller.error.value ?? 'Not found'));
        }
        final mode = s.duaTranslation.value;
        final urduMissing = mode != 'en' && !t.hasUrdu;
        return ListView.builder(
          padding: const EdgeInsets.only(top: 4, bottom: 32),
          itemCount: t.lines.length + (urduMissing ? 1 : 0),
          itemBuilder: (_, i) {
            if (urduMissing && i == 0) {
              return Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Text(
                  'Urdu translation for this text is not bundled yet; '
                  'showing English.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              );
            }
            final line = t.lines[i - (urduMissing ? 1 : 0)];
            return DuaLineView(
              line: line,
              arabicSize: s.arabicFontSize.value,
              translationSize: s.translationFontSize.value,
              showTransliteration: s.showTransliteration.value,
              showTranslation: s.showTranslation.value,
              translationMode: urduMissing ? 'en' : mode,
            );
          },
        );
      }),
    );
  }
}

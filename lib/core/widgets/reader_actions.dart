import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../app/routes/app_routes.dart';
import 'speak_sheet.dart';

/// v1.6.0: the whole text of a reader page (dua, ziyarat, sermon, hadith,
/// a'mal…) in each language it has, each read with its own pure voice.
class WholeText {
  const WholeText({this.arabic, this.urdu, this.english});

  final String? arabic;
  final String? urdu;
  final String? english;

  static String? _join(Iterable<String?> parts) {
    final s = parts
        .whereType<String>()
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .join('\n');
    return s.isEmpty ? null : s;
  }

  /// Builds a [WholeText] from per-line / per-paragraph fields.
  factory WholeText.join({
    Iterable<String?> arabic = const [],
    Iterable<String?> urdu = const [],
    Iterable<String?> english = const [],
  }) => WholeText(
    arabic: _join(arabic),
    urdu: _join(urdu),
    english: _join(english),
  );

  bool get isEmpty => arabic == null && urdu == null && english == null;

  /// One listen button per language the text has, with its pure voice.
  List<SpeakItem> get items => [
    if (arabic != null)
      SpeakItem(
        'Listen in Arabic'.tr,
        arabic!,
        icon: Icons.volume_up_rounded,
        language: 'ar-SA',
      ),
    if (urdu != null)
      SpeakItem(
        'Listen in Urdu'.tr,
        urdu!,
        icon: Icons.translate_rounded,
        language: 'ur-PK',
      ),
    if (english != null)
      SpeakItem(
        'Listen in English'.tr,
        english!,
        icon: Icons.translate_rounded,
        language: 'en-US',
      ),
  ];
}

/// Opens the listen sheet for the whole text.
Future<void> showWholeTextSheet(String title, WholeText text) =>
    showSpeakSheet(title: title, items: text.items);

/// App-bar "Listen" button: plays the whole text in Arabic / Urdu /
/// English (only the languages it has), with stop.
class ListenAction extends StatelessWidget {
  const ListenAction({super.key, required this.title, required this.text});

  final String title;

  /// Built on tap so the page's current text is read.
  final WholeText? Function() text;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: 'Listen'.tr,
    icon: const Icon(Icons.headphones_rounded),
    onPressed: () {
      final t = text();
      if (t == null || t.isEmpty) return;
      showWholeTextSheet(title, t);
    },
  );
}

/// App-bar "Ask AI" button: opens the AI chat with a prompt about the item.
class AskAiAction extends StatelessWidget {
  const AskAiAction({super.key, required this.prompt});

  /// Built on tap (already translated).
  final String? Function() prompt;

  static void open(String prompt) =>
      Get.toNamed(AppRoutes.aiChat, arguments: {'prompt': prompt});

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: 'Ask AI'.tr,
    icon: const Icon(Icons.auto_awesome_rounded),
    onPressed: () {
      final p = prompt();
      if (p == null || p.isEmpty) return;
      open(p);
    },
  );
}

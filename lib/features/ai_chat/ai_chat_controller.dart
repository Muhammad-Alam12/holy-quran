import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/services/ads_service.dart';
import '../../core/services/settings_service.dart';
import '../duas/presentation/controllers/duas_controller.dart';
import '../quran/domain/repositories/quran_repository.dart';
import 'groq_service.dart';

class AiChatController extends GetxController {
  static const historyPref = 'ai_chat_history';

  final GroqService groq = GroqService.to;
  final RxList<ChatMessage> messages = <ChatMessage>[].obs;
  final RxBool busy = false.obs;
  final RxnString error = RxnString();
  final RxBool hasKey = false.obs;
  final input = TextEditingController();
  final scroll = ScrollController();
  StreamSubscription<String>? _sub;
  Completer<void>? _done;
  Worker? _activeWorker;

  SettingsService get _s => Get.find<SettingsService>();

  static const suggestions = [
    'Explain Ayat al-Kursi (2:255) in simple words',
    'What is Dua Kumayl and when is it recited?',
    'Meaning and lessons of Surah Al-Asr',
    'Which duas are recommended on Laylat al-Qadr?',
    'Tell me about Ziyarat Ashura',
    'How do I pray Salat al-Layl (Namaz-e-Shab)?',
    'Explain Surah Al-Fatiha in simple words',
    'Who was Imam Ali al-Rida (a)?',
  ];

  @override
  void onInit() {
    super.onInit();
    hasKey.value = groq.hasKey;
    try {
      final raw = _s.prefs.getString(historyPref);
      if (raw != null) {
        messages.assignAll(
          (jsonDecode(raw) as List).map(
            (e) => ChatMessage.fromJson(e as Map<String, dynamic>),
          ),
        );
      }
    } catch (_) {}
    // v1.7.0: no ad while an Ask Noor al-Guide conversation is open.
    _activeWorker = ever<List<ChatMessage>>(
      messages,
      (m) => AdsService.aiChatActive.value = m.isNotEmpty,
    );
    AdsService.aiChatActive.value = messages.isNotEmpty;
    final args = Get.arguments;
    if (args is Map && args['prompt'] is String) {
      Future.microtask(() => send(args['prompt'] as String));
    }
  }

  void refreshKey() => hasKey.value = groq.hasKey;

  Future<void> _save() async {
    final keep = messages.length > 60
        ? messages.sublist(messages.length - 60)
        : messages.toList();
    await _s.prefs.setString(
      historyPref,
      jsonEncode(keep.map((e) => e.toJson()).toList()),
    );
  }

  Future<void> clear() async {
    await stop();
    messages.clear();
    error.value = null;
    await _s.prefs.remove(historyPref);
  }

  Future<void> stop() async {
    await _sub?.cancel();
    _sub = null;
    if (_done != null && !_done!.isCompleted) _done!.complete();
    busy.value = false;
  }

  void _scrollDown() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (scroll.hasClients) {
        scroll.animateTo(
          scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  /// Finds Quran references (2:255, Ayat al-Kursi) and dua names in the
  /// question and returns their exact text from the bundled data.
  Future<String> buildContext(String q) async {
    final parts = <String>[];
    final refs = <(int, int)>{};
    for (final m in RegExp(r'\b(\d{1,3})\s*[:：]\s*(\d{1,3})\b').allMatches(q)) {
      final s = int.parse(m.group(1)!), a = int.parse(m.group(2)!);
      if (s >= 1 && s <= 114) refs.add((s, a));
    }
    final lower = q.toLowerCase();
    if (lower.contains('kursi') || q.contains('الكرسي') || q.contains('کرسی')) {
      refs.add((2, 255));
    }
    if (Get.isRegistered<QuranRepository>()) {
      final repo = Get.find<QuranRepository>();
      for (final (s, a) in refs.take(5)) {
        try {
          final ayah = await repo.getAyah(s, a, lang: _s.translationLang.value);
          if (ayah != null) {
            parts.add(
              'Quran $s:$a — ${ayah.arabic}\nTranslation: ${ayah.translation ?? ''}',
            );
          }
        } catch (_) {}
      }
    }
    if (Get.isRegistered<DuasController>()) {
      final duas = Get.find<DuasController>();
      final words = RegExp(r'[a-z]{5,}')
          .allMatches(lower)
          .map((m) => m.group(0)!)
          .where(
            (w) => !const {
              'about',
              'which',
              'there',
              'their',
              'recite',
              'recited',
              'should',
              'meaning',
              'prayer',
              'prayers',
              'surah',
              'explain',
              'simple',
              'words',
              'night',
              'nights',
              'recommended',
            }.contains(w),
          )
          .toSet();
      final hits = duas.all
          .where((d) => words.any((w) => d.name.toLowerCase().contains(w)))
          .take(3);
      for (final d in hits) {
        final m = d.meta;
        parts.add(
          [
            'Dua/Ziyarat in the app: ${d.name}',
            if (d.opening.isNotEmpty) 'Opening: ${d.opening}',
            if (m.occasion != null) 'When: ${m.occasion}',
            if (m.attributedTo != null) 'Attributed to: ${m.attributedTo}',
            if (m.sourceBook != null) 'Source: ${m.sourceBook}',
          ].join('\n'),
        );
      }
    }
    return parts.join('\n\n');
  }

  Future<void> send([String? text]) async {
    final q = (text ?? input.text).trim();
    if (q.isEmpty || busy.value) return;
    input.clear();
    error.value = null;
    if (!groq.hasKey) {
      hasKey.value = false;
      error.value = 'Ask Noor is not available in this version yet.'.tr;
      return;
    }
    messages.add(ChatMessage('user', q));
    final reply = ChatMessage('assistant', '');
    final history = messages.toList();
    messages.add(reply);
    busy.value = true;
    _scrollDown();
    final ctx = await buildContext(q);
    final done = _done = Completer<void>();
    // v1.7.0: the selected language goes to Groq with every request, so an
    // Urdu user gets the whole answer in Urdu (also for prompts built from
    // English text, such as "Ask AI" on a dua).
    _sub = groq
        .streamChat(history, context: ctx, language: GroqService.appLanguage)
        .listen(
          (t) {
            reply.content += t;
            messages.refresh();
            _scrollDown();
          },
          onError: (Object e) {
            error.value = e is GroqException
                ? e.message
                : 'Something went wrong.'.tr;
            if (reply.content.isEmpty) messages.remove(reply);
            if (!done.isCompleted) done.complete();
          },
          onDone: () {
            if (!done.isCompleted) done.complete();
          },
          cancelOnError: true,
        );
    await done.future;
    busy.value = false;
    _sub = null;
    if (reply.content.trim().isEmpty) messages.remove(reply);
    await _save();
  }

  @override
  void onClose() {
    _activeWorker?.dispose();
    AdsService.aiChatActive.value = false;
    _sub?.cancel();
    input.dispose();
    scroll.dispose();
    super.onClose();
  }
}

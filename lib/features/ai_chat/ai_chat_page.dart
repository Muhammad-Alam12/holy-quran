import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_fonts.dart';
import '../../core/widgets/speak_sheet.dart';
import 'ai_chat_controller.dart';
import 'groq_service.dart';

class AiChatPage extends StatelessWidget {
  const AiChatPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = Get.put(AiChatController());
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 8,
        title: Row(
          children: [
            const _NoorAvatar(size: 36),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Ask Noor'.tr),
                Text(
                  'AI guide for Quran & duas'.tr,
                  style: theme.textTheme.labelSmall,
                ),
              ],
            ),
          ],
        ),
        actions: [
          Obx(
            () => c.messages.isEmpty
                ? const SizedBox.shrink()
                : IconButton(
                    tooltip: 'New chat'.tr,
                    icon: const Icon(Icons.add_comment_rounded),
                    onPressed: () => _confirmClear(c),
                  ),
          ),
          IconButton(
            tooltip: 'AI settings'.tr,
            icon: const Icon(Icons.key_rounded),
            onPressed: () => showAiSettings(onSaved: c.refreshKey),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Obx(() {
              if (c.messages.isEmpty) return _Welcome(c: c);
              return ListView.builder(
                controller: c.scroll,
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
                itemCount: c.messages.length,
                itemBuilder: (_, i) {
                  final m = c.messages[i];
                  final typing =
                      c.busy.value &&
                      i == c.messages.length - 1 &&
                      m.role == 'assistant';
                  return _Bubble(message: m, typing: typing);
                },
              );
            }),
          ),
          Obx(
            () => c.error.value == null
                ? const SizedBox.shrink()
                : Container(
                    margin: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.errorContainer,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.info_outline_rounded,
                          color: theme.colorScheme.onErrorContainer,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            c.error.value!,
                            style: TextStyle(
                              color: theme.colorScheme.onErrorContainer,
                            ),
                          ),
                        ),
                        if (!c.hasKey.value)
                          TextButton(
                            onPressed: () =>
                                showAiSettings(onSaved: c.refreshKey),
                            child: Text('Add key'.tr),
                          ),
                      ],
                    ),
                  ),
          ),
          _InputBar(c: c),
        ],
      ),
    );
  }

  void _confirmClear(AiChatController c) {
    Get.dialog(
      AlertDialog(
        title: Text('Start a new chat?'.tr),
        content: Text('This clears the current conversation.'.tr),
        actions: [
          TextButton(onPressed: Get.back, child: Text('Cancel'.tr)),
          FilledButton(
            onPressed: () {
              Get.back();
              c.clear();
            },
            child: Text('Clear'.tr),
          ),
        ],
      ),
    );
  }
}

class _NoorAvatar extends StatelessWidget {
  const _NoorAvatar({this.size = 40});
  final double size;
  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: const BoxDecoration(
      shape: BoxShape.circle,
      gradient: AppColors.headerGradient,
    ),
    child: Icon(
      Icons.auto_awesome_rounded,
      color: AppColors.accent,
      size: size * 0.52,
    ),
  );
}

class _Welcome extends StatelessWidget {
  const _Welcome({required this.c});
  final AiChatController c;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: AppColors.headerGradient,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(
                      Icons.auto_awesome_rounded,
                      color: AppColors.accent,
                      size: 28,
                    ),
                  ),
                  const Spacer(),
                  const Text(
                    'بِسْمِ ٱللَّهِ',
                    textDirection: TextDirection.rtl,
                    style: TextStyle(
                      fontFamily: AppFonts.arabic,
                      fontSize: 22,
                      color: AppColors.goldLight,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                'Salam! I\'m Noor.'.tr,
                style: theme.textTheme.headlineSmall?.copyWith(
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Ask me anything about the Holy Quran, tafsir, duas, ziyarat, the Ahlul Bayt (a) or Islamic practice — in English, Urdu or Arabic.'
                    .tr,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: Colors.white.withValues(alpha: 0.85),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Obx(
          () => c.hasKey.value
              ? const SizedBox.shrink()
              : Card(
                  margin: const EdgeInsets.only(bottom: 16),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.key_rounded,
                              color: AppColors.accent,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'One-time setup'.tr,
                              style: theme.textTheme.titleMedium,
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'The chat uses Groq\'s free AI. Create a free key at console.groq.com/keys and paste it here once.'
                              .tr,
                        ),
                        const SizedBox(height: 12),
                        FilledButton.icon(
                          onPressed: () =>
                              showAiSettings(onSaved: c.refreshKey),
                          icon: const Icon(Icons.add_rounded),
                          label: Text('Add Groq API key'.tr),
                        ),
                      ],
                    ),
                  ),
                ),
        ),
        Text('Try asking'.tr, style: theme.textTheme.titleSmall),
        const SizedBox(height: 10),
        for (final s in AiChatController.suggestions)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Material(
              color: theme.cardTheme.color,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: theme.dividerColor),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => c.send(s.tr),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 13,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.chat_bubble_outline_rounded,
                        size: 18,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          s.tr,
                          textDirection: _isRtl(s.tr)
                              ? TextDirection.rtl
                              : TextDirection.ltr,
                          style: TextStyle(
                            fontFamily: _isRtl(s.tr) ? AppFonts.urdu : null,
                          ),
                        ),
                      ),
                      Icon(
                        Icons.north_east_rounded,
                        size: 16,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        const SizedBox(height: 8),
        Text(
          'AI can make mistakes. Check important matters with a scholar and follow your marja\' for rulings.'
              .tr,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall,
        ),
      ],
    );
  }
}

bool _isRtl(String s) {
  final letters = s.replaceAll(RegExp(r'[\s\d\p{P}]', unicode: true), '');
  if (letters.isEmpty) return false;
  final ar = RegExp('[\u0600-\u06FF]').allMatches(letters).length;
  return ar > letters.length * 0.4;
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.message, required this.typing});
  final ChatMessage message;
  final bool typing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mine = message.role == 'user';
    final bg = mine ? theme.colorScheme.primary : theme.cardTheme.color;
    final fg = mine ? theme.colorScheme.onPrimary : theme.colorScheme.onSurface;
    final content = message.content;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: mine
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!mine) ...[const _NoorAvatar(size: 30), const SizedBox(width: 8)],
          Flexible(
            child: GestureDetector(
              onLongPress: content.isEmpty
                  ? null
                  : () => showSpeakSheet(
                      title: mine ? 'Your question'.tr : 'Noor\'s answer'.tr,
                      copyText: content,
                      items: [
                        SpeakItem(
                          'Listen'.tr,
                          _plain(content),
                          icon: Icons.volume_up_rounded,
                        ),
                      ],
                    ),
              child: Container(
                constraints: BoxConstraints(
                  maxWidth: MediaQuery.of(context).size.width * 0.82,
                ),
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.only(
                    topLeft: const Radius.circular(20),
                    topRight: const Radius.circular(20),
                    bottomLeft: Radius.circular(mine ? 20 : 6),
                    bottomRight: Radius.circular(mine ? 6 : 20),
                  ),
                  border: mine ? null : Border.all(color: theme.dividerColor),
                ),
                child: content.isEmpty && typing
                    ? const _TypingDots()
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          RichMessage(text: content, color: fg),
                          if (!mine && !typing) ...[
                            const SizedBox(height: 6),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                _MiniAction(
                                  icon: Icons.volume_up_rounded,
                                  onTap: () => speakText(_plain(content)),
                                ),
                                _MiniAction(
                                  icon: Icons.copy_rounded,
                                  onTap: () async {
                                    await Clipboard.setData(
                                      ClipboardData(text: content),
                                    );
                                    Get.snackbar(
                                      'Copied'.tr,
                                      'Answer copied'.tr,
                                      snackPosition: SnackPosition.BOTTOM,
                                      margin: const EdgeInsets.all(12),
                                    );
                                  },
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  static String _plain(String md) => md
      .replaceAll(RegExp(r'[*_`#>]+'), '')
      .replaceAll(RegExp(r'^\s*[-•]\s+', multiLine: true), '');
}

class _MiniAction extends StatelessWidget {
  const _MiniAction({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: BorderRadius.circular(12),
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.all(6),
      child: Icon(
        icon,
        size: 18,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    ),
  );
}

/// Light markdown: headings, bullets, numbered lists, **bold**; Arabic and
/// Urdu paragraphs are shown right-to-left in an Arabic font.
class RichMessage extends StatelessWidget {
  const RichMessage({super.key, required this.text, required this.color});
  final String text;
  final Color color;

  List<InlineSpan> _inline(String s, TextStyle base) {
    final spans = <InlineSpan>[];
    final re = RegExp(r'\*\*(.+?)\*\*|\*(.+?)\*|`(.+?)`');
    var i = 0;
    for (final m in re.allMatches(s)) {
      if (m.start > i) spans.add(TextSpan(text: s.substring(i, m.start)));
      if (m.group(1) != null) {
        spans.add(
          TextSpan(
            text: m.group(1),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        );
      } else if (m.group(2) != null) {
        spans.add(
          TextSpan(
            text: m.group(2),
            style: const TextStyle(fontStyle: FontStyle.italic),
          ),
        );
      } else {
        spans.add(
          TextSpan(
            text: m.group(3),
            style: TextStyle(
              fontFamily: 'monospace',
              backgroundColor: color.withValues(alpha: 0.08),
            ),
          ),
        );
      }
      i = m.end;
    }
    if (i < s.length) spans.add(TextSpan(text: s.substring(i)));
    return spans;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final lines = text.trimRight().split('\n');
    final children = <Widget>[];
    for (final raw in lines) {
      final line = raw.trimRight();
      if (line.trim().isEmpty) {
        children.add(const SizedBox(height: 6));
        continue;
      }
      if (RegExp(r'^\s*(---|\*\*\*)\s*$').hasMatch(line)) {
        children.add(Divider(color: color.withValues(alpha: 0.2)));
        continue;
      }
      final rtl = _isRtl(line);
      var body = line.trim();
      var style = TextStyle(
        color: color,
        fontSize: rtl ? 18 : 15,
        height: rtl ? 1.9 : 1.5,
        fontFamily: rtl ? AppFonts.arabic : null,
      );
      Widget? lead;
      final h = RegExp(r'^(#{1,4})\s+(.*)$').firstMatch(body);
      final b = RegExp(r'^[-*•]\s+(.*)$').firstMatch(body);
      final n = RegExp(r'^(\d+)[.)]\s+(.*)$').firstMatch(body);
      if (h != null) {
        body = h.group(2)!;
        style = style.copyWith(
          fontWeight: FontWeight.w800,
          fontSize: rtl ? 20 : 16.5,
        );
      } else if (b != null) {
        body = b.group(1)!;
        lead = Text('•  ', style: style.copyWith(fontWeight: FontWeight.w900));
      } else if (n != null) {
        body = n.group(2)!;
        lead = Text(
          '${n.group(1)}.  ',
          style: style.copyWith(fontWeight: FontWeight.w700),
        );
      }
      final rich = Text.rich(
        TextSpan(style: style, children: _inline(body, style)),
        textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
        textAlign: rtl ? TextAlign.right : TextAlign.left,
      );
      children.add(
        Padding(
          padding: EdgeInsets.only(top: h != null ? 6 : 1, bottom: 1),
          child: lead == null
              ? rich
              : Row(
                  textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    lead,
                    Expanded(child: rich),
                  ],
                ),
        ),
      );
    }
    return DefaultTextStyle(
      style: theme.textTheme.bodyMedium!.copyWith(color: color),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }
}

class _TypingDots extends StatefulWidget {
  const _TypingDots();
  @override
  State<_TypingDots> createState() => _TypingDotsState();
}

class _TypingDotsState extends State<_TypingDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _a = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat();

  @override
  void dispose() {
    _a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    return SizedBox(
      height: 22,
      width: 46,
      child: AnimatedBuilder(
        animation: _a,
        builder: (_, _) => Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            for (var i = 0; i < 3; i++)
              Opacity(
                opacity:
                    0.3 + 0.7 * (1 - ((_a.value * 3 - i) % 3).clamp(0.0, 1.0)),
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _InputBar extends StatelessWidget {
  const _InputBar({required this.c});
  final AiChatController c;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
        decoration: BoxDecoration(
          color: theme.scaffoldBackgroundColor,
          border: Border(top: BorderSide(color: theme.dividerColor)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: TextField(
                controller: c.input,
                minLines: 1,
                maxLines: 5,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => c.send(),
                decoration: InputDecoration(
                  hintText: 'Ask about any ayah, surah or dua…'.tr,
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 14,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Obx(
              () => SizedBox(
                width: 50,
                height: 50,
                child: c.busy.value
                    ? IconButton.filledTonal(
                        tooltip: 'Stop'.tr,
                        onPressed: c.stop,
                        icon: const Icon(Icons.stop_rounded),
                      )
                    : IconButton.filled(
                        tooltip: 'Send'.tr,
                        style: IconButton.styleFrom(
                          backgroundColor: Theme.of(context)
                              .colorScheme
                              .primary,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: () => c.send(),
                        icon: const Icon(
                          Icons.arrow_upward_rounded,
                          color: Colors.white,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Bottom sheet to paste the Groq API key and pick a model.
Future<void> showAiSettings({VoidCallback? onSaved}) {
  final g = GroqService.to;
  final keyC = TextEditingController(
    text: g.usingBuildKey ? '' : (g.hasKey ? g.apiKey : ''),
  );
  var model = g.model;
  var obscure = true;
  String? status;
  var testing = false;
  return Get.bottomSheet(
    StatefulBuilder(
      builder: (context, set) {
        final theme = Theme.of(context);
        return Container(
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            20 + MediaQuery.of(context).viewInsets.bottom,
          ),
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('AI settings'.tr, style: theme.textTheme.titleLarge),
                  const SizedBox(height: 6),
                  Text(
                    'Noor uses Groq\'s free API. Sign in at console.groq.com, open API Keys, create a key and paste it below. It is stored only on this phone.'
                        .tr,
                    style: theme.textTheme.bodySmall,
                  ),
                  if (g.usingBuildKey) ...[
                    const SizedBox(height: 8),
                    Text(
                      'A built-in key is active. Paste your own to replace it.'
                          .tr,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  TextField(
                    controller: keyC,
                    obscureText: obscure,
                    autocorrect: false,
                    enableSuggestions: false,
                    decoration: InputDecoration(
                      labelText: 'Groq API key'.tr,
                      hintText: GroqService.keyHint,
                      prefixIcon: const Icon(Icons.key_rounded),
                      suffixIcon: IconButton(
                        icon: Icon(
                          obscure
                              ? Icons.visibility_rounded
                              : Icons.visibility_off_rounded,
                        ),
                        onPressed: () => set(() => obscure = !obscure),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: model,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: 'Model'.tr,
                      prefixIcon: Icon(Icons.memory_rounded),
                    ),
                    items: [
                      for (final e in GroqService.models.entries)
                        DropdownMenuItem(value: e.key, child: Text(e.value)),
                    ],
                    onChanged: (v) => set(() => model = v ?? model),
                  ),
                  if (status != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      status!,
                      style: TextStyle(
                        color: status!.startsWith('✓')
                            ? theme.colorScheme.primary
                            : theme.colorScheme.error,
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: testing
                              ? null
                              : () async {
                                  await g.saveKey(keyC.text);
                                  await g.saveModel(model);
                                  set(() {
                                    testing = true;
                                    status = 'Testing…'.tr;
                                  });
                                  final err = await g.testKey();
                                  set(() {
                                    testing = false;
                                    status =
                                        err ??
                                        '✓ Key works. You can start chatting.'
                                            .tr;
                                  });
                                  onSaved?.call();
                                },
                          child: Text('Test key'.tr),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton(
                          onPressed: () async {
                            await g.saveKey(keyC.text);
                            await g.saveModel(model);
                            onSaved?.call();
                            Get.back();
                          },
                          child: Text('Save'.tr),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    ),
    isScrollControlled: true,
  );
}

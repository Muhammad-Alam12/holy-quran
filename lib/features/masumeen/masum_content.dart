import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../app/routes/app_routes.dart';
import '../../core/i18n/l10n.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_fonts.dart';
import '../../core/widgets/ui_kit.dart';
import '../duas/data/dua_models.dart';
import '../duas/presentation/controllers/duas_controller.dart';

/// One library text listed under a Masoom, with the reason it is there.
class MasumText {
  const MasumText(this.j);
  final Map<String, dynamic> j;

  int get id => (j['id'] as num).toInt();

  /// ziyarat | narrated | about
  String get relation => j['relation'] as String;
  String get basis => j['basis'] as String;
  String? get basisBook => j['basis_book'] as String?;

  /// The basis in the UI language.
  String get basisText {
    final b = L10n.data(basis);
    final book = basisBook;
    return book == null ? b : '$b (${L10n.data(book)})';
  }
}

/// assets/data/masum_content.json: duas, ziyarat and munajat of the
/// library by the 14 Masumeen (an additional view; categories unchanged).
class MasumContent {
  MasumContent._();

  static const asset = 'assets/data/masum_content.json';

  /// Prophet, Lady Fatima, then the 12 Imams.
  static const order = [
    'prophet',
    'fatima',
    'ali',
    'hasan',
    'husayn',
    'sajjad',
    'baqir',
    'sadiq',
    'kazim',
    'rida',
    'jawad',
    'hadi',
    'askari',
    'mahdi',
  ];

  /// Position of each key in assets/data/masumeen.json (`order`).
  static const masumeenOrder = {
    'prophet': 1,
    'ali': 2,
    'fatima': 3,
    'hasan': 4,
    'husayn': 5,
    'sajjad': 6,
    'baqir': 7,
    'sadiq': 8,
    'kazim': 9,
    'rida': 10,
    'jawad': 11,
    'hadi': 12,
    'askari': 13,
    'mahdi': 14,
  };

  static String? keyForOrder(int order) {
    for (final e in masumeenOrder.entries) {
      if (e.value == order) return e.key;
    }
    return null;
  }

  static Map<String, List<MasumText>>? _items;

  static Future<Map<String, List<MasumText>>> load([
    AssetBundle? bundle,
  ]) async {
    if (_items != null) return _items!;
    final j = jsonDecode(
      await (bundle ?? rootBundle).loadString(asset),
    ) as Map<String, dynamic>;
    final items = j['items'] as Map<String, dynamic>;
    return _items = {
      for (final k in order)
        k: [
          for (final e in (items[k] as List? ?? const []))
            MasumText(e as Map<String, dynamic>),
        ],
    };
  }

  static void reset() => _items = null;
}

/// "Ziyarat", "Duas & munajat narrated from them", "Recited for them".
String relationTitle(String r) => switch (r) {
  'ziyarat' => 'Ziyarat'.tr,
  'narrated' => 'Duas & munajat narrated from them'.tr,
  _ => 'Recited for them'.tr,
};

/// The texts of one Masoom grouped by relation; used on the Masoom's
/// detail page and in the "By Masoom" view.
class MasumTextsSection extends StatelessWidget {
  const MasumTextsSection({super.key, required this.masumKey});
  final String masumKey;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, List<MasumText>>>(
      future: MasumContent.load(),
      builder: (context, snap) {
        if (!snap.hasData) return const SizedBox.shrink();
        final list = snap.data![masumKey] ?? const <MasumText>[];
        if (list.isEmpty) return const SizedBox.shrink();
        final duas = Get.isRegistered<DuasController>()
            ? Get.find<DuasController>()
            : null;
        Widget sections() => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final r in const ['ziyarat', 'narrated', 'about'])
              if (list.any((t) => t.relation == r))
                SectionCard(
                  title: relationTitle(r),
                  icon: r == 'ziyarat'
                      ? Icons.mosque_rounded
                      : Icons.volunteer_activism_rounded,
                  children: [
                    for (final t in list.where((t) => t.relation == r))
                      _MasumTextTile(text: t, info: duas?.byId(t.id)),
                  ],
                ),
          ],
        );
        // The dua index may still be loading when this opens (e.g. straight
        // from a Masoom's page after a cold start): rebuild when it arrives
        // so tiles show their titles instead of "#id".
        if (duas == null) return sections();
        return Obx(() {
          duas.all.length;
          return sections();
        });
      },
    );
  }
}

class _MasumTextTile extends StatelessWidget {
  const _MasumTextTile({required this.text, required this.info});
  final MasumText text;
  final DuaInfo? info;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListTile(
      title: Text(
        info?.title ?? '#${text.id}',
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (info?.nameArabic != null)
            Text(
              info!.nameArabic!,
              textDirection: TextDirection.rtl,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontFamily: AppFonts.arabic),
            ),
          Text(
            text.basisText,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
            ),
          ),
        ],
      ),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: () => Get.toNamed(AppRoutes.duaReader, arguments: {'id': text.id}),
    );
  }
}

/// "By Masoom": the 14 Masumeen in order, each with the number of texts;
/// tapping one opens its texts. Opened with a key it shows that Masoom.
class ByMasumPage extends StatelessWidget {
  const ByMasumPage({super.key});

  @override
  Widget build(BuildContext context) {
    final key = Get.arguments as String?;
    if (key != null) {
      final name = L10n.maybe(DuaMeta.masumNames[key]) ?? key;
      return Scaffold(
        appBar: AppBar(title: Text(name)),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          children: [MasumTextsSection(masumKey: key)],
        ),
      );
    }
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text('Duas & ziyarat by Masoom'.tr)),
      body: FutureBuilder<Map<String, List<MasumText>>>(
        future: MasumContent.load(),
        builder: (context, snap) {
          // v1.3.1: a damaged data file shows a message, not a spinner
          // that never ends.
          if (snap.hasError) {
            return EmptyState.error(message: 'Could not load this section.'.tr);
          }
          if (!snap.hasData) return const LoadingView();
          final m = snap.data!;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 4, 4, 10),
                child: Text(
                  'Texts of the library listed under each of the 14 Masumeen, only where the source says so. Every text also stays in its own section.'
                      .tr,
                  style: theme.textTheme.bodySmall,
                ),
              ),
              for (var i = 0; i < MasumContent.order.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: PremiumCard(
                    padding: EdgeInsets.zero,
                    onTap: () => Get.toNamed(
                      AppRoutes.byMasum,
                      arguments: MasumContent.order[i],
                      preventDuplicates: false,
                    ),
                    child: ListTile(
                      leading: StarNumber(i + 1, size: 42),
                      title: Text(
                        L10n.maybe(DuaMeta.masumNames[MasumContent.order[i]]) ??
                            '',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        '@n texts'.trParams({
                          'n': '${m[MasumContent.order[i]]?.length ?? 0}',
                        }),
                      ),
                      trailing: const Icon(
                        Icons.chevron_right_rounded,
                        color: AppColors.accent,
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

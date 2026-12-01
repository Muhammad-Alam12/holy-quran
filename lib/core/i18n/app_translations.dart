import 'package:get/get.dart';

import 'urdu_strings.dart';

/// UI strings. Keys are the English text; English needs no map because a
/// missing key falls back to the key itself. Religious texts are never
/// translated here.
class AppTranslations extends Translations {
  @override
  Map<String, Map<String, String>> get keys => {
        'en_US': const {},
        'ur_PK': urduStrings,
      };
}

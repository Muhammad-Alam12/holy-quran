import 'package:get/get.dart';

import 'urdu_content.dart';
import 'urdu_strings.dart';

/// The app's single localisation table (GetX `Translations`, used through
/// `.tr` / `.trParams`). Keys are the English text: English needs no map
/// because a missing key falls back to the key itself.
///
/// * [urduStrings]: interface strings.
/// * [urduContent]: generated Urdu for text that comes from the bundled data
///   (titles, source details, rubrics, calendar, biographies).
///
/// Recited Arabic and the published Urdu translations of the Quran, duas and
/// ziyarat are never translated here; they are shown from the data as is.
class AppTranslations extends Translations {
  static final Map<String, String> urdu = {...urduContent, ...urduStrings};

  /// Id-style keys whose English differs from the key itself.
  static const Map<String, String> english = {
    'language.en': 'English',
    'language.ur': 'Urdu',
    'compass.N': 'N',
    'compass.E': 'E',
    'compass.S': 'S',
    'compass.W': 'W',
    'list.comma': ',',
    'daypart.morning': 'AM',
    'daypart.noon': 'PM',
    'daypart.afternoon': 'PM',
    'daypart.evening': 'PM',
    'daypart.night': 'PM',
  };

  @override
  Map<String, Map<String, String>> get keys => {
    'en_US': english,
    'ur_PK': urdu,
  };
}

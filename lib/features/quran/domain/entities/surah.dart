import 'ayah.dart';
import 'surah_info.dart';

class Surah {
  const Surah({
    required this.info,
    required this.ayahs,
    required this.translationLang,
  });

  final SurahInfo info;
  final List<Ayah> ayahs;

  /// Language code the [Ayah.translation] fields came from.
  final String translationLang;
}

import 'ayah.dart';
import 'surah_info.dart';

enum AyahMatchField { reference, arabic, translation, transliteration }

class AyahSearchResult {
  const AyahSearchResult({
    required this.surah,
    required this.ayah,
    required this.field,
  });

  final SurahInfo surah;
  final Ayah ayah;
  final AyahMatchField field;
}

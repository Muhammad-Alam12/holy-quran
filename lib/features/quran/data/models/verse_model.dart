/// Maps one verse object:
/// {"id":1,"text":"<Arabic>","transliteration":"...","translation":"..."}
/// The Arabic `text` is kept byte-for-byte as provided.
class VerseModel {
  const VerseModel({
    required this.id,
    required this.text,
    this.transliteration,
    this.translation,
  });

  final int id;
  final String text;
  final String? transliteration;
  final String? translation;

  factory VerseModel.fromJson(Map<String, dynamic> json) {
    return VerseModel(
      id: json['id'] as int,
      text: json['text'] as String,
      transliteration: json['transliteration'] as String?,
      translation: json['translation'] as String?,
    );
  }
}

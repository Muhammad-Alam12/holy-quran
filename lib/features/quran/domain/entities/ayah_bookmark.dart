class AyahBookmark {
  const AyahBookmark({
    required this.surahId,
    required this.ayahId,
    required this.createdAt,
  });

  final int surahId;
  final int ayahId;
  final DateTime createdAt;

  String get key => '$surahId:$ayahId';
}

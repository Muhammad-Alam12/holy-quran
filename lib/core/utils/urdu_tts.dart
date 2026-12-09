/// One piece of speech: [text] read with the voice for [language].
class SpeechPart {
  const SpeechPart(this.language, this.text);
  final String language;
  final String text;

  @override
  bool operator ==(Object other) =>
      other is SpeechPart && other.language == language && other.text == text;

  @override
  int get hashCode => Object.hash(language, text);

  @override
  String toString() => '$language: $text';
}

/// Prepares Urdu (translation, explanation) text for text-to-speech.
///
/// The displayed text is never changed; this only builds what is spoken:
///  * honorific signs the engine skips or misreads are read out in full:
///    محمدؐ → "محمد صلی اللہ علیہ وآلہ وسلم", زکریاؑ → "زکریا علیہ السلام",
///    ؓ → "رضی اللہ عنہ", ؒ → "رحمۃ اللہ علیہ", ﷺ, ﷻ, ﷲ;
///  * the Muqatta'at at the start of a translation (الف لام میم، ح م،
///    ک، ہ، ی، ع، ص، طٰہٰ، یٰس، ق، ن) are spelled with full letter names
///    (کاف ہا یا عین صاد), so they are not read as one word ("alam");
///  * Arabic words or phrases inside the Urdu (Quranic words such as
///    رَاعِنَا, ٱللَّهِ, a quoted dua) are split out and read with the Arabic
///    voice, with Arabic pronunciation, while the Urdu is read with the
///    Urdu voice.
class UrduTts {
  UrduTts._();

  static const _salawat = ' صلی اللہ علیہ وآلہ وسلم ';
  static const _honorifics = <String, String>{
    '\u0610': _salawat, // ؐ
    '\uFDFA': _salawat, // ﷺ
    '\u0611': ' علیہ السلام ', // ؑ
    '\u0613': ' رضی اللہ عنہ ', // ؓ
    '\u0612': ' رحمۃ اللہ علیہ ', // ؒ
    '\uFDFB': ' جل جلالہ ', // ﷻ
    '\uFDF2': 'اللہ', // ﷲ
  };

  /// Urdu names of the Muqatta'at letters (Urdu and Arabic letter forms).
  static const _letterNames = <String, String>{
    'ا': 'الف',
    'الف': 'الف',
    'ل': 'لام',
    'م': 'میم',
    'ص': 'صاد',
    'ر': 'را',
    'ک': 'کاف',
    'ك': 'کاف',
    'ہ': 'ہا',
    'ه': 'ہا',
    'ھ': 'ہا',
    'ی': 'یا',
    'ي': 'یا',
    'ع': 'عین',
    'ط': 'طا',
    'س': 'سین',
    'ح': 'حا',
    'ق': 'قاف',
    'ن': 'نون',
  };

  /// Groups written as one word in Urdu translations.
  static const _groups = <String, String>{
    'الم': 'الف لام میم',
    'المص': 'الف لام میم صاد',
    'الر': 'الف لام را',
    'المر': 'الف لام میم را',
    'طہ': 'طا ہا',
    'طه': 'طا ہا',
    'یس': 'یا سین',
    'يس': 'یا سین',
    'طسم': 'طا سین میم',
    'طس': 'طا سین',
    'حم': 'حا میم',
    'عسق': 'عین سین قاف',
    'کہیعص': 'کاف ہا یا عین صاد',
  };

  static final _marks = RegExp('[\u064B-\u065F\u0670\u0640]');
  static final _space = RegExp(r'\s+');

  /// Letters / signs that only occur in Arabic, not in Urdu spelling:
  /// Arabic yaa and kaaf, ta marbuta, alif maqsura, alif wasla, Quranic
  /// sukun and small high signs, sukun.
  static final _arabicOnly = RegExp(
    '[\u064A\u0643\u0629\u0649\u0671\u06E1\u0652\u06D6-\u06DC\u08F0-\u08F2]',
  );

  /// Urdu-only letters: a word with one of these is never Arabic.
  static final _urduOnly = RegExp(
    '[\u0679\u0688\u0691\u06BA\u06D2\u06D3\u06C1\u06BE\u067E\u0686\u0698\u06AF\u06CC\u06A9]',
  );

  static final _shortVowels = RegExp('[\u064E\u064F\u0650]');

  /// True for a word written in Arabic (not Urdu) spelling: it has an
  /// Arabic-only letter or sign, or is fully vowelled (two or more short
  /// vowels, as in رَاعِنَا), and no Urdu-only letter.
  static bool isArabicWord(String w) {
    if (_urduOnly.hasMatch(w)) return false;
    return _arabicOnly.hasMatch(w) || _shortVowels.allMatches(w).length >= 2;
  }

  /// Reads honorific signs out in full.
  static String expandHonorifics(String text) {
    var t = text;
    _honorifics.forEach((k, v) => t = t.replaceAll(k, v));
    return t.replaceAll(_space, ' ').trim();
  }

  /// Spells the Muqatta'at that open a translation ("ح م" → "حا میم").
  static String expandMuqattaat(String text) {
    final t = text.trim();
    // Tokens: words, with the Urdu/Arabic comma kept as a separator.
    final tokens = t.split(_space);
    final out = <String>[];
    var i = 0;
    for (; i < tokens.length && i < 6; i++) {
      final raw = tokens[i];
      final comma = raw.endsWith('،') || raw.endsWith(',');
      final core = raw
          .replaceAll(RegExp('[،,]'), '')
          .replaceAll(_marks, '')
          .trim();
      if (core.isEmpty) break;
      String? spoken;
      if (_letterNames.containsKey(core)) {
        // A single letter alone; "و" (and) is never one of them.
        spoken = _letterNames[core];
      } else if (i == 0 && _groups.containsKey(core)) {
        // A whole group as one word, only when it opens the text and
        // stands alone or is followed by a comma / the end (الم vs. the
        // Urdu word الم "pain" inside a sentence).
        if (tokens.length == 1 || comma) spoken = _groups[core];
      }
      if (spoken == null) break;
      out.add(comma ? '$spoken،' : spoken);
    }
    if (out.isEmpty) return t;
    // Only a real Muqatta'at opening: a single letter must be followed by
    // another letter, a comma, or be the whole text (ق، قسم ہے… / ح م).
    final singleLetterOnly =
        out.length == 1 &&
        _letterNames.containsKey(
          tokens[0].replaceAll(RegExp('[،,]'), '').replaceAll(_marks, ''),
        ) &&
        !tokens[0].contains(RegExp('[،,]')) &&
        tokens.length > 1;
    if (singleLetterOnly) return t;
    return [...out, ...tokens.sublist(i)].join(' ');
  }

  /// Splits [text] into Urdu and Arabic parts, each ready for its voice.
  static List<SpeechPart> parts(String text, {String urdu = 'ur-PK'}) {
    final t = expandMuqattaat(expandHonorifics(text))
        .replaceAll('\u0640', '')
        .replaceAll(RegExp('["“”«»]'), ' ')
        .replaceAll(_space, ' ')
        .trim();
    if (t.isEmpty) return const [];
    final out = <SpeechPart>[];
    final buf = StringBuffer();
    var bufArabic = false;
    void flush() {
      final s = buf.toString().trim();
      if (s.isNotEmpty) {
        out.add(SpeechPart(bufArabic ? 'ar-SA' : urdu, s));
      }
      buf.clear();
    }

    for (final w in t.split(' ')) {
      final arabic = isArabicWord(w);
      if (buf.isNotEmpty && arabic != bufArabic) flush();
      bufArabic = arabic;
      if (buf.isNotEmpty) buf.write(' ');
      buf.write(w);
    }
    flush();
    return out;
  }
}

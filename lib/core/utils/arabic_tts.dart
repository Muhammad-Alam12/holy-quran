/// Prepares Arabic (Quran, dua) text for the phone's text-to-speech engine.
///
/// The displayed text is never changed; this only builds the string that is
/// spoken. It
///  * removes ayah-end markers, ayah numbers and waqf / recitation signs
///    (ۖ ۗ ۚ ۛ ۘ ۙ ۜ ۝ ۞ ۩, small high/low letters) that engines read aloud or
///    stumble on,
///  * normalises Uthmani spellings engines do not know (ٱ → ا, Quranic
///    sukun ۡ → ْ),
///  * applies the pausal form (waqf) to the last word of every segment
///    (each ayah, each selected phrase): a final short vowel or kasra/damma
///    tanween becomes sukun (ٱلرَّحِيمِ → ٱلرَّحِيمْ, read "ar-raheem"),
///    fatha tanween becomes a long "aa" (عَلِيمًا → عَلِيمَا), and a final
///    ta marbuta becomes a stopped ha (رَحْمَةً → رَحْمَهْ). Long vowels stay.
///  * spells out the Huroof al-Muqatta'at (disjoined letters) the way they
///    are recited: الٓمٓ → "Alif Laam Meem" (أَلِفْ لَامْ مِيمْ), not "alam";
///    كٓهيعٓصٓ → "Kaaf Haa Yaa 'Ayn Saad", طه → "Taa Haa", يسٓ → "Yaa Seen".
///  * turns the small waw / yaa of Uthmani script (هُۥ، بِهِۦ) into real
///    long vowels and the open tanween signs (ٗ ٘ ٖ) into normal tanween,
///    so the engine lengthens and nunates them as recited.
class ArabicTts {
  ArabicTts._();

  static const _fatha = '\u064E';
  static const _damma = '\u064F';
  static const _kasra = '\u0650';
  static const _fathatan = '\u064B';
  static const _dammatan = '\u064C';
  static const _kasratan = '\u064D';
  static const _sukun = '\u0652';
  static const _alif = '\u0627';
  static const _taMarbuta = '\u0629';
  static const _ha = '\u0647';

  /// Ayah-end sign followed by its (Arabic-Indic or Western) number.
  static final _ayahEnd = RegExp(
    r'[\u06DD\u06DE][\s\u0660-\u0669\u06F0-\u06F90-9]*',
  );

  /// Stand-alone ayah numbers (Arabic-Indic, Persian or Western digits).
  static final _numbers = RegExp(
    r'[\u0660-\u0669\u06F0-\u06F9]+|\(\s*\d+\s*\)|\b\d+\b',
  );

  /// Waqf marks and other Quranic annotation signs that are not spoken.
  static final _signs = RegExp(
    '[\u0610-\u061A\u06D6-\u06DC\u06DF-\u06E4\u06E7-\u06ED\u06E5\u06E6\u08D3-\u08E1]',
  );

  static final _harakat = RegExp('[\u064B-\u0652\u0670\u0653-\u0655]');
  static final _space = RegExp(r'\s+');

  static bool _isMark(String ch) => _harakat.hasMatch(ch);

  /// Recited names of the 14 letters used in the Muqatta'at.
  static const Map<String, String> letterNames = {
    'ا': 'أَلِفْ',
    'ل': 'لَامْ',
    'م': 'مِيمْ',
    'ص': 'صَادْ',
    'ر': 'رَا',
    'ك': 'كَافْ',
    'ه': 'هَا',
    'ي': 'يَا',
    'ع': 'عَيْنْ',
    'ط': 'طَا',
    'س': 'سِينْ',
    'ح': 'حَا',
    'ق': 'قَافْ',
    'ن': 'نُونْ',
  };

  /// Every Muqatta'at group in the Quran (letters only, marks removed).
  static const Set<String> muqattaat = {
    'الم', 'المص', 'الر', 'المر', 'كهيعص', 'طه', 'طسم', 'طس', //
    'يس', 'ص', 'حم', 'عسق', 'ق', 'ن',
  };

  /// Real vowel signs; a Muqatta'at group carries none of them (only the
  /// maddah ٓ), which tells it apart from an ordinary word such as أَلَمْ.
  static final _vowelSigns = RegExp('[\u064B-\u0652\u06E1\u08F0-\u08F2]');
  static final _allMarks = RegExp(
    '[\u064B-\u065F\u0670\u06D6-\u06ED\u08D3-\u08FF\u0610-\u061A\u0640]',
  );

  /// Spoken form of [word] when it is a Muqatta'at group, else null.
  /// [first] is true for the first word of an ayah/segment: there a group
  /// written without the maddah (طه، يس) is recognised too.
  static String? spellMuqattaat(String word, {bool first = false}) {
    if (word.isEmpty || _vowelSigns.hasMatch(word)) return null;
    final letters = word.replaceAll(_allMarks, '').replaceAll('\u0649', 'ي');
    if (!muqattaat.contains(letters)) return null;
    final hasMaddah = word.contains('\u0653');
    if (!hasMaddah && !first) return null;
    return letters.split('').map((c) => letterNames[c]!).join(' ');
  }

  /// Replaces Muqatta'at groups in [segment] by their recited spelling.
  static String expandMuqattaat(String segment) {
    final words = segment.trim().split(_space);
    for (var i = 0; i < words.length; i++) {
      // Groups only open an ayah (الٓمٓ، حمٓ / عٓسٓقٓ), at most two words in.
      if (i > 1) break;
      final spelled = spellMuqattaat(words[i], first: i == 0);
      if (spelled == null) break;
      words[i] = spelled;
    }
    return words.join(' ');
  }

  /// Removes markers and normalises Uthmani letters (no pausal change).
  static String clean(String text) {
    var t = text
        .replaceAll(_ayahEnd, ' ')
        // Uthmani small waw / small yaa = a long vowel that is recited.
        .replaceAll('\u06E5', '\u0648')
        .replaceAll('\u06E6', '\u064A')
        // Open (Uthmani) tanween → standard tanween.
        .replaceAll('\u08F0', _fathatan)
        .replaceAll('\u08F1', _dammatan)
        .replaceAll('\u08F2', _kasratan)
        .replaceAll('\u06E1', _sukun) // Quranic sukun → standard sukun
        .replaceAll('\u0671', _alif) // alif wasla
        .replaceAll(_signs, '')
        .replaceAll(_numbers, ' ')
        .replaceAll('\u0640', ''); // tatweel
    // Brackets/ornaments left around removed numbers.
    t = t.replaceAll(RegExp('[\uFD3E\uFD3F()\\[\\]]'), ' ');
    return t.replaceAll(_space, ' ').trim();
  }

  /// Pausal (waqf) form of one word.
  static String pausal(String word) {
    if (word.isEmpty) return word;
    // Split into base letters and the marks after each one.
    final chars = word.split('');
    var i = chars.length - 1;
    // Trailing marks belong to the last letter (or to a final alif after
    // fathatan).
    while (i >= 0 && _isMark(chars[i])) {
      i--;
    }
    if (i < 0) return word;
    final lastLetter = chars[i];
    final trailing = chars.sublist(i + 1).join();
    final head = chars.sublist(0, i).join();

    // Fatha tanween written before a final alif or alif maqsura:
    // ...مًا / ...مًى → ...مَا (long "aa").
    if ((lastLetter == _alif || lastLetter == '\u0649') &&
        head.contains(_fathatan)) {
      // Find the fathatan on the previous letter cluster.
      final h = head.lastIndexOf(_fathatan);
      final between = head.substring(h + 1);
      if (!between.split('').any((c) => !_isMark(c))) {
        return '${head.substring(0, h)}$_fatha$between$_alif';
      }
    }

    // Fatha tanween on the last letter (اً, ءً, ةً, or written without alif).
    if (trailing.contains(_fathatan)) {
      final marks = trailing.replaceAll(_fathatan, '');
      if (lastLetter == _taMarbuta) return '$head$_ha$_sukun';
      if (lastLetter == _alif) return '$head$_alif$marks';
      return '$head$lastLetter$marks$_fatha$_alif';
    }

    // Ta marbuta at the end → stopped ha.
    if (lastLetter == _taMarbuta) return '$head$_ha$_sukun';

    // Long vowel letters stay as they are (العُلَى، قَالُوا، فِي).
    final vowelLetters = {_alif, '\u0648', '\u064A', '\u0649'};
    final hasShortVowel = trailing.contains(
      RegExp('[$_fatha$_damma$_kasra$_dammatan$_kasratan]'),
    );
    if (vowelLetters.contains(lastLetter) && !hasShortVowel) return word;

    if (hasShortVowel) {
      final kept = trailing.replaceAll(
        RegExp('[$_fatha$_damma$_kasra$_dammatan$_kasratan$_sukun]'),
        '',
      );
      // Shadda stays (الحَقِّ → الحَقّْ); then the stop.
      return '$head$lastLetter$kept$_sukun';
    }
    return word;
  }

  /// Applies [pausal] to the last word of [segment].
  static String pausalLastWord(String segment) {
    final words = segment.trim().split(_space);
    if (words.isEmpty || words.last.isEmpty) return segment.trim();
    words[words.length - 1] = pausal(words.last);
    return words.join(' ');
  }

  /// Splits [text] into spoken segments (one per ayah, line or sentence),
  /// each cleaned and ending in its pausal form. Speak them one by one with
  /// a short silence in between.
  ///
  /// v1.7.1: inside an ayah the reader stops where the mushaf marks a stop
  /// (ۘ lazim, ۗ stop preferred, ۚ permissible, ۜ saktah): the word before
  /// the sign takes its pausal form and a comma gives the engine a natural
  /// breath. Over ۖ ۙ ۛ it continues (wasl). Tajweed the engine cannot see
  /// in plain Arabic (iqlab, idgham, silent letters, the small yaa / noon)
  /// is written out first by [tajweed].
  static List<String> segments(String text) {
    final parts = <String>[];
    final ayat = text.split(
      RegExp(r'[\u06DD\u06DE][\s\u0660-\u0669\u06F0-\u06F90-9]*|\n+|[.۔؟!]'),
    );
    for (final ayah in ayat) {
      final phrases = expandMuqattaat(ayah)
          .split(_stopSigns)
          .map((p) => pausalLastWord(assimilate(clean(tajweed(p)))))
          .where((p) => p.isNotEmpty)
          .toList();
      if (phrases.isNotEmpty) parts.add(phrases.join('، '));
    }
    return parts;
  }

  /// Waqf signs where the reader stops (lazim, qili, jaiz, saktah).
  static final _stopSigns = RegExp('[\u06D7\u06D8\u06DA\u06DC]');

  /// Uthmani signs that change how a word is read, written out as plain
  /// Arabic the engine pronounces correctly (Hafs 'an 'Asim, as marked in
  /// the bundled mushaf text). Works on one phrase (up to a stop).
  ///  * ۧ small yaa → ي (ٱلنَّبِيِّـۧنَ = an-nabiyyeena), ۨ small noon → ن.
  ///  * iqlab: نۢ / tanween + ۢ or ۭ before ب → مْ (مِنۢ بَعۡدِ = mim ba'di,
  ///    سَمِيعُۢ بَصِيرٌ = samee'um baseer).
  ///  * ۟ (always silent) drops its letter; ۠ (silent in wasl, read at a
  ///    stop: أَنَا۠) drops its letter except on the phrase's last word.
  ///  * madd silah at a stop: a final هُۥ / هِۦ becomes هْ.
  ///  * ۤ small high madda → maddah ٓ.
  static String tajweed(String phrase) {
    final t = phrase
        .replaceAll('\u06E7', '\u064A')
        .replaceAll('\u06E8', '\u0646')
        .replaceAll('\u06E4', '\u0653')
        .replaceAll(RegExp('.\u06DF'), '');
    final words = t.trim().split(_space);
    for (var i = 0; i < words.length; i++) {
      if (i < words.length - 1) {
        words[i] = words[i]
            .replaceAll('\u0646\u06E2', '\u0645$_sukun')
            .replaceAll(RegExp('[\u06E2\u06ED]'), '\u0645$_sukun')
            .replaceAll(RegExp('.\u06E0'), '');
      } else {
        // At the stop: no iqlab (nothing follows), the ۠ letter is read,
        // and madd silah is dropped.
        words[i] = words[i]
            .replaceAll(RegExp('[\u06E2\u06ED]'), '')
            .replaceAll('\u06E0', '')
            .replaceAllMapped(
              RegExp('(\u0647)[\u064F\u0650][\u06E5\u06E6]\u0653?\$'),
              (m) => '${m[1]}$_sukun',
            );
      }
    }
    return words.join(' ');
  }

  static const _idghamLetters = 'يرملون';
  static const _vowelLetters = 'اويىٰ';

  /// Idgham across words, as the mushaf marks it: a final letter with no
  /// vowel or sukun (or a tanween) followed by a word whose first letter
  /// carries shadda is merged into it and the two words are joined, so the
  /// engine reads one sound (مِن رَّبِّهِمۡ → مِرَّبِّهِمْ "mir-rabbihim",
  /// غَفُورٌ رَّحِيمٌ → غَفُورُرَّحِيمٌ, لَهُم مَّا → لَهُمَّا,
  /// قُل رَّبِّ → قُرَّبِّ, قَد تَّبَيَّنَ → قَتَّبَيَّنَ). Without shadda
  /// (izhar, ikhfa, idgham naqis) nothing changes. Works on cleaned text.
  static String assimilate(String phrase) {
    final words = phrase.trim().split(_space);
    if (words.length < 2) return phrase.trim();
    final out = <String>[words.first];
    for (var i = 1; i < words.length; i++) {
      final next = words[i];
      final prev = out.last;
      final merged = _merge(prev, next);
      if (merged != null) {
        out[out.length - 1] = merged;
      } else {
        out.add(next);
      }
    }
    return out.join(' ');
  }

  static String? _merge(String prev, String next) {
    if (prev.isEmpty || next.length < 2) return null;
    // First letter of next and the marks after it.
    var j = 1;
    while (j < next.length && _isMark(next[j])) {
      j++;
    }
    final firstMarks = next.substring(1, j);
    if (!firstMarks.contains('\u0651')) return null;
    final first = next[0];

    // Tanween → short vowel, then join (idgham of tanween).
    final tanween = RegExp(
      '([\u064B\u064C\u064D])([^\u0621-\u064A]*)([\u0627\u0649]?)\$',
    );
    final m = tanween.firstMatch(prev);
    if (m != null && _idghamLetters.contains(first)) {
      final vowel = switch (m[1]) {
        '\u064B' => _fatha,
        '\u064C' => _damma,
        _ => _kasra,
      };
      final head = prev.substring(0, m.start);
      final h = head.endsWith(_taMarbuta)
          ? '${head.substring(0, head.length - 1)}\u062A'
          : head;
      return '$h$vowel${m[2]}$next';
    }

    // A bare final consonant (no vowel, no sukun) merges into next.
    final lastCh = prev[prev.length - 1];
    if (_isMark(lastCh)) return null;
    if (_vowelLetters.contains(lastCh) || lastCh == _taMarbuta) return null;
    if (!RegExp('[\u0628-\u064A]').hasMatch(lastCh)) return null;
    return '${prev.substring(0, prev.length - 1)}$next';
  }

  /// One string ready for the engine (segments joined with a pause comma).
  static String prepare(String text) => segments(text).join('، ');
}

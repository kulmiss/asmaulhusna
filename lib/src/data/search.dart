import 'divine_name.dart';

final _arabicMarks = RegExp('[ؐ-ًؚ-ٰٟۖ-ۭـ]');
final _alifForms = RegExp('[ٱأإآا]');
final _notLetters = RegExp(r"[\s\-'’`ʿʾ‘.,()]");

const _latinFold = {
  'ā': 'a',
  'á': 'a',
  'à': 'a',
  'â': 'a',
  'ī': 'i',
  'í': 'i',
  'ū': 'u',
  'ú': 'u',
  'ḥ': 'h',
  'ṣ': 's',
  'ḍ': 'd',
  'ṭ': 't',
  'ẓ': 'z',
  'ḏ': 'dh',
  'ṯ': 'th',
  'ġ': 'gh',
  'ē': 'e',
  'ō': 'o',
};

/// Folds Arabic text for search: no tashkeel and no long-alif letters (the
/// Quran script often writes long alif as a small mark), ى = ي.
String foldArabic(String input) => input
    .replaceAll(_arabicMarks, '')
    .replaceAll(_alifForms, '')
    .replaceAll('ى', 'ي')
    .replaceAll(_notLetters, '');

/// Folds Latin text for search: lower case, no accents, no spaces/hyphens,
/// so "ar rahman", "Ar-Raḥmān" and "arrahman" all match.
String foldLatin(String input) {
  final lower = input.toLowerCase();
  final out = StringBuffer();
  for (final rune in lower.runes) {
    final ch = String.fromCharCode(rune);
    out.write(_latinFold[ch] ?? ch);
  }
  return out.toString().replaceAll(_notLetters, '');
}

/// Returns the names that match [query], in list order.
///
/// Meanings are searched in English and, when given, in [meaningOf]'s
/// language (for example Somali).
List<DivineName> searchNames(
  List<DivineName> names,
  String query, {
  String Function(DivineName)? meaningOf,
}) {
  final q = query.trim();
  if (q.isEmpty) return names;
  final number = int.tryParse(q);
  if (number != null) {
    return [
      for (final n in names)
        if (n.id == number) n,
    ];
  }
  final arabicQuery = foldArabic(q);
  final latinQuery = foldLatin(q);
  return [
    for (final n in names)
      if ((arabicQuery.isNotEmpty && foldArabic(n.arabic).contains(arabicQuery)) ||
          (latinQuery.isNotEmpty &&
              (foldLatin(n.transliteration).contains(latinQuery) ||
                  foldLatin(n.meaning).contains(latinQuery) ||
                  (meaningOf != null && foldLatin(meaningOf(n)).contains(latinQuery)))))
        n,
  ];
}

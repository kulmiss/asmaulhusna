/// Fixed text in the app, the same in every language. Religious text here is copied verbatim and has a
/// test that checks it against the bundled source.
abstract final class AppText {
  static const appName = 'Asmaul Husna';

  /// "Al-Asmā' al-Ḥusnā", two words copied verbatim from Tanzil Uthmani,
  /// Quran 59:24 (also in 7:180).
  static const titleArabic = 'ٱلْأَسْمَآءُ ٱلْحُسْنَىٰ';
  static const titleArabicRef = '59:24';

  // Everything else the app shows is in lib/l10n/app_en.arb and app_so.arb.
}

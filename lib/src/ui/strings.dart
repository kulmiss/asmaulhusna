/// Fixed text in the app. Religious text here is copied verbatim and has a
/// test that checks it against the bundled source.
abstract final class AppText {
  static const appName = 'Asmaul Husna';

  /// "Al-Asmā' al-Ḥusnā", two words copied verbatim from Tanzil Uthmani,
  /// Quran 59:24 (also in 7:180).
  static const titleArabic = 'ٱلْأَسْمَآءُ ٱلْحُسْنَىٰ';
  static const titleArabicRef = '59:24';

  static const reviewBanner = 'Draft content. The owner is still checking every name.';
  static const needsReview = 'NEEDS REVIEW';
  static const tanzilCredit = 'Quran text: Tanzil Project (tanzil.net), CC BY 3.0, used verbatim.';
}

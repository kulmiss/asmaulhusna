import 'package:flutter/foundation.dart';

/// Review state of a content row. Only the owner can approve content.
enum ReviewStatus {
  needsReview('needs_review'),
  approved('approved');

  const ReviewStatus(this.code);

  final String code;

  static ReviewStatus parse(String code) => ReviewStatus.values.firstWhere(
    (s) => s.code == code,
    orElse: () => throw FormatException('Unknown review status "$code"'),
  );
}

/// One of the 99 names, exactly as stored in content/names-review.json.
@immutable
class DivineName {
  const DivineName({
    required this.id,
    required this.arabic,
    required this.arabicSource,
    required this.transliteration,
    required this.meaning,
    required this.meaningSource,
    required this.explanation,
    required this.explanationSource,
    required this.spellingRef,
    this.spellingRefHidden = false,
    required this.status,
  });

  factory DivineName.fromJson(Map<String, Object?> json) {
    String text(String key, {bool allowEmpty = false}) {
      final value = json[key];
      if (value is! String) {
        throw FormatException('Field "$key" must be text', json);
      }
      final trimmed = value.trim();
      if (!allowEmpty && trimmed.isEmpty) {
        throw FormatException('Field "$key" is empty', json);
      }
      return trimmed;
    }

    final id = json['id'];
    if (id is! int) throw FormatException('Field "id" must be a number', json);
    return DivineName(
      id: id,
      arabic: text('arabic'),
      arabicSource: text('arabic_source'),
      transliteration: text('transliteration'),
      meaning: text('meaning'),
      meaningSource: text('meaning_source'),
      explanation: text('explanation', allowEmpty: true),
      explanationSource: text('explanation_source', allowEmpty: true),
      spellingRef: text('spelling_ref', allowEmpty: true),
      spellingRefHidden: switch (json['spelling_ref_hidden']) {
        final bool b => b,
        null => false,
        _ => throw FormatException('Field "spelling_ref_hidden" must be true or false', json),
      },
      status: ReviewStatus.parse(text('status')),
    );
  }

  final int id;
  final String arabic;
  final String arabicSource;
  final String transliteration;
  final String meaning;
  final String meaningSource;

  /// Empty until the owner picks and approves a source.
  final String explanation;
  final String explanationSource;

  /// Quran verse ("59:23") the Arabic spelling was copied from, or empty when
  /// the Arabic comes from the hadith text.
  final String spellingRef;

  /// The owner chose not to show the verse number (the verse is not about
  /// Allah, although the word is spelt the same).
  final bool spellingRefHidden;
  final ReviewStatus status;

  bool get needsReview => status != ReviewStatus.approved;
  bool get hasExplanation => explanation.isNotEmpty;
  bool get spellingFromQuran => spellingRef.isNotEmpty;
}

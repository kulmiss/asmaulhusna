import 'dart:math';

import 'package:flutter/foundation.dart';

import '../data/divine_name.dart';

/// Which way a question asks.
enum QuizDirection {
  /// Shows a name, asks for its meaning.
  nameToMeaning,

  /// Shows a meaning, asks for the name.
  meaningToName,
}

@immutable
class QuizQuestion {
  const QuizQuestion({
    required this.answer,
    required this.direction,
    required this.options,
    this.meaningOf = englishMeaning,
  });

  final DivineName answer;
  final QuizDirection direction;

  /// Four choices (shuffled), one of them [answer].
  final List<DivineName> options;

  /// The meaning in the chosen language (English when missing).
  final String Function(DivineName) meaningOf;

  static String englishMeaning(DivineName n) => n.meaning;

  bool isCorrect(DivineName choice) => choice.id == answer.id;

  /// The text shown on a choice button.
  String optionText(DivineName n) =>
      direction == QuizDirection.nameToMeaning ? meaningOf(n) : n.transliteration;
}

/// Builds a quiz only from the bundled data: every question and every choice
/// is a real name with its own reviewed meaning. Nothing is made up.
///
/// - [length] different names are asked (no repeats).
/// - Each question has [choices] options whose shown texts are all different.
/// - Pass a [random] with a seed for repeatable tests.
List<QuizQuestion> buildQuiz(
  List<DivineName> names, {
  int length = 10,
  int choices = 4,
  Random? random,
  String Function(DivineName) meaningOf = QuizQuestion.englishMeaning,
}) {
  if (names.length < choices) {
    throw ArgumentError('Need at least $choices names, got ${names.length}');
  }
  final rnd = random ?? Random();
  final count = length.clamp(1, names.length);
  final pool = [...names]..shuffle(rnd);
  return [
    for (final answer in pool.take(count))
      () {
        final direction = QuizDirection.values[rnd.nextInt(QuizDirection.values.length)];
        String text(DivineName n) =>
            (direction == QuizDirection.nameToMeaning ? meaningOf(n) : n.transliteration)
                .toLowerCase();
        final options = <DivineName>[answer];
        final seen = {text(answer)};
        for (final other in [...names]..shuffle(rnd)) {
          if (options.length == choices) break;
          if (other.id == answer.id || !seen.add(text(other))) continue;
          options.add(other);
        }
        if (options.length < choices) {
          throw StateError('Not enough different choices for name ${answer.id}');
        }
        options.shuffle(rnd);
        return QuizQuestion(
          answer: answer,
          direction: direction,
          options: options,
          meaningOf: meaningOf,
        );
      }(),
  ];
}

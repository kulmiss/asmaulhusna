import 'package:flutter/foundation.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../state/app_opens.dart';

/// Google Play in-app review. Tests use a fake.
abstract class ReviewService {
  Future<bool> isAvailable();
  Future<void> request();
}

class PlayReviewService implements ReviewService {
  @override
  Future<bool> isAvailable() async {
    try {
      return await InAppReview.instance.isAvailable();
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> request() => InAppReview.instance.requestReview();
}

/// Asks for a review only at a good moment, never on the first open:
/// - after a quiz of 10+ questions with at least 70% right, or
/// - the first time 20 names are marked learned.
/// After asking, it waits [cooldown] before asking again. (Google Play also
/// limits how often the review card really shows.)
class ReviewController {
  ReviewController({
    required this._prefs,
    required this._service,
    required this._now,
    this.onPrompt,
  });

  static const lastAskedEntry = 'review.lastAsked.v1';
  static const learnedMilestoneEntry = 'review.learned20.v1';
  static const learnedMilestone = 20;
  static const minQuizLength = 10;
  static const goodScore = 0.7;
  static const cooldown = Duration(days: 120);

  final SharedPreferences _prefs;
  final ReviewService _service;
  final DateTime Function() _now;

  /// For analytics ("quiz" / "learned").
  final void Function(String reason)? onPrompt;

  Future<bool> onQuizFinished({required int score, required int total}) async {
    if (total < minQuizLength || score / total < goodScore) return false;
    return _maybeAsk('quiz');
  }

  Future<bool> onLearnedCount(int count) async {
    if (count < learnedMilestone || (_prefs.getBool(learnedMilestoneEntry) ?? false)) {
      return false;
    }
    await _prefs.setBool(learnedMilestoneEntry, true);
    return _maybeAsk('learned');
  }

  Future<bool> _maybeAsk(String reason) async {
    if (AppOpens.count(_prefs) < 2) return false; // never on the first open
    final last = _prefs.getInt(lastAskedEntry);
    if (last != null) {
      final since = _now().difference(DateTime.fromMillisecondsSinceEpoch(last));
      if (!since.isNegative && since < cooldown) return false;
    }
    if (!await _service.isAvailable()) return false;
    await _prefs.setInt(lastAskedEntry, _now().millisecondsSinceEpoch);
    onPrompt?.call(reason);
    try {
      await _service.request();
    } catch (e) {
      debugPrint('Review request failed: $e');
    }
    return true;
  }
}

import 'package:flutter/widgets.dart';

import 'audio/audio_controller.dart';
import 'daily/name_of_day.dart';
import 'data/name_meanings.dart';
import 'data/names_repository.dart';
import 'learn/learn_controller.dart';
import 'notifications/reminder_controller.dart';
import 'push/push_controller.dart';
import 'review/review_controller.dart';
import 'state/favourites_controller.dart';
import 'tasbih/tasbih_controller.dart';
import 'telemetry/telemetry.dart';
import 'update/update_controller.dart';
import 'state/settings_controller.dart';

/// Gives every screen the loaded data and controllers.
class AppScope extends InheritedWidget {
  const AppScope({
    super.key,
    required this.names,
    required this.meanings,
    required this.favourites,
    required this.settings,
    required this.audio,
    required this.daily,
    required this.reminders,
    required this.push,
    required this.learn,
    required this.tasbih,
    required this.telemetry,
    required this.updates,
    required this.review,
    required this.appVersion,
    required super.child,
  });

  final NamesRepository names;

  /// Meanings in the chosen language (Somali falls back to English).
  final NameMeanings meanings;
  final FavouritesController favourites;
  final SettingsController settings;
  final AudioController audio;
  final DailyController daily;
  final ReminderController reminders;
  final PushController push;
  final LearnController learn;
  final TasbihController tasbih;
  final TelemetryController telemetry;
  final UpdateController updates;
  final ReviewController review;

  /// e.g. "1.0.0 (1)".
  final String appVersion;

  static AppScope of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope is missing above this widget');
    return scope!;
  }

  @override
  bool updateShouldNotify(AppScope old) =>
      names != old.names ||
      meanings != old.meanings ||
      favourites != old.favourites ||
      settings != old.settings ||
      audio != old.audio ||
      daily != old.daily ||
      reminders != old.reminders ||
      push != old.push ||
      learn != old.learn ||
      tasbih != old.tasbih ||
      telemetry != old.telemetry ||
      updates != old.updates ||
      review != old.review ||
      appVersion != old.appVersion;
}

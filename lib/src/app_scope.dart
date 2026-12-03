import 'package:flutter/widgets.dart';

import 'audio/audio_controller.dart';
import 'data/names_repository.dart';
import 'state/favourites_controller.dart';
import 'state/settings_controller.dart';

/// Gives every screen the loaded data and controllers.
class AppScope extends InheritedWidget {
  const AppScope({
    super.key,
    required this.names,
    required this.favourites,
    required this.settings,
    required this.audio,
    required super.child,
  });

  final NamesRepository names;
  final FavouritesController favourites;
  final SettingsController settings;
  final AudioController audio;

  static AppScope of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope is missing above this widget');
    return scope!;
  }

  @override
  bool updateShouldNotify(AppScope old) =>
      names != old.names ||
      favourites != old.favourites ||
      settings != old.settings ||
      audio != old.audio;
}

import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'app_scope.dart';
import 'audio/audio_controller.dart';
import 'daily/name_of_day.dart';
import 'data/names_repository.dart';
import 'learn/learn_controller.dart';
import 'notifications/reminder_controller.dart';
import 'push/push_controller.dart';
import 'state/favourites_controller.dart';
import 'state/settings_controller.dart';
import 'tasbih/tasbih_controller.dart';
import 'theme/lantern_theme.dart';
import 'ui/detail_screen.dart';
import 'ui/home_shell.dart';

/// Name ids to open from outside the widget tree (a tapped reminder or push).
class OpenNameRequests {
  final _controller = StreamController<int>.broadcast();

  Stream<int> get stream => _controller.stream;
  void add(int id) => _controller.add(id);
  Future<void> close() => _controller.close();
}

class AsmaulHusnaApp extends StatefulWidget {
  const AsmaulHusnaApp({
    super.key,
    required this.names,
    required this.favourites,
    required this.settings,
    required this.audio,
    required this.daily,
    required this.reminders,
    required this.push,
    required this.learn,
    required this.tasbih,
    this.openNameRequests = const Stream.empty(),
    this.quizRandom,
  });

  /// Only for tests: repeatable quiz questions.
  final Random? quizRandom;

  final NamesRepository names;
  final FavouritesController favourites;
  final SettingsController settings;
  final AudioController audio;
  final DailyController daily;
  final ReminderController reminders;
  final PushController push;
  final LearnController learn;
  final TasbihController tasbih;

  /// Name ids to open, e.g. from a tapped reminder or push.
  final Stream<int> openNameRequests;

  @override
  State<AsmaulHusnaApp> createState() => _AsmaulHusnaAppState();
}

class _AsmaulHusnaAppState extends State<AsmaulHusnaApp> {
  final _navigator = GlobalKey<NavigatorState>();
  late StreamSubscription<int> _openSub;

  @override
  void initState() {
    super.initState();
    _openSub = widget.openNameRequests.listen(_openName);
  }

  @override
  void didUpdateWidget(AsmaulHusnaApp old) {
    super.didUpdateWidget(old);
    if (old.openNameRequests != widget.openNameRequests) {
      unawaited(_openSub.cancel());
      _openSub = widget.openNameRequests.listen(_openName);
    }
  }

  @override
  void dispose() {
    unawaited(_openSub.cancel());
    super.dispose();
  }

  void _openName(int id) {
    final count = widget.names.names.length;
    if (id < 1 || id > count) return;
    unawaited(
      _navigator.currentState?.push(
        MaterialPageRoute<void>(
          builder: (_) =>
              DetailScreen(ids: [for (var i = 1; i <= count; i++) i], initialIndex: id - 1),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      names: widget.names,
      favourites: widget.favourites,
      settings: widget.settings,
      audio: widget.audio,
      daily: widget.daily,
      reminders: widget.reminders,
      push: widget.push,
      learn: widget.learn,
      tasbih: widget.tasbih,
      child: ListenableBuilder(
        listenable: widget.settings,
        builder: (context, _) => MaterialApp(
          navigatorKey: _navigator,
          title: 'Asmaul Husna',
          debugShowCheckedModeBanner: false,
          theme: buildLanternTheme(Brightness.light),
          darkTheme: buildLanternTheme(Brightness.dark),
          themeMode: switch (widget.settings.themeMode) {
            AppThemeMode.system => ThemeMode.system,
            AppThemeMode.light => ThemeMode.light,
            AppThemeMode.dark => ThemeMode.dark,
          },
          home: HomeShell(quizRandom: widget.quizRandom),
        ),
      ),
    );
  }
}

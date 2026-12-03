import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'app_scope.dart';
import 'audio/audio_controller.dart';
import 'daily/name_of_day.dart';
import 'data/name_meanings.dart';
import 'data/names_repository.dart';
import 'l10n/l10n.dart';
import 'learn/learn_controller.dart';
import 'notifications/reminder_controller.dart';
import 'push/push_controller.dart';
import 'review/review_controller.dart';
import 'state/favourites_controller.dart';
import 'state/settings_controller.dart';
import 'tasbih/tasbih_controller.dart';
import 'telemetry/telemetry.dart';
import 'theme/lantern_theme.dart';
import 'ui/detail_screen.dart';
import 'ui/home_shell.dart';
import 'ui/language_picker.dart';
import 'update/update_controller.dart';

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
    this.meanings = NameMeanings.none,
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
    this.openNameRequests = const Stream.empty(),
    this.quizRandom,
  });

  /// Only for tests: repeatable quiz questions.
  final Random? quizRandom;

  final NamesRepository names;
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
  final String appVersion;

  /// Name ids to open, e.g. from a tapped reminder or push.
  final Stream<int> openNameRequests;

  @override
  State<AsmaulHusnaApp> createState() => _AsmaulHusnaAppState();
}

class _AsmaulHusnaAppState extends State<AsmaulHusnaApp> {
  final _navigator = GlobalKey<NavigatorState>();
  final _messenger = GlobalKey<ScaffoldMessengerState>();
  late final _routes = ScreenTracker(widget.telemetry);
  late StreamSubscription<int> _openSub;

  @override
  void initState() {
    super.initState();
    _openSub = widget.openNameRequests.listen(_openName);
    widget.updates.addListener(_onUpdate);
    _language = widget.settings.language;
    widget.settings.addListener(_onSettings);
    _lifecycle = AppLifecycleListener(onResume: _onResume);
  }

  late final AppLifecycleListener _lifecycle;

  /// Back in the app (maybe after allowing "Alarms & reminders" in the phone
  /// settings): plan the reminders again, so they use the new setting.
  void _onResume() {
    if (widget.reminders.enabled) unawaited(widget.reminders.reschedule());
  }

  String? _language;

  /// A new language: plan the coming reminders again, in that language.
  void _onSettings() {
    if (widget.settings.language == _language) return;
    _language = widget.settings.language;
    unawaited(widget.reminders.reschedule());
  }

  /// A flexible update finished downloading: offer a restart.
  void _onUpdate() {
    if (!widget.updates.readyToInstall) return;
    final strings = stringsFor(widget.settings.language);
    _messenger.currentState?.showSnackBar(
      SnackBar(
        key: const Key('update-ready'),
        duration: const Duration(days: 1),
        content: Text(strings.newVersionReady),
        action: SnackBarAction(label: strings.restart, onPressed: widget.updates.installNow),
      ),
    );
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
    widget.updates.removeListener(_onUpdate);
    widget.settings.removeListener(_onSettings);
    _lifecycle.dispose();
    unawaited(_openSub.cancel());
    super.dispose();
  }

  void _openName(int id) {
    final count = widget.names.names.length;
    if (id < 1 || id > count) return;
    unawaited(
      _navigator.currentState?.push(
        detailRoute(ids: [for (var i = 1; i <= count; i++) i], initialIndex: id - 1),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      names: widget.names,
      meanings: widget.meanings,
      favourites: widget.favourites,
      settings: widget.settings,
      audio: widget.audio,
      daily: widget.daily,
      reminders: widget.reminders,
      push: widget.push,
      learn: widget.learn,
      tasbih: widget.tasbih,
      telemetry: widget.telemetry,
      updates: widget.updates,
      review: widget.review,
      appVersion: widget.appVersion,
      child: ListenableBuilder(
        listenable: widget.settings,
        builder: (context, _) => MaterialApp(
          navigatorKey: _navigator,
          scaffoldMessengerKey: _messenger,
          navigatorObservers: [_routes],
          title: 'Asmaul Husna',
          debugShowCheckedModeBanner: false,
          theme: buildLanternTheme(Brightness.light),
          darkTheme: buildLanternTheme(Brightness.dark),
          themeMode: switch (widget.settings.themeMode) {
            AppThemeMode.system => ThemeMode.system,
            AppThemeMode.light => ThemeMode.light,
            AppThemeMode.dark => ThemeMode.dark,
          },
          locale: Locale(
            widget.settings.language ??
                SettingsController.suggestedLanguage(
                  WidgetsBinding.instance.platformDispatcher.locales,
                ),
          ),
          supportedLocales: supportedLocales,
          localizationsDelegates: appLocalizationsDelegates,
          home: widget.settings.language == null
              ? const LanguagePickerScreen()
              : HomeShell(quizRandom: widget.quizRandom),
        ),
      ),
    );
  }
}

/// Counts screens opened with a named route (only names in [allowedScreens]).
class ScreenTracker extends NavigatorObserver {
  ScreenTracker(this.telemetry);

  final TelemetryController telemetry;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    final name = route.settings.name;
    if (name != null && allowedScreens.contains(name)) telemetry.screen(name);
  }
}

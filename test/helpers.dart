import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:asmaulhusna/src/app.dart';
import 'package:asmaulhusna/src/audio/audio_catalog.dart';
import 'package:asmaulhusna/src/audio/audio_controller.dart';
import 'package:asmaulhusna/src/daily/name_of_day.dart';
import 'package:asmaulhusna/src/data/name_meanings.dart';
import 'package:asmaulhusna/src/data/names_repository.dart';
import 'package:asmaulhusna/src/learn/learn_controller.dart';
import 'package:asmaulhusna/src/notifications/reminder_controller.dart';
import 'package:asmaulhusna/src/push/push_controller.dart';
import 'package:asmaulhusna/src/review/review_controller.dart';
import 'package:asmaulhusna/src/state/app_opens.dart';
import 'package:asmaulhusna/src/state/favourites_controller.dart';
import 'package:asmaulhusna/src/state/settings_controller.dart';
import 'package:asmaulhusna/src/tasbih/tasbih_controller.dart';
import 'package:asmaulhusna/src/telemetry/telemetry.dart';
import 'package:asmaulhusna/src/update/update_controller.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import 'fakes.dart';

/// Fixed "today" for tests and goldens: 3 December 2026, 10:00.
final DateTime testToday = DateTime(2026, 12, 3, 10);

bool _tzReady = false;

/// Time zone used by reminder tests (East Africa, no summer time).
tz.Location testLocation() {
  if (!_tzReady) {
    tz_data.initializeTimeZones();
    _tzReady = true;
  }
  return tz.getLocation('Africa/Nairobi');
}

/// The real bundled content, read from disk.
NamesRepository realNames() =>
    NamesRepository.parse(File(NamesRepository.assetPath).readAsStringSync());

bool _fontsLoaded = false;

/// Loads every font in the app's font manifest, so golden images show the
/// real Arabic and Latin fonts instead of test boxes.
Future<void> loadAppFonts() async {
  if (_fontsLoaded) return;
  final manifest = jsonDecode(await rootBundle.loadString('FontManifest.json')) as List<Object?>;
  for (final entry in manifest.cast<Map<String, Object?>>()) {
    final loader = FontLoader(entry['family']! as String);
    for (final font in (entry['fonts']! as List<Object?>).cast<Map<String, Object?>>()) {
      loader.addFont(rootBundle.load(font['asset']! as String));
    }
    await loader.load();
  }
  _fontsLoaded = true;
}

/// A typical phone: 411 x 891 logical pixels.
void usePhoneSize(WidgetTester tester, {double pixelRatio = 2.0}) {
  tester.view.devicePixelRatio = pixelRatio;
  tester.view.physicalSize = Size(411 * pixelRatio, 891 * pixelRatio);
  addTearDown(tester.view.reset);
}

class TestApp {
  TestApp(
    this.prefs,
    this.favourites,
    this.settings,
    this.audio,
    this.daily,
    this.reminders,
    this.push,
    this.notifier,
    this.pushService,
    this.openRequests,
    this.learn,
    this.tasbih,
    this.telemetryService,
    this.telemetry,
    this.updateService,
    this.updates,
    this.reviewService,
    this.review,
  );

  final SharedPreferences prefs;
  final FavouritesController favourites;
  final SettingsController settings;
  final AudioController audio;
  final DailyController daily;
  final ReminderController reminders;
  final PushController push;
  final FakeNotifier notifier;
  final FakePush pushService;
  final OpenNameRequests openRequests;
  final LearnController learn;
  final TasbihController tasbih;
  final FakeTelemetry telemetryService;
  final TelemetryController telemetry;
  final FakeUpdateService updateService;
  final UpdateController updates;
  final FakeReviewService reviewService;
  final ReviewController review;
}

Future<TestApp> pumpApp(
  WidgetTester tester, {
  Map<String, Object> prefsValues = const {},
  AudioCatalog audio = AudioCatalog.empty,
  AudioBackend Function()? backend,
  FakePush? pushService,
  int appOpens = 1,
  DateTime Function()? now,
  Random? quizRandom,
  bool firebase = false,
  FakeUpdateService? updateService,
  FakeFlags? updateFlags,
  int versionCode = 1,
  NamesRepository? names,
  NameMeanings meanings = NameMeanings.none,
  String? language = 'en',
  // The phone's clock style (null: the test default, 12-hour).
  bool? use24HourClock,
}) async {
  SharedPreferences.setMockInitialValues({
    SettingsController.languageKey: ?language,
    ...prefsValues,
  });
  final prefs = await SharedPreferences.getInstance();
  names ??= realNames();
  final notifier = FakeNotifier();
  final fakePush = pushService ?? FakePush(available: false);
  final location = testLocation();
  final clock = now ?? () => testToday;
  final push = PushController(prefs: prefs, service: fakePush);
  for (var i = 0; i < appOpens; i++) {
    await AppOpens.increment(prefs);
  }
  await push.onAppStart();
  final telemetryService = FakeTelemetry(available: firebase);
  final telemetry = TelemetryController(prefs, telemetryService);
  final updateFake = updateService ?? FakeUpdateService();
  final reviewFake = FakeReviewService();
  final settings = SettingsController(prefs);
  final app = TestApp(
    prefs,
    FavouritesController(prefs, maxId: names.names.length),
    settings,
    AudioController(audio, backendFactory: backend),
    DailyController(now: clock),
    ReminderController(
      prefs: prefs,
      notifier: notifier,
      names: names,
      now: () => tz.TZDateTime.from(clock(), location),
      language: () => settings.language ?? 'en',
      meanings: meanings,
    ),
    push,
    notifier,
    fakePush,
    OpenNameRequests(),
    LearnController(prefs, maxId: names.names.length),
    TasbihController(prefs, now: clock),
    telemetryService,
    telemetry,
    updateFake,
    UpdateController(
      prefs: prefs,
      service: updateFake,
      flags: updateFlags ?? FakeFlags(),
      currentVersionCode: versionCode,
      now: clock,
      onPrompt: (kind) => telemetry.event('update_prompt', {'kind': kind}),
    ),
    reviewFake,
    ReviewController(
      prefs: prefs,
      service: reviewFake,
      now: clock,
      onPrompt: (reason) => telemetry.event('review_prompt', {'reason': reason}),
    ),
  );
  addTearDown(app.daily.dispose);
  addTearDown(app.openRequests.close);
  addTearDown(fakePush.close);
  addTearDown(updateFake.close);
  addTearDown(app.updates.dispose);
  final appWidget = AsmaulHusnaApp(
    names: names,
    meanings: meanings,
    favourites: app.favourites,
    settings: app.settings,
    audio: app.audio,
    daily: app.daily,
    reminders: app.reminders,
    push: app.push,
    learn: app.learn,
    tasbih: app.tasbih,
    telemetry: app.telemetry,
    updates: app.updates,
    review: app.review,
    appVersion: '1.0.0 ($versionCode)',
    openNameRequests: app.openRequests.stream,
    quizRandom: quizRandom,
  );
  await tester.pumpWidget(
    use24HourClock == null
        ? appWidget
        : Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: use24HourClock),
              child: appWidget,
            ),
          ),
  );
  await tester.pumpAndSettle();
  return app;
}

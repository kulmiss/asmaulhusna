import 'dart:async';
import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;

import 'src/app.dart';
import 'src/audio/audio_catalog.dart';
import 'src/audio/audio_controller.dart';
import 'src/daily/name_of_day.dart';
import 'src/data/name_meanings.dart';
import 'src/data/names_repository.dart';
import 'src/firebase/firebase_setup.dart';
import 'src/l10n/strings_for.dart';
import 'src/learn/learn_controller.dart';
import 'src/notifications/local_notifier.dart';
import 'src/notifications/reminder_controller.dart';
import 'src/push/push_controller.dart';
import 'src/push/push_link.dart';
import 'src/push/push_service.dart';
import 'src/review/review_controller.dart';
import 'src/state/app_opens.dart';
import 'src/state/favourites_controller.dart';
import 'src/startup.dart';
import 'src/state/settings_controller.dart';
import 'src/tasbih/tasbih_controller.dart';
import 'src/telemetry/telemetry.dart';
import 'src/time/time_zone.dart';
import 'src/update/update_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await _setLocalTimeZone();

  final prefs = await SharedPreferences.getInstance();
  await AppOpens.increment(prefs);
  final names = await NamesRepository.load(rootBundle);
  final meanings = NameMeanings.parseSomali(await rootBundle.loadString(NameMeanings.assetPath));
  final settings = SettingsController(prefs);
  final audioCatalog = await AudioCatalog.load(rootBundle);
  final openRequests = OpenNameRequests();

  // Firebase is optional: without google-services.json all of this is off.
  final firebaseReady = await initFirebase();
  final Telemetry telemetryService = firebaseReady
      ? await createTelemetrySafely(
          () => FirebaseTelemetry.create(
            enabled: prefs.getBool(TelemetryController.prefsEntry) ?? true,
          ),
        )
      : const NoTelemetry();
  final telemetry = TelemetryController(prefs, telemetryService);
  if (firebaseReady) {
    // Crash reports: only the error and stack, nothing about the user.
    FlutterError.onError = (details) {
      FlutterError.presentError(details);
      if (telemetry.enabled) {
        unawaited(telemetryService.recordError(details.exception, details.stack, fatal: true));
      }
    };
    PlatformDispatcher.instance.onError = (error, stack) {
      if (telemetry.enabled) unawaited(telemetryService.recordError(error, stack, fatal: true));
      return true;
    };
  }

  const linkOpener = ExternalLinkOpener();
  Future<void> openTap(PushTap? tap) async {
    if (tap == null) return;
    await routePushTap(tap, openName: openRequests.add, opener: linkOpener);
  }

  final daily = DailyController(now: DateTime.now, count: names.names.length);
  PushTap? notificationTap(String? payload) =>
      tapFromNotificationPayload(payload, todayId: daily.todayId, maxNameId: names.names.length);

  final notifier = PluginLocalNotifier(strings: () => stringsFor(settings.language));
  await notifier.init(onOpen: (payload) => unawaited(openTap(notificationTap(payload))));

  final pushService = FirebasePushService.create(firebaseReady: firebaseReady);
  final push = PushController(prefs: prefs, service: pushService);
  final reminders = ReminderController(
    prefs: prefs,
    notifier: notifier,
    names: names,
    now: () => tz.TZDateTime.now(tz.local),
    language: () => settings.language ?? 'en',
    meanings: meanings,
  );
  final info = await PackageInfo.fromPlatform();
  final updates = UpdateController(
    prefs: prefs,
    service: PlayUpdateService(),
    flags: firebaseReady ? RemoteConfigUpdateFlags() : const DefaultUpdateFlags(),
    currentVersionCode: int.tryParse(info.buildNumber) ?? 0,
    now: DateTime.now,
    onPrompt: (kind) => telemetry.event('update_prompt', {'kind': kind}),
  );
  final review = ReviewController(
    prefs: prefs,
    service: PlayReviewService(),
    now: DateTime.now,
    onPrompt: (reason) => telemetry.event('review_prompt', {'reason': reason}),
  );

  runApp(
    AsmaulHusnaApp(
      names: names,
      meanings: meanings,
      favourites: FavouritesController(prefs, maxId: names.names.length),
      settings: settings,
      audio: AudioController(audioCatalog),
      daily: daily,
      reminders: reminders,
      push: push,
      learn: LearnController(prefs, maxId: names.names.length),
      tasbih: TasbihController(prefs, now: DateTime.now),
      telemetry: telemetry,
      updates: updates,
      review: review,
      appVersion: '${info.version} (${info.buildNumber})',
      openNameRequests: openRequests.stream,
    ),
  );

  // After the first frame: work that must not slow down the start. Each step
  // runs even if an earlier one fails; failures go to the crash reports.
  WidgetsBinding.instance.addPostFrameCallback((_) async {
    await runStartupSteps(
      [
        (
          'open tapped notification',
          () async => openTap(notificationTap(await notifier.launchPayload())),
        ),
        ('plan reminders', reminders.reschedule), // keeps the next 30 days fresh
        ('push', push.onAppStart),
        (
          'push listeners',
          () async {
            pushService.openedTaps.listen((tap) => unawaited(openTap(tap)));
            pushService.foregroundMessages.listen(
              (m) => notifier.showNow(
                notificationId: 2000 + DateTime.now().millisecondsSinceEpoch % 1000,
                channel: Channels.updates,
                title: m.title,
                body: m.body,
                payload: payloadForTap(m.tap),
              ),
            );
          },
        ),
        ('in-app update', updates.run),
      ],
      onError: (step, error, stack) {
        debugPrint('Start-up step "$step" failed: $error');
        if (telemetry.enabled) unawaited(telemetryService.recordError(error, stack, fatal: false));
      },
    );
  });
}

/// Reminders and the name of the day use the phone's time zone. If its name
/// cannot be read or found, the phone's current offset is used (never UTC).
Future<void> _setLocalTimeZone() async {
  loadTimeZoneData();
  final offset = DateTime.now().timeZoneOffset;
  try {
    final info = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(resolveTimeZone(info.identifier, fallbackOffset: offset));
  } catch (e) {
    debugPrint('Time zone name not readable, using the phone offset: $e');
    tz.setLocalLocation(resolveTimeZone('', fallbackOffset: offset));
  }
}

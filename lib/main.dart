import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import 'src/app.dart';
import 'src/audio/audio_catalog.dart';
import 'src/audio/audio_controller.dart';
import 'src/daily/name_of_day.dart';
import 'src/data/names_repository.dart';
import 'src/learn/learn_controller.dart';
import 'src/notifications/local_notifier.dart';
import 'src/notifications/reminder_controller.dart';
import 'src/push/push_controller.dart';
import 'src/push/push_service.dart';
import 'src/state/favourites_controller.dart';
import 'src/state/settings_controller.dart';
import 'src/tasbih/tasbih_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await _setLocalTimeZone();

  final prefs = await SharedPreferences.getInstance();
  final names = await NamesRepository.load(rootBundle);
  final audioCatalog = await AudioCatalog.load(rootBundle);
  final openRequests = OpenNameRequests();

  final notifier = PluginLocalNotifier();
  await notifier.init(
    onOpen: (payload) {
      final id = nameIdFromPayload(payload, max: names.names.length);
      if (id != null) openRequests.add(id);
    },
  );

  final pushService = await FirebasePushService.create();
  final push = PushController(prefs: prefs, service: pushService);
  final reminders = ReminderController(
    prefs: prefs,
    notifier: notifier,
    names: names,
    now: () => tz.TZDateTime.now(tz.local),
  );

  runApp(
    AsmaulHusnaApp(
      names: names,
      favourites: FavouritesController(prefs, maxId: names.names.length),
      settings: SettingsController(prefs),
      audio: AudioController(audioCatalog),
      daily: DailyController(now: DateTime.now, count: names.names.length),
      reminders: reminders,
      push: push,
      learn: LearnController(prefs, maxId: names.names.length),
      tasbih: TasbihController(prefs, now: DateTime.now),
      openNameRequests: openRequests.stream,
    ),
  );

  // After the first frame: work that must not slow down the start.
  WidgetsBinding.instance.addPostFrameCallback((_) async {
    final launchId = nameIdFromPayload(await notifier.launchPayload(), max: names.names.length);
    if (launchId != null) openRequests.add(launchId);
    await reminders.reschedule(); // keeps the next 30 days fresh
    await push.onAppStart();
    pushService.openedNameIds.listen(openRequests.add);
    pushService.foregroundMessages.listen(
      (m) => notifier.showNow(
        notificationId: 2000 + DateTime.now().millisecondsSinceEpoch % 1000,
        channel: Channels.updates,
        title: m.title,
        body: m.body,
        payload: m.nameId == null ? null : payloadForName(m.nameId!),
      ),
    );
  });
}

/// Reminders use the phone's time zone. If it cannot be read, UTC is used.
Future<void> _setLocalTimeZone() async {
  tz_data.initializeTimeZones();
  try {
    final info = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(info.identifier));
  } catch (e) {
    debugPrint('Time zone not found, using UTC: $e');
  }
}

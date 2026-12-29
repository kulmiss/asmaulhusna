import 'dart:ui' show Color;

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../l10n/strings_for.dart';

/// One scheduled reminder.
@immutable
class ScheduledNote {
  const ScheduledNote({
    required this.notificationId,
    required this.when,
    required this.title,
    required this.body,
    required this.payload,
    this.repeatDaily = false,
  });

  final int notificationId;
  final tz.TZDateTime when;
  final String title;
  final String body;
  final String payload;

  /// Repeats every day at the same time (the backup after the planned days).
  final bool repeatDaily;
}

/// Payload of the backup reminder: open today's name.
const todayPayload = 'today';

bool parseTodayPayload(String? payload) => payload == todayPayload;

/// Notification channels (Android shows these in the app's settings).
abstract final class Channels {
  static const daily = 'daily';
  static const updates = 'updates';
}

/// The small part of the notifications plugin we use. Tests use a fake.
abstract class LocalNotifier {
  /// [onOpen] gets the payload when the user taps a notification.
  Future<void> init({required void Function(String? payload) onOpen});

  /// Payload of the notification that opened the app, if any.
  Future<String?> launchPayload();

  /// Asks for notification permission (Android 13+). True when allowed.
  Future<bool> requestPermission();

  /// True when Android lets the app set exact alarms ("Alarms & reminders").
  Future<bool> canScheduleExact();

  /// Opens the phone's "Alarms & reminders" page. True when allowed after.
  Future<bool> requestExactPermission();

  /// [exact]: on time (needs "Alarms & reminders"); otherwise Android may
  /// deliver it up to about an hour late.
  Future<void> schedule(List<ScheduledNote> notes, {required bool exact});
  Future<void> cancel(Iterable<int> notificationIds);
  Future<void> showNow({
    required int notificationId,
    required String channel,
    required String title,
    required String body,
    String? payload,
  });
}

class PluginLocalNotifier implements LocalNotifier {
  PluginLocalNotifier({FlutterLocalNotificationsPlugin? plugin, AppStrings Function()? strings})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin(),
      _strings = strings ?? (() => const AppStringsEn());

  final FlutterLocalNotificationsPlugin _plugin;

  /// Channel names in the chosen language.
  final AppStrings Function() _strings;

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  static const _icon = 'ic_stat_asmaulhusna';
  static const _gold = Color.fromARGB(255, 0xA8, 0x80, 0x3C);

  NotificationDetails _details(String channel) => NotificationDetails(
    android: AndroidNotificationDetails(
      channel,
      channel == Channels.daily ? _strings().channelDailyName : _strings().channelUpdatesName,
      channelDescription: channel == Channels.daily
          ? _strings().channelDailyDescription
          : _strings().channelUpdatesDescription,
      icon: _icon,
      color: _gold,
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
    ),
    iOS: const DarwinNotificationDetails(),
  );

  @override
  Future<void> init({required void Function(String? payload) onOpen}) async {
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings(_icon),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
      onDidReceiveNotificationResponse: (r) => onOpen(r.payload),
    );
  }

  @override
  Future<String?> launchPayload() async {
    final details = await _plugin.getNotificationAppLaunchDetails();
    if (details == null || !details.didNotificationLaunchApp) return null;
    return details.notificationResponse?.payload;
  }

  @override
  Future<bool> requestPermission() async {
    final android = _android;
    if (android != null) return await android.requestNotificationsPermission() ?? false;
    final ios = _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
    return await ios?.requestPermissions(alert: true, sound: true) ?? false;
  }

  @override
  Future<bool> canScheduleExact() async {
    final android = _android;
    if (android == null) return true; // iOS delivers on time
    return await android.canScheduleExactNotifications() ?? false;
  }

  @override
  Future<bool> requestExactPermission() async {
    final android = _android;
    if (android == null) return true;
    try {
      await android.requestExactAlarmsPermission();
    } catch (e) {
      debugPrint('Could not open the "Alarms & reminders" setting: $e');
    }
    return canScheduleExact();
  }

  @override
  Future<void> schedule(List<ScheduledNote> notes, {required bool exact}) async {
    for (final n in notes) {
      await _plugin.zonedSchedule(
        id: n.notificationId,
        scheduledDate: n.when,
        notificationDetails: _details(Channels.daily),
        // Exact when the user allowed "Alarms & reminders"; otherwise inexact
        // (Android 12+ delivers it within about an hour).
        androidScheduleMode: exact
            ? AndroidScheduleMode.exactAllowWhileIdle
            : AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: n.repeatDaily ? DateTimeComponents.time : null,
        title: n.title,
        body: n.body,
        payload: n.payload,
      );
    }
  }

  @override
  Future<void> cancel(Iterable<int> notificationIds) async {
    for (final id in notificationIds) {
      await _plugin.cancel(id: id);
    }
  }

  @override
  Future<void> showNow({
    required int notificationId,
    required String channel,
    required String title,
    required String body,
    String? payload,
  }) => _plugin.show(
    id: notificationId,
    title: title,
    body: body,
    notificationDetails: _details(channel),
    payload: payload,
  );
}

/// "name:42" -> 42. Anything else -> null.
int? nameIdFromPayload(String? payload, {int max = 99}) {
  if (payload == null || !payload.startsWith('name:')) return null;
  final id = int.tryParse(payload.substring(5));
  if (id == null || id < 1 || id > max) return null;
  return id;
}

String payloadForName(int id) => 'name:$id';

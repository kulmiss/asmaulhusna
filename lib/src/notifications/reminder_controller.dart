import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;

import '../daily/name_of_day.dart';
import '../data/name_meanings.dart';
import '../data/names_repository.dart';
import '../l10n/strings_for.dart';
import 'local_notifier.dart';

/// Reminder time of day.
@immutable
class ReminderTime {
  const ReminderTime(this.hour, this.minute)
    : assert(hour >= 0 && hour < 24),
      assert(minute >= 0 && minute < 60);

  static const fallback = ReminderTime(8, 0);

  final int hour;
  final int minute;

  /// "07:05"
  String get label => '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

  static ReminderTime parse(String? text) {
    final m = RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch(text ?? '');
    if (m == null) return fallback;
    final h = int.parse(m.group(1)!), min = int.parse(m.group(2)!);
    if (h > 23 || min > 59) return fallback;
    return ReminderTime(h, min);
  }

  @override
  bool operator ==(Object other) =>
      other is ReminderTime && other.hour == hour && other.minute == minute;

  @override
  int get hashCode => Object.hash(hour, minute);
}

/// One planned reminder: when, and which name that date has.
typedef PlannedReminder = ({tz.TZDateTime when, int nameId});

/// The next [days] reminders at [time] in [now]'s time zone. If today's time
/// has already passed, the first one is tomorrow. Each date gets its own
/// name of the day, so the text is right on every day.
List<PlannedReminder> planReminders({
  required tz.TZDateTime now,
  required ReminderTime time,
  int days = ReminderController.daysAhead,
  int count = 99,
}) {
  final todayAt = tz.TZDateTime(now.location, now.year, now.month, now.day, time.hour, time.minute);
  final startOffset = todayAt.isAfter(now) ? 0 : 1;
  return [
    for (var i = startOffset; i < startOffset + days; i++)
      () {
        final when = tz.TZDateTime(
          now.location,
          now.year,
          now.month,
          now.day + i,
          time.hour,
          time.minute,
        );
        return (when: when, nameId: nameOfDayId(when, count: count));
      }(),
  ];
}

/// Optional daily reminder. Inexact (may come a few minutes late) and needs no
/// exact-alarm permission. Because each day has a different name, it schedules
/// the next [daysAhead] days one by one and refreshes them each time the app
/// starts.
class ReminderController extends ChangeNotifier {
  ReminderController({
    required SharedPreferences prefs,
    required this._notifier,
    required this._names,
    required this._now,
    String Function()? language,
    this._meanings = NameMeanings.none,
  }) : _prefs = prefs,
       _language = language ?? _english,
       _enabled = prefs.getBool(enabledEntry) ?? false,
       _time = ReminderTime.parse(prefs.getString(timeEntry));

  static const enabledEntry = 'reminder.enabled.v1';
  static const timeEntry = 'reminder.time.v1';
  static const daysAhead = 30;
  static const firstNotificationId = 1000;

  /// Ids this controller may own (room for a longer plan later).
  static Iterable<int> get ownedIds sync* {
    for (var i = 0; i < 64; i++) {
      yield firstNotificationId + i;
    }
  }

  final SharedPreferences _prefs;
  final LocalNotifier _notifier;
  final NamesRepository _names;
  final tz.TZDateTime Function() _now;

  /// The chosen language ('en' or 'so') when reminders are planned.
  final String Function() _language;
  final NameMeanings _meanings;

  static String _english() => 'en';
  bool _enabled;
  ReminderTime _time;

  bool get enabled => _enabled;
  ReminderTime get time => _time;

  /// Turning on asks for notification permission first. Returns false (and
  /// stays off) when the user does not allow notifications.
  /// True when reminders are planned as exact alarms (they arrive on time).
  bool get onTime => _onTime;
  bool _onTime = false;

  Future<bool> setEnabled(bool on) async {
    if (on == _enabled) return true;
    if (on && !await _notifier.requestPermission()) return false;
    // Ask once for "Alarms & reminders". If refused, reminders still work,
    // just not exactly on time.
    if (on && !await _notifier.canScheduleExact()) await _notifier.requestExactPermission();
    _enabled = on;
    await _prefs.setBool(enabledEntry, on);
    notifyListeners();
    await reschedule();
    return true;
  }

  Future<void> setTime(ReminderTime t) async {
    if (t == _time) return;
    _time = t;
    await _prefs.setString(timeEntry, t.label);
    notifyListeners();
    await reschedule();
  }

  /// The "Allow on-time reminders" button: asks again, then plans again.
  Future<void> askOnTime() async {
    await _notifier.requestExactPermission();
    await reschedule();
  }

  /// Replaces all reminders with a fresh plan (or none when off).
  Future<void> reschedule() async {
    await _notifier.cancel(ownedIds);
    if (!_enabled) return;
    final exact = await _notifier.canScheduleExact();
    if (exact != _onTime) {
      _onTime = exact;
      notifyListeners();
    }
    final plan = planReminders(now: _now(), time: _time, count: _names.names.length);
    final strings = stringsFor(_language());
    await _notifier.schedule([
      for (var i = 0; i < plan.length; i++)
        () {
          final name = _names.byId(plan[i].nameId);
          return ScheduledNote(
            notificationId: firstNotificationId + i,
            when: plan[i].when,
            title: strings.reminderTitle(name.transliteration),
            body: _meanings.meaning(name, strings.languageCode),
            payload: payloadForName(name.id),
          );
        }(),
    ], exact: exact);
  }
}

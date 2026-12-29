import 'package:asmaulhusna/src/daily/name_of_day.dart';
import 'package:asmaulhusna/src/notifications/local_notifier.dart';
import 'package:asmaulhusna/src/notifications/reminder_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;

import 'fakes.dart';
import 'helpers.dart';

void main() {
  final nairobi = testLocation();

  group('planReminders', () {
    tz.TZDateTime at(int y, int m, int d, int h, [int min = 0, tz.Location? loc]) =>
        tz.TZDateTime(loc ?? nairobi, y, m, d, h, min);

    test('time not reached yet: starts today', () {
      final plan = planReminders(now: at(2026, 12, 3, 7), time: const ReminderTime(8, 0));
      expect(plan.first.when, at(2026, 12, 3, 8));
    });

    test('time passed, or exactly now: starts tomorrow', () {
      expect(
        planReminders(now: at(2026, 12, 3, 10), time: const ReminderTime(8, 0)).first.when,
        at(2026, 12, 4, 8),
      );
      expect(
        planReminders(now: at(2026, 12, 3, 8), time: const ReminderTime(8, 0)).first.when,
        at(2026, 12, 4, 8),
      );
    });

    test('30 days in a row, each with that date\'s name', () {
      final plan = planReminders(now: at(2026, 12, 20, 9), time: const ReminderTime(7, 30));
      expect(plan, hasLength(30));
      for (var i = 0; i < plan.length; i++) {
        expect(plan[i].when, at(2026, 12, 21 + i, 7, 30));
        expect(plan[i].nameId, nameOfDayId(plan[i].when));
      }
      expect(plan.last.when.year, 2027); // crosses the new year
    });

    test('summer-time change keeps the same clock time (London, March)', () {
      final london = tz.getLocation('Europe/London');
      final plan = planReminders(
        now: at(2026, 3, 27, 12, 0, london),
        time: const ReminderTime(8, 0),
        days: 5,
      );
      for (final p in plan) {
        expect([p.when.hour, p.when.minute], [8, 0], reason: '${p.when}');
      }
    });
  });

  group('ReminderTime', () {
    test('parse and label', () {
      expect(ReminderTime.parse('07:05').label, '07:05');
      expect(ReminderTime.parse(null), ReminderTime.fallback);
      expect(ReminderTime.parse('25:00'), ReminderTime.fallback);
      expect(ReminderTime.parse('08:60'), ReminderTime.fallback);
      expect(ReminderTime.parse('nonsense'), ReminderTime.fallback);
    });
  });

  group('payload', () {
    test('round trip and bad values', () {
      expect(nameIdFromPayload(payloadForName(42)), 42);
      expect(nameIdFromPayload(null), isNull);
      expect(nameIdFromPayload('name:0'), isNull);
      expect(nameIdFromPayload('name:100'), isNull);
      expect(nameIdFromPayload('name:x'), isNull);
      expect(nameIdFromPayload('other:5'), isNull);
    });
  });

  group('ReminderController', () {
    late SharedPreferences prefs;
    late FakeNotifier notifier;

    Future<ReminderController> make([Map<String, Object> saved = const {}]) async {
      SharedPreferences.setMockInitialValues(saved);
      prefs = await SharedPreferences.getInstance();
      notifier = FakeNotifier();
      return ReminderController(
        prefs: prefs,
        notifier: notifier,
        names: realNames(),
        now: () => tz.TZDateTime(nairobi, 2026, 12, 3, 10),
      );
    }

    test('off by default at 08:00; reschedule while off schedules nothing', () async {
      final c = await make();
      expect(c.enabled, isFalse);
      expect(c.time, const ReminderTime(8, 0));
      await c.reschedule();
      expect(notifier.scheduled, isEmpty);
    });

    test('permission refused: stays off, nothing saved or scheduled', () async {
      final c = await make();
      notifier.allow = false;
      expect(await c.setEnabled(true), isFalse);
      expect(c.enabled, isFalse);
      expect(prefs.getBool(ReminderController.enabledEntry), isNull);
      expect(notifier.scheduled, isEmpty);
    });

    test('turn on: 30 reminders with the right names and texts', () async {
      final c = await make();
      expect(await c.setEnabled(true), isTrue);
      expect(notifier.scheduled.where((n) => !n.repeatDaily), hasLength(30));
      expect(notifier.scheduled.where((n) => n.repeatDaily), hasLength(1), reason: 'daily backup');
      final first = notifier.scheduled.first;
      expect(first.notificationId, ReminderController.firstNotificationId);
      expect(first.when, tz.TZDateTime(nairobi, 2026, 12, 4, 8));
      final id = nameOfDayId(first.when);
      final name = realNames().byId(id);
      expect(first.title, 'Name of the day · ${name.transliteration}');
      expect(first.body, name.meaning);
      expect(first.payload, 'name:$id');
      expect(prefs.getBool(ReminderController.enabledEntry), isTrue);
    });

    test('new time replaces the old plan', () async {
      final c = await make();
      await c.setEnabled(true);
      await c.setTime(const ReminderTime(6, 45));
      expect(notifier.scheduled.where((n) => !n.repeatDaily), hasLength(30));
      expect(notifier.scheduled.where((n) => n.repeatDaily), hasLength(1), reason: 'daily backup');
      expect(notifier.scheduled.every((n) => n.when.hour == 6 && n.when.minute == 45), isTrue);
      expect(prefs.getString(ReminderController.timeEntry), '06:45');
    });

    test('turn off cancels everything', () async {
      final c = await make();
      await c.setEnabled(true);
      await c.setEnabled(false);
      expect(notifier.scheduled, isEmpty);
      expect(notifier.cancelled, containsAll(ReminderController.ownedIds));
    });

    test('saved settings are restored', () async {
      final c = await make({
        ReminderController.enabledEntry: true,
        ReminderController.timeEntry: '21:15',
      });
      expect(c.enabled, isTrue);
      expect(c.time.label, '21:15');
      await c.reschedule();
      expect(notifier.scheduled.first.when.hour, 21);
      expect(notifier.permissionAsks, 0); // only asked when turning on
    });
  });
}

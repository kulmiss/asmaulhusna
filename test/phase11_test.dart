// Bug hunt (Dec 2026): each test failed before its fix.
import 'dart:async';

import 'package:asmaulhusna/src/data/name_meanings.dart';
import 'package:asmaulhusna/src/notifications/local_notifier.dart';
import 'package:asmaulhusna/src/notifications/reminder_controller.dart';
import 'package:asmaulhusna/src/push/push_controller.dart';
import 'package:asmaulhusna/src/push/push_link.dart';
import 'package:asmaulhusna/src/telemetry/telemetry.dart';
import 'package:asmaulhusna/src/startup.dart';
import 'package:asmaulhusna/src/update/update_controller.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fakes.dart';
import 'helpers.dart';

Future<void> _openTasbih(WidgetTester tester) async {
  await tester.tap(find.text('Ar-Raḥmān'));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('open-tasbih')));
  await tester.pumpAndSettle();
}

String _count(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const Key('tasbih-count'))).data!;

Future<void> _tab(WidgetTester tester, String key) async {
  await tester.tap(find.byKey(Key('nav-$key')));
  await tester.pumpAndSettle();
}

const _available = (available: true, flexibleAllowed: true, immediateAllowed: true, priority: 0);

void main() {
  group('tasbih', () {
    testWidgets('"Other…" goal: typing a number works without errors', (tester) async {
      usePhoneSize(tester);
      final app = await pumpApp(tester);
      await _openTasbih(tester);
      await tester.tap(find.byKey(const Key('tasbih-goal')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Other…'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '50');
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(app.tasbih.goal, 50);
    });

    testWidgets('after midnight the screen shows 0 without a tap', (tester) async {
      usePhoneSize(tester);
      var now = DateTime(2026, 12, 3, 23, 59);
      final app = await pumpApp(tester, now: () => now);
      await _openTasbih(tester);
      await tester.tap(find.byKey(const Key('tasbih-tap')));
      await tester.pumpAndSettle();
      expect(_count(tester), '1');

      now = DateTime(2026, 12, 4, 0, 0, 2);
      app.daily.refresh(); // what the midnight timer does
      await tester.pumpAndSettle();
      expect(_count(tester), '0');
    });
  });

  group('learn', () {
    testWidgets('a flipped card does not stay flipped for another name', (tester) async {
      usePhoneSize(tester);
      await pumpApp(
        tester,
        prefsValues: {
          'learn.learned.v1': ['1'],
        },
      );
      await _tab(tester, 'learn');
      // "To learn" starts with name 2. Flip it.
      await tester.tap(find.byKey(const Key('card-front')).first);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('card-back')), findsWidgets);

      await tester.tap(find.text('All 99'));
      await tester.pumpAndSettle();
      // "All 99" starts with name 1: every card shows its front side.
      expect(find.byKey(const Key('card-back')), findsNothing);
    });

    testWidgets('learning the last name shows "all learned"', (tester) async {
      usePhoneSize(tester);
      await pumpApp(
        tester,
        prefsValues: {
          'learn.learned.v1': [for (var i = 1; i <= 98; i++) '$i'],
        },
      );
      await _tab(tester, 'learn');
      await tester.tap(find.byKey(const Key('learned')));
      await tester.pumpAndSettle();
      expect(find.text('You have marked all the names as learned.'), findsOneWidget);
    });
  });

  group('quiz', () {
    testWidgets('two fast taps on Next do not skip a question', (tester) async {
      usePhoneSize(tester);
      await pumpApp(tester);
      await _tab(tester, 'quiz');
      await tester.tap(find.byKey(const Key('quiz-start-10')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('quiz-option-0')));
      await tester.pumpAndSettle();
      final next = find.byKey(const Key('quiz-next'));
      await tester.tap(next);
      await tester.tap(next, warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(find.text('QUESTION 2 OF 10'), findsOneWidget);
    });

    testWidgets('changing language mid-quiz keeps that quiz in its language', (tester) async {
      usePhoneSize(tester);
      final app = await pumpApp(
        tester,
        meanings: NameMeanings.fromSomali(
          {for (var i = 1; i <= 99; i++) i: 'so-$i'},
          sources: {for (var i = 1; i <= 99; i++) i: 'test'},
        ),
      );
      await _tab(tester, 'quiz');
      await tester.tap(find.byKey(const Key('quiz-start-10')));
      await tester.pumpAndSettle();
      await app.settings.setLanguage('so');
      await tester.pumpAndSettle();
      expect(find.textContaining('so-'), findsNothing, reason: 'started in English');
    });
  });

  group('daily reminder', () {
    testWidgets('a double tap on the switch asks only once', (tester) async {
      usePhoneSize(tester);
      final app = await pumpApp(tester);
      app.notifier.holdPermission = Completer<void>();
      final a = app.reminders.setEnabled(true);
      final b = app.reminders.setEnabled(true);
      app.notifier.holdPermission!.complete();
      await Future.wait([a, b]);
      expect(app.notifier.permissionAsks, 1);
      expect(app.notifier.scheduled.where((n) => !n.repeatDaily), hasLength(30));
    });

    testWidgets('turning off while planning leaves no reminder behind', (tester) async {
      usePhoneSize(tester);
      final app = await pumpApp(tester);
      app.notifier.exactAllowed = true;
      await app.reminders.setEnabled(true);
      app.notifier.holdSchedule = Completer<void>();
      final replan = app.reminders.reschedule();
      while (!app.notifier.waitingInSchedule) {
        await tester.pump();
      }
      final off = app.reminders.setEnabled(false);
      await tester.pump();
      app.notifier.holdSchedule!.complete();
      await Future.wait([replan, off]);
      expect(app.notifier.scheduled, isEmpty);
    });

    testWidgets('after the 30 days, a daily backup reminder keeps coming', (tester) async {
      usePhoneSize(tester);
      final app = await pumpApp(tester);
      await app.reminders.setEnabled(true);
      final daily = app.notifier.scheduled.where((n) => !n.repeatDaily).toList();
      final backup = app.notifier.scheduled.where((n) => n.repeatDaily).toList();
      expect(daily, hasLength(30));
      expect(backup, hasLength(1));
      expect(backup.single.when.isAfter(daily.last.when), isTrue);
      expect(backup.single.when.hour, app.reminders.time.hour);
      expect(backup.single.payload, todayPayload);
      expect(backup.single.title, 'Name of the day');
    });

    test('the backup reminder opens today\'s name; others are unchanged', () {
      expect(tapFromNotificationPayload(todayPayload, todayId: 40), const PushTap(nameId: 40));
      expect(tapFromNotificationPayload(payloadForName(5), todayId: 40), const PushTap(nameId: 5));
      expect(tapFromNotificationPayload(null, todayId: 40), isNull);
    });
  });

  group('in-app update', () {
    testWidgets('a Play error during the update does not escape', (tester) async {
      usePhoneSize(tester);
      final service = FakeUpdateService()
        ..info = _available
        ..failWith = PlatformException(code: 'ERROR_UPDATE_FAILED');
      final app = await pumpApp(
        tester,
        updateService: service,
        updateFlags: FakeFlags(UpdateMode.forced),
      );
      expect(await app.updates.run(), UpdateAction.immediate);
      await app.updates.installNow();
      expect(tester.takeException(), isNull);
    });
  });

  group('start-up robustness', () {
    test('analytics that fails to start: the app goes on without it', () async {
      final t = await createTelemetrySafely(() async => throw StateError('no Play services'));
      expect(t.available, isFalse);
      final ok = await createTelemetrySafely(() async => const NoTelemetry());
      expect(ok, isA<NoTelemetry>());
    });

    test('a push permission error counts as "not allowed"', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final push = PushController(
        prefs: prefs,
        service: FakePush()..failPermissionWith = PlatformException(code: 'busy'),
      );
      expect(await push.setOptIn(true), isFalse);
      expect(push.optedIn, isFalse);
    });
  });

  group('reminder time follows the phone clock style', () {
    for (final (use24, shown) in [(false, '8:00 PM'), (true, '20:00')]) {
      testWidgets(use24 ? '24-hour phone: $shown' : '12-hour phone: $shown', (tester) async {
        usePhoneSize(tester);
        final app = await pumpApp(tester, use24HourClock: use24);
        await app.reminders.setEnabled(true);
        await app.reminders.setTime(const ReminderTime(20, 0));
        await _tab(tester, 'settings');
        expect(
          find.descendant(of: find.byKey(const Key('reminder-time')), matching: find.text(shown)),
          findsOneWidget,
        );
      });
    }
  });

  testWidgets('switching tabs closes the search keyboard', (tester) async {
    usePhoneSize(tester);
    await pumpApp(tester);
    await tester.tap(find.byKey(const Key('search')));
    await tester.pump();
    expect(tester.testTextInput.isVisible, isTrue);
    await _tab(tester, 'learn');
    expect(tester.testTextInput.isVisible, isFalse, reason: 'keyboard over the Learn tab');
  });

  group('start-up', () {
    test('one failing step does not stop the next ones', () async {
      final ran = <String>[];
      final errors = <Object>[];
      await runStartupSteps([
        ('a', () async => ran.add('a')),
        ('b', () async => throw StateError('boom')),
        ('c', () async => ran.add('c')),
      ], onError: (name, e, _) => errors.add('$name: $e'));
      expect(ran, ['a', 'c']);
      expect(errors.single, contains('b: Bad state: boom'));
    });
  });
}

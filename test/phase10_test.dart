// Release polish: on-time reminders, faster name-85 marquee, icon text.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

Future<void> _openReminderSettings(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('nav-settings')));
  await tester.pumpAndSettle();
}

Future<void> _turnOn(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('reminder-switch')));
  await tester.pumpAndSettle();
}

void main() {
  group('daily reminder on time', () {
    testWidgets('turning on asks once for "Alarms & reminders"; allowed = on time', (tester) async {
      usePhoneSize(tester);
      final app = await pumpApp(tester);
      await _openReminderSettings(tester);
      await _turnOn(tester);
      expect(app.notifier.exactAsks, 1);
      expect(app.notifier.lastExact, isTrue, reason: 'scheduled as exact alarms');
      expect(app.reminders.onTime, isTrue);
      expect(find.text('It will arrive on time.'), findsOneWidget);
      expect(find.byKey(const Key('reminder-on-time')), findsNothing);
    });

    testWidgets('refused: still works (may be late), says so, and offers "Allow"', (tester) async {
      usePhoneSize(tester);
      final app = await pumpApp(tester);
      app.notifier.grantExactOnAsk = false;
      await _openReminderSettings(tester);
      await _turnOn(tester);
      expect(app.reminders.enabled, isTrue);
      expect(app.notifier.lastExact, isFalse);
      expect(app.notifier.scheduled.where((n) => !n.repeatDaily), hasLength(30));
      expect(app.notifier.scheduled.where((n) => n.repeatDaily), hasLength(1));
      expect(find.textContaining('up to an hour late'), findsOneWidget);

      app.notifier.grantExactOnAsk = true;
      await tester.ensureVisible(find.byKey(const Key('reminder-on-time')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('reminder-on-time')));
      await tester.pumpAndSettle();
      expect(app.notifier.exactAsks, 2);
      expect(app.notifier.lastExact, isTrue);
      expect(find.text('It will arrive on time.'), findsOneWidget);
    });

    testWidgets('already allowed: no question, on time', (tester) async {
      usePhoneSize(tester);
      final app = await pumpApp(tester);
      app.notifier.exactAllowed = true;
      await _openReminderSettings(tester);
      await _turnOn(tester);
      expect(app.notifier.exactAsks, 0);
      expect(app.notifier.lastExact, isTrue);
    });

    testWidgets('allowed later in phone settings: back in the app = on time', (tester) async {
      usePhoneSize(tester);
      final app = await pumpApp(tester);
      app.notifier.grantExactOnAsk = false;
      await _openReminderSettings(tester);
      await _turnOn(tester);
      expect(app.notifier.lastExact, isFalse);

      app.notifier.exactAllowed = true; // user switched it on in the phone settings
      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await tester.pumpAndSettle();
      expect(app.notifier.lastExact, isTrue);
      expect(find.text('It will arrive on time.'), findsOneWidget);
    });

    testWidgets('Somali wording too', (tester) async {
      usePhoneSize(tester);
      final app = await pumpApp(tester, language: 'so');
      app.notifier.grantExactOnAsk = false;
      await _openReminderSettings(tester);
      await _turnOn(tester);
      expect(find.byKey(const Key('reminder-on-time')), findsOneWidget);
      expect(find.textContaining('up to an hour late'), findsNothing);
    });
  });

  testWidgets('name 85 scrolls at a comfortable reading speed (not too slow)', (tester) async {
    usePhoneSize(tester);
    await pumpApp(tester);
    await tester.enterText(find.byKey(const Key('search')), '85');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.textContaining('Dhul'));
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    double shift() => tester
        .widget<Transform>(find.byKey(const Key('arabic-marquee-shift')))
        .transform
        .getTranslation()
        .x;
    // After the start pause and 3 seconds of movement it has gone a good way.
    await tester.pump(const Duration(milliseconds: 1500 + 3000));
    expect(shift(), greaterThan(110), reason: 'moves at least ~40 px/s on average');
    expect(shift(), lessThan(3 * 120), reason: 'still easy to read');
  });

  test('icon artwork says "99 MAGAC" (Somali), no Arabic digits', () {
    final script = File('tool/icons/make_icons.py').readAsStringSync();
    expect(script, contains('>99</text>'));
    expect(script, contains('>MAGAC</text>'));
    expect(RegExp('[٠-٩]').hasMatch(script), isFalse);
  });
}

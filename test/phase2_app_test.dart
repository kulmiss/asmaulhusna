import 'package:asmaulhusna/src/notifications/reminder_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fakes.dart';
import 'helpers.dart';

void main() {
  testWidgets('name of the day card shows today\'s name and opens it', (tester) async {
    usePhoneSize(tester);
    await pumpApp(tester);
    final today = realNames().byId(40); // 3 Dec 2026
    final card = find.byKey(const Key('name-of-day'));
    expect(card, findsOneWidget);
    expect(find.descendant(of: card, matching: find.text(today.transliteration)), findsOneWidget);
    expect(find.descendant(of: card, matching: find.text(today.arabic)), findsOneWidget);
    await tester.tap(card);
    await tester.pumpAndSettle();
    expect(find.text('40 / 99'), findsOneWidget);
  });

  testWidgets('name of the day changes at midnight while the app is open', (tester) async {
    usePhoneSize(tester);
    var now = DateTime(2026, 12, 3, 23, 59, 30);
    await pumpApp(tester, now: () => now);
    final card = find.byKey(const Key('name-of-day'));
    expect(
      find.descendant(of: card, matching: find.text(realNames().byId(40).transliteration)),
      findsOneWidget,
    );
    now = DateTime(2026, 12, 4, 0, 0, 5);
    await tester.pump(const Duration(seconds: 40));
    expect(
      find.descendant(of: card, matching: find.text(realNames().byId(41).transliteration)),
      findsOneWidget,
    );
  });

  testWidgets('push: no ask on first open, no ask when Firebase is missing', (tester) async {
    usePhoneSize(tester);
    await pumpApp(tester, pushService: FakePush(), appOpens: 1);
    expect(find.byKey(const Key('push-ask')), findsNothing);
  });

  testWidgets('push: missing Firebase never asks and hides the setting', (tester) async {
    usePhoneSize(tester);
    await pumpApp(tester, appOpens: 3); // default FakePush(available: false)
    expect(find.byKey(const Key('push-ask')), findsNothing);
    await tester.tap(find.text('Settings').last);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('push-switch')), findsNothing);
  });

  testWidgets('push: asks politely on the 2nd open; "Not now" hides it', (tester) async {
    usePhoneSize(tester);
    final push = FakePush();
    await pumpApp(tester, pushService: push, appOpens: 2);
    expect(find.byKey(const Key('push-ask')), findsOneWidget);
    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('push-ask')), findsNothing);
    expect(push.subscribed, isFalse);
  });

  testWidgets('push: "Yes, please" subscribes and the setting shows on', (tester) async {
    usePhoneSize(tester);
    final push = FakePush();
    await pumpApp(tester, pushService: push, appOpens: 2);
    await tester.tap(find.text('Yes, please'));
    await tester.pumpAndSettle();
    expect(push.subscribed, isTrue);
    await tester.tap(find.text('Settings').last);
    await tester.pumpAndSettle();
    final sw = tester.widget<SwitchListTile>(find.byKey(const Key('push-switch')));
    expect(sw.value, isTrue);
  });

  testWidgets('reminder: refused permission shows a message and stays off', (tester) async {
    usePhoneSize(tester);
    final app = await pumpApp(tester);
    app.notifier.allow = false;
    await tester.tap(find.text('Settings').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('reminder-switch')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Notifications are off'), findsOneWidget);
    expect(app.reminders.enabled, isFalse);
    expect(app.notifier.scheduled, isEmpty);
  });

  testWidgets('reminder: turning on schedules 30 days', (tester) async {
    usePhoneSize(tester);
    final app = await pumpApp(tester);
    await tester.tap(find.text('Settings').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('reminder-switch')));
    await tester.pumpAndSettle();
    expect(app.reminders.enabled, isTrue);
    expect(
      app.notifier.scheduled.where((n) => !n.repeatDaily),
      hasLength(ReminderController.daysAhead),
    );
    expect(
      app.notifier.scheduled.where((n) => n.repeatDaily),
      hasLength(1),
      reason: 'daily backup',
    );
    expect(find.text('8:00 AM'), findsOneWidget, reason: 'shown in the phone clock style');
  });

  testWidgets('a tapped reminder opens that name', (tester) async {
    usePhoneSize(tester);
    final app = await pumpApp(tester);
    app.openRequests.add(57);
    await tester.pumpAndSettle();
    expect(find.text('57 / 99'), findsOneWidget);
  });
}

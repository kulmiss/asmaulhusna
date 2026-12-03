import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fakes.dart';
import 'helpers.dart';

Future<void> _openTab(WidgetTester tester, String label) async {
  await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text(label)));
  await tester.pumpAndSettle();
}

void _expectLast(FakeTelemetry t, String name, Map<String, Object> params) {
  expect(t.events, isNotEmpty);
  expect(t.events.last.$1, name);
  expect(t.events.last.$2, equals(params));
}

void main() {
  testWidgets('without Firebase: no privacy switch, app works, version shown', (tester) async {
    usePhoneSize(tester);
    await pumpApp(tester);
    await _openTab(tester, 'Settings');
    expect(find.byKey(const Key('telemetry-switch')), findsNothing);
    await tester.scrollUntilVisible(find.textContaining('Version 1.0.0 (1)'), 200);
    expect(find.textContaining('Version 1.0.0 (1)'), findsOneWidget);
  });

  testWidgets('screens and events are counted (only allowed ones)', (tester) async {
    usePhoneSize(tester);
    final app = await pumpApp(tester, firebase: true);
    expect(app.telemetryService.screens, ['names']);
    await tester.tap(find.text('Ar-Raḥmān'));
    await tester.pumpAndSettle();
    expect(app.telemetryService.screens.last, 'name_detail');
    _expectLast(app.telemetryService, 'name_open', {'name_id': 2});
    await tester.tap(find.byTooltip('Add to favourites'));
    await tester.pumpAndSettle();
    _expectLast(app.telemetryService, 'favourite', {'name_id': 2, 'on': 1});
    await tester.tap(find.byKey(const Key('open-tasbih')));
    await tester.pumpAndSettle();
    expect(app.telemetryService.screens.last, 'tasbih');
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    await _openTab(tester, 'Learn');
    await tester.tap(find.byKey(const Key('learned')));
    await tester.pumpAndSettle();
    expect(app.telemetryService.screens, containsAllInOrder(['names', 'name_detail', 'learn']));
    _expectLast(app.telemetryService, 'learn_mark', {'name_id': 1, 'learned_count': 1});
  });

  testWidgets('privacy switch: off stops all statistics', (tester) async {
    usePhoneSize(tester);
    final app = await pumpApp(tester, firebase: true);
    await _openTab(tester, 'Settings');
    await tester.scrollUntilVisible(find.byKey(const Key('telemetry-switch')), 200);
    await tester.tap(find.byKey(const Key('telemetry-switch')));
    await tester.pumpAndSettle();
    expect(app.telemetryService.collection, isFalse);
    final before = app.telemetryService.events.length;
    await _openTab(tester, 'Names');
    await tester.tap(find.text('Ar-Raḥmān'));
    await tester.pumpAndSettle();
    expect(app.telemetryService.events.length, before);
  });

  testWidgets('flexible update: download done -> "Restart" installs', (tester) async {
    usePhoneSize(tester);
    final update = FakeUpdateService()
      ..info = (available: true, flexibleAllowed: true, immediateAllowed: true, priority: 0);
    final app = await pumpApp(tester, updateService: update, firebase: true);
    await app.updates.run();
    expect(update.flexibleStarts, 1);
    _expectLast(app.telemetryService, 'update_prompt', {'kind': 'flexible'});
    update.finishDownload();
    await tester.pumpAndSettle();
    expect(find.text('A new version is ready.'), findsOneWidget);
    await tester.tap(find.text('Restart'));
    await tester.pumpAndSettle();
    expect(update.completes, 1);
  });

  testWidgets('forced flag: immediate update', (tester) async {
    usePhoneSize(tester);
    final update = FakeUpdateService()
      ..info = (available: true, flexibleAllowed: true, immediateAllowed: true, priority: 0);
    final app = await pumpApp(
      tester,
      updateService: update,
      updateFlags: FakeFlags(),
      versionCode: 3,
    );
    // below the owner's minimum version -> important
    final forced = await pumpApp(
      tester,
      updateService: FakeUpdateService()..info = update.info,
      updateFlags: FakeFlags()..minVersionCode = 4,
      versionCode: 3,
    );
    await forced.updates.run();
    expect(forced.updateService.immediateRuns, 1);
    expect(app.updateService.immediateRuns, 0);
  });

  testWidgets('review after a good quiz, not on the first open', (tester) async {
    usePhoneSize(tester);
    final first = await pumpApp(tester, appOpens: 1);
    expect(await first.review.onQuizFinished(score: 10, total: 10), isFalse);
    expect(first.reviewService.requests, 0);

    final later = await pumpApp(tester, appOpens: 2, firebase: true);
    expect(await later.review.onQuizFinished(score: 10, total: 10), isTrue);
    expect(later.reviewService.requests, 1);
    _expectLast(later.telemetryService, 'review_prompt', {'reason': 'quiz'});
  });

  testWidgets('marking the 20th name learned asks for a review', (tester) async {
    usePhoneSize(tester);
    final app = await pumpApp(
      tester,
      appOpens: 3,
      prefsValues: {
        'learn.learned.v1': [for (var i = 1; i <= 19; i++) '$i'],
      },
    );
    await _openTab(tester, 'Learn');
    await tester.tap(find.byKey(const Key('learned')));
    await tester.pumpAndSettle();
    expect(app.learn.learnedCount, 20);
    expect(app.reviewService.requests, 1);
  });
}

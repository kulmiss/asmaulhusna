// Golden (screenshot) tests with the real fonts. Update on purpose only:
//   flutter test --update-goldens test/golden_test.dart
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fakes.dart';
import 'helpers.dart';

Future<void> _shoot(
  WidgetTester tester,
  String name,
  Brightness brightness, {
  Future<void> Function(TestApp app)? go,
  FakePush? push,
  int appOpens = 1,
  Map<String, Object> prefs = const {},
  Random? quizRandom,
  bool firebase = false,
  FakeUpdateService? updateService,
  bool settle = true,
  String? language = 'en',
}) async {
  await loadAppFonts();
  usePhoneSize(tester);
  tester.platformDispatcher.platformBrightnessTestValue = brightness;
  addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
  final app = await pumpApp(
    tester,
    firebase: firebase,
    updateService: updateService,
    pushService: push,
    appOpens: appOpens,
    prefsValues: prefs,
    quizRandom: quizRandom,
    language: language,
  );
  if (go != null) await go(app);
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    // A running marquee never settles: take the picture during its first pause.
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }
  await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/$name.png'));
}

void main() {
  for (final b in Brightness.values) {
    final mode = b.name;

    testWidgets('list $mode', (tester) => _shoot(tester, 'list_$mode', b));

    testWidgets(
      'language picker (first open) $mode',
      (tester) => _shoot(tester, 'language_picker_$mode', b, language: null),
    );

    testWidgets(
      'list in Somali $mode',
      (tester) => _shoot(tester, 'list_so_$mode', b, language: 'so'),
    );

    testWidgets(
      'detail in Somali $mode',
      (tester) => _shoot(
        tester,
        'detail_so_$mode',
        b,
        language: 'so',
        go: (_) async {
          await tester.tap(find.text('Ar-Raḥmān'));
          await tester.pumpAndSettle();
        },
      ),
    );

    testWidgets(
      'detail $mode',
      (tester) => _shoot(
        tester,
        'detail_$mode',
        b,
        go: (_) async {
          await tester.tap(find.text('Ar-Raḥmān'));
          await tester.pumpAndSettle();
        },
      ),
    );

    testWidgets(
      'detail long name $mode',
      (tester) => _shoot(
        tester,
        'detail_long_$mode',
        b,
        go: (_) async {
          await tester.enterText(find.byKey(const Key('search')), '85');
          await tester.pumpAndSettle();
          await tester.tap(find.textContaining('Dhul'));
        },
        settle: false,
      ),
    );

    testWidgets(
      'list scrolled, back to top $mode',
      (tester) => _shoot(
        tester,
        'list_back_to_top_$mode',
        b,
        go: (_) async {
          await tester.drag(find.byType(CustomScrollView).first, const Offset(0, -2500));
        },
      ),
    );

    testWidgets(
      'settings $mode',
      (tester) => _shoot(
        tester,
        'settings_$mode',
        b,
        go: (_) async {
          await tester.tap(find.text('Settings').last);
          await tester.pumpAndSettle();
        },
      ),
    );

    testWidgets(
      'settings in Somali $mode',
      (tester) => _shoot(
        tester,
        'settings_so_$mode',
        b,
        language: 'so',
        go: (_) async {
          await tester.tap(find.byKey(const Key('nav-settings')));
          await tester.pumpAndSettle();
        },
      ),
    );

    testWidgets(
      'push ask $mode',
      (tester) => _shoot(tester, 'push_ask_$mode', b, push: FakePush(), appOpens: 2),
    );

    Future<void> tab(WidgetTester tester, String label) async {
      await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text(label)));
      await tester.pumpAndSettle();
    }

    testWidgets(
      'learn front $mode',
      (tester) => _shoot(
        tester,
        'learn_front_$mode',
        b,
        prefs: {
          'learn.learned.v1': [for (var i = 1; i <= 12; i++) '$i'],
        },
        go: (_) => tab(tester, 'Learn'),
      ),
    );

    testWidgets(
      'learn back $mode',
      (tester) => _shoot(
        tester,
        'learn_back_$mode',
        b,
        go: (_) async {
          await tab(tester, 'Learn');
          await tester.tap(find.byKey(const Key('card-front')).first);
          await tester.pumpAndSettle();
        },
      ),
    );

    testWidgets(
      'quiz answered $mode',
      (tester) => _shoot(
        tester,
        'quiz_answered_$mode',
        b,
        quizRandom: Random(2),
        go: (_) async {
          await tab(tester, 'Quiz');
          await tester.tap(find.byKey(const Key('quiz-start-10')));
          await tester.pumpAndSettle();
          await tester.tap(find.byKey(const Key('quiz-option-1')));
          await tester.pumpAndSettle();
        },
      ),
    );

    testWidgets(
      'tasbih $mode',
      (tester) => _shoot(
        tester,
        'tasbih_$mode',
        b,
        go: (_) async {
          await tester.tap(find.text('Ar-Raḥmān'));
          await tester.pumpAndSettle();
          await tester.tap(find.byKey(const Key('open-tasbih')));
          await tester.pumpAndSettle();
          for (var i = 0; i < 12; i++) {
            await tester.tap(find.byKey(const Key('tasbih-tap')));
            await tester.pump();
          }
        },
      ),
    );

    testWidgets(
      'settings privacy $mode',
      (tester) => _shoot(
        tester,
        'settings_privacy_$mode',
        b,
        firebase: true,
        go: (_) async {
          await tab(tester, 'Settings');
          await tester.scrollUntilVisible(find.byKey(const Key('telemetry-switch')), 200);
          await tester.pumpAndSettle();
        },
      ),
    );

    testWidgets(
      'update ready $mode',
      (tester) => _shoot(
        tester,
        'update_ready_$mode',
        b,
        updateService: FakeUpdateService()
          ..info = (available: true, flexibleAllowed: true, immediateAllowed: true, priority: 0),
        go: (app) async {
          await app.updates.run();
          app.updateService.finishDownload();
          await tester.pumpAndSettle();
        },
      ),
    );
  }
}

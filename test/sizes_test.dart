// Every screen on very different phones: small, landscape and tablet,
// in English and Somali, at 100%, 150% and 200% text. No overflow, no error.
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

Future<void> _nav(WidgetTester tester, String key) async {
  await tester.tap(find.byKey(Key(key)));
  await tester.pumpAndSettle();
}

Future<void> _openRahman(WidgetTester tester) async {
  final name = find.text('Ar-Raḥmān');
  await tester.scrollUntilVisible(name, 300, scrollable: find.byType(Scrollable).first);
  await tester.pumpAndSettle();
  await tester.tap(name);
  await tester.pumpAndSettle();
}

final Map<String, Future<void> Function(WidgetTester)> _screens = {
  'names': (t) async {},
  'detail': _openRahman,
  'detail 85': (t) async {
    final search = find.byKey(const Key('search'));
    await t.scrollUntilVisible(search, 200, scrollable: find.byType(Scrollable).first);
    await t.enterText(search, '85');
    await t.pump(const Duration(milliseconds: 500));
    final row = find.textContaining('Dhul');
    await t.scrollUntilVisible(row, 200, scrollable: find.byType(Scrollable).first);
    await t.tap(row);
    for (var i = 0; i < 10; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
  },
  'tasbih': (t) async {
    await _openRahman(t);
    // The detail page scrolls (on short screens the button is further down).
    await t.scrollUntilVisible(
      find.byKey(const Key('open-tasbih')),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('open-tasbih')));
    await t.pumpAndSettle();
  },
  'learn': (t) => _nav(t, 'nav-learn'),
  'quiz': (t) async {
    await _nav(t, 'nav-quiz');
    await t.tap(find.byKey(const Key('quiz-start-10')));
    await t.pumpAndSettle();
    // In landscape with big text the answers are below the question.
    final option = find.byKey(const Key('quiz-option-0'));
    await t.scrollUntilVisible(option, 200, scrollable: find.byType(Scrollable).last);
    await t.tap(option);
    await t.pumpAndSettle();
  },
  'favourites': (t) => _nav(t, 'nav-favourites'),
  'settings': (t) => _nav(t, 'nav-settings'),
  'picker': (t) async {},
};

const _sizes = {
  'small phone': Size(320, 568),
  'landscape': Size(891, 411),
  'tablet': Size(800, 1280),
};

const quizSeed = int.fromEnvironment('QUIZ_SEED', defaultValue: 7);

void main() {
  for (final size in _sizes.entries) {
    for (final lang in ['en', 'so']) {
      for (final scale in [1.0, 1.5, 2.0]) {
        for (final screen in _screens.entries) {
          testWidgets('${screen.key} · ${size.key} · $lang · ${scale}x text', (tester) async {
            tester.view.physicalSize = size.value * 2;
            tester.view.devicePixelRatio = 2;
            tester.platformDispatcher.textScaleFactorTestValue = scale;
            addTearDown(tester.view.reset);
            addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
            await pumpApp(
              tester,
              language: screen.key == 'picker' ? null : lang,
              // The same questions every run.
              quizRandom: Random(quizSeed),
            );
            await screen.value(tester);
            expect(tester.takeException(), isNull);
          });
        }
      }
    }
  }
}

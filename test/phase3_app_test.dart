import 'dart:math';

import 'package:asmaulhusna/src/ui/quiz_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

Future<void> _openTab(WidgetTester tester, String label) async {
  await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text(label)));
  await tester.pumpAndSettle();
}

void main() {
  group('Learn', () {
    testWidgets('card flips to the meaning and back', (tester) async {
      usePhoneSize(tester);
      await pumpApp(tester);
      await _openTab(tester, 'Learn');
      // The next card peeks in at the side, so tap the first one.
      expect(find.byKey(const Key('card-back')), findsNothing);
      await tester.tap(find.byKey(const Key('card-front')).first);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('card-back')), findsOneWidget);
      expect(find.text(realNames().byId(1).meaning), findsOneWidget);
      await tester.tap(find.byKey(const Key('card-back')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('card-back')), findsNothing);
    });

    testWidgets('"I know it" marks learned, moves on, progress is saved', (tester) async {
      usePhoneSize(tester);
      final app = await pumpApp(tester);
      await _openTab(tester, 'Learn');
      expect(find.text('0 of 99 learned'), findsOneWidget);
      await tester.tap(find.byKey(const Key('learned')));
      await tester.pumpAndSettle();
      expect(find.text('1 of 99 learned'), findsOneWidget);
      expect(app.learn.isLearned(1), isTrue);
      expect(find.text('2 / 99'), findsOneWidget); // moved to the next card
    });

    testWidgets('"To learn" skips learned names; "Start again" clears', (tester) async {
      usePhoneSize(tester);
      final app = await pumpApp(
        tester,
        prefsValues: {
          'learn.learned.v1': [for (var i = 1; i <= 98; i++) '$i'],
        },
      );
      expect(app.learn.learnedCount, 98);
      await _openTab(tester, 'Learn');
      expect(find.text('1 / 1'), findsOneWidget);
      await tester.tap(find.byKey(const Key('learned')));
      await tester.pumpAndSettle();
      expect(find.text('99 of 99 learned'), findsOneWidget);

      await tester.tap(find.text('Start again'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Clear'));
      await tester.pumpAndSettle();
      expect(find.text('0 of 99 learned'), findsOneWidget);
      expect(find.text('1 / 99'), findsOneWidget);
    });

    testWidgets('all learned shows a message and "Review all 99"', (tester) async {
      usePhoneSize(tester);
      await pumpApp(
        tester,
        prefsValues: {
          'learn.learned.v1': [for (var i = 1; i <= 99; i++) '$i'],
        },
      );
      await _openTab(tester, 'Learn');
      expect(find.text('You have marked all the names as learned.'), findsOneWidget);
      await tester.tap(find.text('Review all 99'));
      await tester.pumpAndSettle();
      expect(find.text('1 / 99'), findsOneWidget);
    });
  });

  group('Quiz', () {
    testWidgets('a full round: answer, feedback, score, play again', (tester) async {
      usePhoneSize(tester);
      await pumpApp(tester, quizRandom: Random(4));
      await _openTab(tester, 'Quiz');
      await tester.tap(find.byKey(const Key('quiz-start-10')));
      await tester.pumpAndSettle();
      var right = 0;
      for (var i = 0; i < 10; i++) {
        expect(find.text('QUESTION ${i + 1} OF 10'), findsOneWidget);
        await tester.tap(find.byKey(const Key('quiz-option-0')));
        await tester.pumpAndSettle();
        final feedback = tester.widget<Text>(find.byKey(const Key('quiz-feedback'))).data!;
        if (feedback == 'Correct.') right++;
        expect(find.byIcon(Icons.check_circle), findsOneWidget); // right answer always shown
        await tester.ensureVisible(find.byKey(const Key('quiz-next')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('quiz-next')));
        await tester.pumpAndSettle();
      }
      expect(find.text('$right / 10'), findsOneWidget);
      await tester.ensureVisible(find.byKey(const Key('quiz-again')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('quiz-again')));
      await tester.pumpAndSettle();
      expect(find.text('QUESTION 1 OF 10'), findsOneWidget);
    });

    testWidgets('100 seeded questions at 130% text: no overflow anywhere', (tester) async {
      usePhoneSize(tester);
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpApp(tester, quizRandom: Random(11));
      await _openTab(tester, 'Quiz');
      for (var round = 0; round < 4; round++) {
        final start = find.byKey(Key(round == 0 ? 'quiz-start-25' : 'quiz-again'));
        if (round > 0) {
          await tester.scrollUntilVisible(
            start,
            200,
            scrollable: find
                .descendant(of: find.byType(QuizScreen), matching: find.byType(Scrollable))
                .first,
          );
          await tester.ensureVisible(start);
          await tester.pumpAndSettle();
        }
        await tester.tap(start);
        await tester.pumpAndSettle();
        for (var i = 0; i < 25; i++) {
          final option = find.byKey(Key('quiz-option-${i % 4}'));
          await tester.ensureVisible(option);
          await tester.pumpAndSettle();
          await tester.tap(option);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          // The list builds lazily: scroll until "Next" exists, then tap it.
          await tester.scrollUntilVisible(
            find.byKey(const Key('quiz-next')),
            200,
            scrollable: find
                .descendant(of: find.byType(QuizScreen), matching: find.byType(Scrollable))
                .first,
          );
          await tester.ensureVisible(find.byKey(const Key('quiz-next')));
          await tester.pumpAndSettle(); // lay out after scrolling, then tap
          await tester.tap(find.byKey(const Key('quiz-next')));
          await tester.pumpAndSettle();
        }
        expect(tester.takeException(), isNull);
      }
    });

    testWidgets('four choices, and only one answer per question', (tester) async {
      usePhoneSize(tester);
      await pumpApp(tester);
      await _openTab(tester, 'Quiz');
      await tester.tap(find.byKey(const Key('quiz-start-10')));
      await tester.pumpAndSettle();
      for (var i = 0; i < 4; i++) {
        expect(find.byKey(Key('quiz-option-$i')), findsOneWidget);
      }
      expect(find.byKey(const Key('quiz-option-4')), findsNothing);
      await tester.tap(find.byKey(const Key('quiz-option-0')));
      await tester.pumpAndSettle();
      final feedback = tester.widget<Text>(find.byKey(const Key('quiz-feedback'))).data;
      await tester.tap(find.byKey(const Key('quiz-option-1'))); // second tap: nothing
      await tester.pumpAndSettle();
      expect(tester.widget<Text>(find.byKey(const Key('quiz-feedback'))).data, feedback);
    });
  });

  group('Tasbih', () {
    Future<void> openTasbih(WidgetTester tester) async {
      await tester.tap(find.text('Ar-Raḥmān'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('open-tasbih')));
      await tester.pumpAndSettle();
    }

    testWidgets('tap counts, goal message once, remembered after leaving', (tester) async {
      usePhoneSize(tester);
      final app = await pumpApp(tester);
      await app.tasbih.setGoal(3);
      await openTasbih(tester);
      for (var i = 0; i < 4; i++) {
        await tester.tap(find.byKey(const Key('tasbih-tap')));
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(find.text('4'), findsOneWidget);
      expect(find.text('Daily goal reached: 3'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Tasbih · 4 today'), findsOneWidget);
      expect(app.tasbih.total(2), 4);
    });

    testWidgets('vibrate setting, goal choice and reset', (tester) async {
      usePhoneSize(tester);
      final app = await pumpApp(tester);
      await openTasbih(tester);
      await tester.tap(find.byKey(const Key('tasbih-tap')));
      await tester.pump();

      await tester.tap(find.byKey(const Key('tasbih-vibrate')));
      await tester.pumpAndSettle();
      expect(app.tasbih.vibrate, isFalse);

      await tester.tap(find.byKey(const Key('tasbih-goal')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('99'));
      await tester.pumpAndSettle();
      expect(app.tasbih.goal, 99);
      expect(find.text('of 99 today'), findsOneWidget);

      await tester.tap(find.byKey(const Key('tasbih-reset')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Reset'));
      await tester.pumpAndSettle();
      expect(app.tasbih.today(2), 0);
      expect(app.tasbih.total(2), 1);
    });

    testWidgets('screen reader hears the count; the tap area is large', (tester) async {
      usePhoneSize(tester);
      final handle = tester.ensureSemantics();
      await pumpApp(tester);
      await openTasbih(tester);
      expect(find.bySemanticsLabel(RegExp(r'^Count\. Today 0 of 33\.')), findsOneWidget);
      final size = tester.getSize(find.byKey(const Key('tasbih-tap')));
      expect(size.width, greaterThan(300));
      expect(size.height, greaterThan(300));
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      handle.dispose();
    });
  });
}

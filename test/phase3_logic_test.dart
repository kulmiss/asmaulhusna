import 'dart:convert';
import 'dart:math';

import 'package:asmaulhusna/src/learn/learn_controller.dart';
import 'package:asmaulhusna/src/quiz/quiz.dart';
import 'package:asmaulhusna/src/tasbih/tasbih_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers.dart';

Future<SharedPreferences> _prefs([Map<String, Object> v = const {}]) async {
  SharedPreferences.setMockInitialValues(v);
  return SharedPreferences.getInstance();
}

void main() {
  group('LearnController', () {
    test('mark, unmark, progress and what is left', () async {
      final prefs = await _prefs();
      final c = LearnController(prefs, maxId: 99);
      expect(c.learnedCount, 0);
      expect(c.toLearn, hasLength(99));
      await c.setLearned(5, true);
      await c.setLearned(2, true);
      await c.setLearned(2, true); // twice: no change
      expect(c.learnedCount, 2);
      expect(c.progress, closeTo(2 / 99, 1e-9));
      expect(c.toLearn.take(3), [1, 3, 4]);
      await c.setLearned(5, false);
      expect(c.isLearned(5), isFalse);
      expect(LearnController(prefs, maxId: 99).learnedCount, 1); // saved
    });

    test('ignores broken saved data; rejects bad ids', () async {
      final c = LearnController(
        await _prefs({
          LearnController.prefsEntry: ['3', 'x', '0', '100', '3'],
        }),
        maxId: 99,
      );
      expect(c.learnedCount, 1);
      expect(() => c.setLearned(0, true), throwsRangeError);
      expect(() => c.setLearned(100, true), throwsRangeError);
    });

    test('reset clears everything', () async {
      final prefs = await _prefs();
      final c = LearnController(prefs, maxId: 99);
      for (var i = 1; i <= 99; i++) {
        await c.setLearned(i, true);
      }
      expect(c.toLearn, isEmpty);
      await c.resetAll();
      expect(c.learnedCount, 0);
      expect(prefs.getStringList(LearnController.prefsEntry), isEmpty);
    });
  });

  group('buildQuiz', () {
    final names = realNames().names;

    test('10 different names, 4 choices each, correct answer included', () {
      final quiz = buildQuiz(names, random: Random(1));
      expect(quiz, hasLength(10));
      expect(quiz.map((q) => q.answer.id).toSet(), hasLength(10));
      for (final q in quiz) {
        expect(q.options, hasLength(4));
        expect(q.options.where(q.isCorrect), hasLength(1));
        expect(q.options.map(q.optionText).map((t) => t.toLowerCase()).toSet(), hasLength(4));
      }
    });

    test('built only from the real data: texts are the reviewed fields', () {
      for (final q in buildQuiz(names, length: 99, random: Random(7))) {
        for (final o in q.options) {
          final real = names[o.id - 1];
          expect(identical(o, real), isTrue);
          expect(
            q.optionText(o),
            q.direction == QuizDirection.nameToMeaning ? real.meaning : real.transliteration,
          );
        }
      }
    });

    test('both directions appear; same seed gives the same quiz', () {
      final a = buildQuiz(names, length: 40, random: Random(3));
      final b = buildQuiz(names, length: 40, random: Random(3));
      expect(a.map((q) => q.direction).toSet(), QuizDirection.values.toSet());
      expect([for (final q in a) q.answer.id], [for (final q in b) q.answer.id]);
    });

    test('length is kept within 1..99; too few names is an error', () {
      expect(buildQuiz(names, length: 500, random: Random(1)), hasLength(99));
      expect(buildQuiz(names, length: 0, random: Random(1)), hasLength(1));
      expect(() => buildQuiz(names.take(3).toList()), throwsArgumentError);
    });

    test('the order changes between rounds', () {
      final orders = {
        for (var s = 0; s < 5; s++)
          buildQuiz(names, random: Random(s)).map((q) => q.answer.id).join(','),
      };
      expect(orders.length, greaterThan(1));
    });
  });

  group('TasbihController', () {
    test('counts per name, goal reached exactly once, keeps total', () async {
      var now = DateTime(2026, 12, 3, 9);
      final prefs = await _prefs();
      final c = TasbihController(prefs, now: () => now);
      expect(c.goal, 33);
      expect(c.vibrate, isTrue);
      var reached = 0;
      for (var i = 0; i < 40; i++) {
        if (c.increment(2).reachedGoal) reached++;
      }
      c.increment(3);
      expect(reached, 1);
      expect(c.today(2), 40);
      expect(c.today(3), 1);
      expect(c.total(2), 40);

      now = DateTime(2026, 12, 4, 0, 1); // new day
      expect(c.today(2), 0);
      expect(c.total(2), 40);
      expect(c.increment(2).today, 1);
      expect(c.total(2), 41);
    });

    test('saved and restored', () async {
      final now = DateTime(2026, 12, 3, 9);
      final prefs = await _prefs();
      final c = TasbihController(prefs, now: () => now);
      for (var i = 0; i < 5; i++) {
        c.increment(7);
      }
      await c.setGoal(99);
      await c.setVibrate(false);
      await pumpEventQueue();
      final d = TasbihController(prefs, now: () => now);
      expect(d.today(7), 5);
      expect(d.goal, 99);
      expect(d.vibrate, isFalse);
    });

    test('reset today keeps the total', () async {
      final c = TasbihController(await _prefs(), now: () => DateTime(2026, 12, 3));
      c.increment(1);
      c.increment(1);
      c.resetToday(1);
      expect(c.today(1), 0);
      expect(c.total(1), 2);
    });

    test('bad goal refused; broken saved data ignored', () async {
      final c = TasbihController(
        await _prefs({
          TasbihController.goalEntry: 0,
          TasbihController.countsEntry: jsonEncode({
            '1': {'day': '2026-12-03', 'today': 4, 'total': 9},
            '2': {'day': 5},
            '3': {'day': '2026-12-03', 'today': 9, 'total': 2}, // total < today
            'x': {'day': '2026-12-03', 'today': 1, 'total': 1},
          }),
        }),
        now: () => DateTime(2026, 12, 3),
      );
      expect(c.goal, 33);
      expect(c.today(1), 4);
      expect(c.today(2), 0);
      expect(c.today(3), 0);
      expect(() => c.setGoal(0), throwsRangeError);
      expect(() => c.setGoal(10000), throwsRangeError);
    });

    test('not JSON at all: starts from zero', () async {
      final c = TasbihController(
        await _prefs({TasbihController.countsEntry: 'nonsense{'}),
        now: () => DateTime(2026, 12, 3),
      );
      expect(c.total(1), 0);
    });
  });
}

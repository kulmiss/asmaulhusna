// English and Somali: the first-open picker, the Settings switch, complete
// translation files, and meanings that fall back to English.
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:asmaulhusna/l10n/app_strings.g.dart';
import 'package:asmaulhusna/src/data/divine_name.dart';
import 'package:asmaulhusna/src/data/name_meanings.dart';
import 'package:asmaulhusna/src/data/search.dart';
import 'package:asmaulhusna/src/quiz/quiz.dart';
import 'package:asmaulhusna/src/state/settings_controller.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers.dart';

Map<String, Object?> _arb(String lang) =>
    jsonDecode(File('lib/l10n/app_$lang.arb').readAsStringSync()) as Map<String, Object?>;

Map<String, String> _texts(String lang) => {
  for (final e in _arb(lang).entries)
    if (!e.key.startsWith('@')) e.key: e.value! as String,
};

final _placeholder = RegExp(r'\{(\w+)\}');

/// Every piece of text on screen (paragraphs and tooltips).
Set<String> _visibleTexts(WidgetTester tester) => {
  for (final e in find.byType(RichText).evaluate())
    (e.renderObject! as RenderParagraph).text.toPlainText().trim(),
  for (final e in find.byType(Tooltip).evaluate()) ?(e.widget as Tooltip).message,
}..remove('');

Future<void> _nav(WidgetTester tester, String key) async {
  await tester.tap(find.byKey(Key(key)));
  await tester.pumpAndSettle();
}

/// Same screens as the a11y tests, opened without English labels.
final Map<String, Future<void> Function(WidgetTester)> _screens = {
  'names': (t) async {},
  'detail': (t) async {
    await t.tap(find.text('Ar-Raḥmān'));
    await t.pumpAndSettle();
  },
  'tasbih': (t) async {
    await t.tap(find.text('Ar-Raḥmān'));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('open-tasbih')));
    await t.pumpAndSettle();
  },
  'learn': (t) => _nav(t, 'nav-learn'),
  'learn back': (t) async {
    await _nav(t, 'nav-learn');
    await t.tap(find.byKey(const Key('card-front')).first);
    await t.pumpAndSettle();
  },
  'quiz start': (t) => _nav(t, 'nav-quiz'),
  'quiz question': (t) async {
    await _nav(t, 'nav-quiz');
    await t.tap(find.byKey(const Key('quiz-start-10')));
    await t.pumpAndSettle();
    // With big text the answers can be below the question.
    final option = find.byKey(const Key('quiz-option-0'));
    await t.scrollUntilVisible(option, 200, scrollable: find.byType(Scrollable).last);
    await t.tap(option);
    await t.pumpAndSettle();
  },
  'favourites': (t) => _nav(t, 'nav-favourites'),
  'settings': (t) => _nav(t, 'nav-settings'),
};

void main() {
  group('translation files', () {
    test('Somali has every key, nothing empty, same {placeholders}', () {
      final en = _texts('en'), so = _texts('so');
      expect(so.keys.toSet(), en.keys.toSet());
      for (final k in en.keys) {
        expect(en[k]!.trim(), isNotEmpty, reason: k);
        expect(so[k]!.trim(), isNotEmpty, reason: k);
        Set<String> ph(String s) => _placeholder.allMatches(s).map((m) => m[1]!).toSet();
        expect(ph(so[k]!), ph(en[k]!), reason: k);
      }
    });

    test('the code matches the files (run tool/l10n/gen_strings.py)', () {
      const en = AppStringsEn(), so = AppStringsSo();
      expect(en.navNames, _texts('en')['navNames']);
      expect(so.navNames, _texts('so')['navNames']);
      expect(so.namesCount(99), '99 magac');
    });

    test('review file lists every Somali text and all 99 meanings with a source column', () {
      final lines = File('content/somali-review.csv').readAsLinesSync();
      expect(lines.first, 'kind,key,english,somali,somali_source,status');
      expect(lines.where((l) => l.startsWith('ui,')), hasLength(_texts('so').length));
      expect(lines.where((l) => l.startsWith('meaning,')), hasLength(99));
    });
  });

  group('first open: choose your language', () {
    testWidgets('shows on first open, in both languages; choosing saves and continues', (
      tester,
    ) async {
      usePhoneSize(tester);
      await pumpApp(tester, language: null);
      expect(find.text('Choose your language'), findsOneWidget);
      expect(find.text('Dooro luqaddaada'), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);

      await tester.tap(find.byKey(const Key('language-so')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('language-continue')));
      await tester.pumpAndSettle();

      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.text('Magacyada'), findsOneWidget);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(SettingsController.languageKey), 'so');
    });

    testWidgets('never shows again once chosen', (tester) async {
      usePhoneSize(tester);
      await pumpApp(tester, language: 'so');
      expect(find.byKey(const Key('language-continue')), findsNothing);
      expect(find.text('Magacyada'), findsOneWidget);
    });

    for (final (phone, highlighted) in [('so', 'language-so'), ('en', 'language-en')]) {
      testWidgets('phone language "$phone" is highlighted first', (tester) async {
        usePhoneSize(tester);
        tester.platformDispatcher.localesTestValue = [Locale(phone)];
        addTearDown(tester.platformDispatcher.clearLocalesTestValue);
        final handle = tester.ensureSemantics();
        await pumpApp(tester, language: null);
        expect(tester.getSemantics(find.byKey(Key(highlighted))), isSemantics(isSelected: true));
        handle.dispose();
      });
    }
  });

  testWidgets('Settings → Language switches instantly and is saved', (tester) async {
    usePhoneSize(tester);
    await pumpApp(tester);
    await _nav(tester, 'nav-settings');
    await tester.tap(find.text('Af-Soomaali'));
    await tester.pump();
    expect(find.text('Dejinta'), findsWidgets, reason: 'same frame, no restart');
    expect(find.text('Magacyada'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(SettingsController.languageKey), 'so');

    await tester.tap(find.text('English'));
    await tester.pump();
    expect(find.text('Settings'), findsWidgets);
  });

  testWidgets('switching language plans the reminders again, in that language', (tester) async {
    usePhoneSize(tester);
    final app = await pumpApp(tester);
    await app.reminders.setEnabled(true);
    expect(app.notifier.scheduled.last.title, startsWith('Name of the day'));
    await app.settings.setLanguage('so');
    await tester.pumpAndSettle();
    expect(app.notifier.scheduled.last.title, startsWith('Magaca maanta'));
  });

  group('every screen is fully Somali (no English left)', () {
    final en = _texts('en'), so = _texts('so');
    // English texts that must never be seen in Somali (same in both: names, brands).
    final englishOnly = {
      for (final k in en.keys)
        if (en[k] != so[k]) en[k]!.replaceAll(_placeholder, '').trim(),
    }..removeWhere((t) => t.length < 3);

    for (final e in _screens.entries) {
      testWidgets(e.key, (tester) async {
        usePhoneSize(tester);
        await pumpApp(tester, language: 'so', firebase: true, quizRandom: Random(7));
        await e.value(tester);
        final shown = _visibleTexts(tester);
        expect(shown.intersection(englishOnly), isEmpty);
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('meanings in Somali, English when missing', () {
    final names = realNames();
    final meanings = NameMeanings.fromSomali({2: 'Somali test meaning'});
    DivineName n(int id) => names.byId(id);

    test('uses Somali when present, English otherwise', () {
      expect(meanings.meaning(n(2), 'so'), 'Somali test meaning');
      expect(meanings.meaning(n(3), 'so'), n(3).meaning);
      expect(meanings.hasSomali(3), isFalse);
      expect(meanings.meaning(n(2), 'en'), n(2).meaning);
    });

    test('all 99: Somali when present, English when not', () {
      // Somali only for even ids (test data, not real meanings).
      final half = NameMeanings.fromSomali(
        {for (var id = 2; id <= 99; id += 2) id: 'so-$id'},
        sources: {for (var id = 2; id <= 99; id += 2) id: 'test source'},
      );
      for (final name in names.names) {
        final want = name.id.isEven ? 'so-${name.id}' : name.meaning;
        expect(half.meaning(name, 'so'), want, reason: 'name ${name.id}');
        expect(half.meaning(name, 'en'), name.meaning, reason: 'name ${name.id}');
      }
    });

    test('a Somali meaning without its source is refused', () {
      final raw =
          jsonDecode(File('content/names-somali.json').readAsStringSync()) as Map<String, Object?>;
      final rows = (raw['names']! as List<Object?>).cast<Map<String, Object?>>();
      rows[0]['meaning_so'] = 'x';
      rows[0]['meaning_so_source'] = '';
      rows[0]['status'] = 'needs_review';
      expect(() => NameMeanings.parseSomali(jsonEncode(raw)), throwsFormatException);
    });

    test('Somali rows with wrong or repeated ids are refused', () {
      Map<String, Object?> fresh() =>
          jsonDecode(File('content/names-somali.json').readAsStringSync()) as Map<String, Object?>;
      List<Map<String, Object?>> rowsOf(Map<String, Object?> raw) =>
          (raw['names']! as List<Object?>).cast<Map<String, Object?>>();
      // A repeated id would put a meaning on the wrong name.
      final repeated = fresh();
      rowsOf(repeated)[5]['id'] = 5;
      expect(() => NameMeanings.parseSomali(jsonEncode(repeated)), throwsFormatException);
      // Swapped rows.
      final swapped = fresh();
      final rows = rowsOf(swapped);
      final first = rows[0];
      rows[0] = rows[1];
      rows[1] = first;
      expect(() => NameMeanings.parseSomali(jsonEncode(swapped)), throwsFormatException);
      // A row that is not an object, or a missing list: a clear FormatException.
      final broken = fresh();
      (broken['names']! as List<Object?>)[3] = 'x';
      expect(() => NameMeanings.parseSomali(jsonEncode(broken)), throwsFormatException);
      expect(() => NameMeanings.parseSomali('{}'), throwsFormatException);
      expect(() => NameMeanings.parseSomali('[]'), throwsFormatException);
    });

    testWidgets('a drafted Somali meaning shows "needs review" until approved', (tester) async {
      usePhoneSize(tester);
      final handle = tester.ensureSemantics();
      await pumpApp(
        tester,
        language: 'so',
        meanings: NameMeanings.fromSomali(
          {2: 'Somali test meaning'},
          sources: {2: 'provided by owner, verified'},
        ),
      );
      await tester.tap(find.text('Ar-Raḥmān'));
      await tester.pumpAndSettle();
      expect(find.text('Somali test meaning'), findsWidgets);
      expect(find.text('Macnaha: provided by owner, verified'), findsOneWidget);
      expect(find.text(const AppStringsSo().needsReview), findsOneWidget);
      handle.dispose();
    });

    testWidgets('an approved Somali meaning has no "needs review"', (tester) async {
      usePhoneSize(tester);
      await pumpApp(
        tester,
        language: 'so',
        meanings: NameMeanings.fromSomali(
          {2: 'Somali test meaning'},
          sources: {2: 'provided by owner, verified'},
          approved: {2},
        ),
      );
      await tester.tap(find.text('Ar-Raḥmān'));
      await tester.pumpAndSettle();
      expect(find.text(const AppStringsSo().needsReview), findsNothing);
    });

    test('the bundled Somali file is empty on purpose (owner adds verified meanings)', () {
      final bundled = NameMeanings.parseSomali(
        File('content/names-somali.json').readAsStringSync(),
      );
      for (var id = 1; id <= 99; id++) {
        expect(bundled.hasSomali(id), isFalse);
      }
    });

    test('quiz uses the chosen language, with English fallback', () {
      final quiz = buildQuiz(names.names, length: 99, meaningOf: (d) => meanings.meaning(d, 'so'));
      final q2 = quiz.firstWhere((q) => q.answer.id == 2);
      expect(q2.meaningOf(q2.answer), 'Somali test meaning');
      final q3 = quiz.firstWhere((q) => q.answer.id == 3);
      expect(q3.meaningOf(q3.answer), n(3).meaning);
    });

    test('search finds Somali meanings too', () {
      final found = searchNames(
        names.names,
        'somali test',
        meaningOf: (d) => meanings.meaning(d, 'so'),
      );
      expect(found.map((d) => d.id), [2]);
    });

    testWidgets('screens show the Somali meaning, or English with a note', (tester) async {
      usePhoneSize(tester);
      await pumpApp(tester, language: 'so', meanings: meanings);
      expect(find.text('Somali test meaning'), findsWidgets, reason: 'list row of name 2');
      await tester.tap(find.text('Ar-Raḥīm'));
      await tester.pumpAndSettle();
      expect(find.text(n(3).meaning), findsWidgets);
      expect(find.text(const AppStringsSo().somaliMeaningMissing), findsOneWidget);
    });

    testWidgets('name of the day card uses the chosen language', (tester) async {
      usePhoneSize(tester);
      // Fixed test date: name of the day is 40.
      await pumpApp(tester, language: 'so', meanings: NameMeanings.fromSomali({40: 'Maanta'}));
      expect(
        find.descendant(of: find.byKey(const Key('name-of-day')), matching: find.text('Maanta')),
        findsOneWidget,
      );
    });
  });
}

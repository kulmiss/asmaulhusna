// Accessibility on every screen, light and dark: text contrast (WCAG AA),
// tap targets (48x48), labelled buttons, and 200% text without overflow.
//
// Text contrast: Flutter's pixel-based textContrastGuideline cannot read thin
// text over the star-lattice pattern and the soft gradient (it reports about
// 1.06 for text that measures 5:1 or more). So this test reads the real
// colour of every visible text and icon on screen and checks it, with the
// WCAG formula, against every paper colour of that theme.
import 'dart:math';

import 'package:asmaulhusna/src/theme/lantern_theme.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

/// WCAG 2.x contrast ratio.
double contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  final hi = la > lb ? la : lb, lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

/// Every surface that text sits on in this theme.
List<Color> paperOf(Brightness b) {
  final p = b == Brightness.dark ? LanternPalette.dark : LanternPalette.light;
  final s = buildLanternTheme(b).colorScheme;
  return [p.background, p.backgroundGlow, p.surface, p.surfaceStrong, s.secondaryContainer];
}

/// Material's opacity for disabled controls. WCAG 1.4.3 exempts inactive parts.
const _disabledAlpha = 0x61;

/// Problems with the colour of visible text and icons, or an empty list.
List<String> textContrastProblems(WidgetTester tester, Brightness b) {
  final p = b == Brightness.dark ? LanternPalette.dark : LanternPalette.light;
  final paper = paperOf(b);
  final problems = <String>{};
  for (final e in find.byType(RichText).evaluate()) {
    final r = e.renderObject! as RenderParagraph;
    void check(InlineSpan s, TextStyle? inherited) {
      final style = inherited?.merge(s.style) ?? s.style;
      final text = s is TextSpan ? (s.text ?? '') : '';
      final c = style?.color;
      if (text.trim().isNotEmpty && c != null && (c.a * 255).round() != _disabledAlpha) {
        final icon = (style?.fontFamily ?? '').contains('Icons');
        final size = style?.fontSize ?? 14;
        final bold = (style?.fontWeight ?? FontWeight.w400).value >= 700;
        // Icons and large text need 3:1; normal text needs 4.5:1.
        final need = icon || size >= 24 || (bold && size >= 18.66) ? 3.0 : 4.5;
        final onButton = c == p.onButton && contrast(c, p.buttonFill) >= need;
        final worst = paper.map((bg) => contrast(c, bg)).reduce((x, y) => x < y ? x : y);
        if (!onButton && worst < need) {
          final hex = c.toARGB32().toRadixString(16);
          final what = icon ? 'icon U+${text.runes.first.toRadixString(16)}' : '"${text.trim()}"';
          problems.add('$what colour $hex: ${worst.toStringAsFixed(2)} < $need');
        }
      }
      if (s is TextSpan) {
        for (final child in s.children ?? const <InlineSpan>[]) {
          check(child, style);
        }
      }
    }

    check(r.text, null);
  }
  return problems.toList();
}

typedef Go = Future<void> Function(WidgetTester tester);

Future<void> _tab(WidgetTester tester, String key) async {
  await tester.tap(find.byKey(Key('nav-$key')));
  await tester.pumpAndSettle();
}

/// Opens name 2. At 200% text it may be below the first screen, so scroll.
Future<void> _openRahman(WidgetTester tester) async {
  final name = find.text('Ar-Raḥmān');
  await tester.scrollUntilVisible(name, 300, scrollable: find.byType(Scrollable).first);
  await tester.pumpAndSettle();
  await tester.tap(name);
  await tester.pumpAndSettle();
}

final Map<String, Go> screens = {
  'names': (t) async {},
  'detail': (t) async {
    await _openRahman(t);
  },
  'learn': (t) => _tab(t, 'learn'),
  'learn back': (t) async {
    await _tab(t, 'learn');
    await t.tap(find.byKey(const Key('card-front')).first);
    await t.pumpAndSettle();
  },
  'quiz start': (t) => _tab(t, 'quiz'),
  'quiz question': (t) async {
    await _tab(t, 'quiz');
    await t.tap(find.byKey(const Key('quiz-start-10')));
    await t.pumpAndSettle();
    // With big text the answers can be below the question.
    final option = find.byKey(const Key('quiz-option-0'));
    await t.scrollUntilVisible(option, 200, scrollable: find.byType(Scrollable).last);
    await t.tap(option);
    await t.pumpAndSettle();
  },
  'favourites': (t) => _tab(t, 'favourites'),
  'settings': (t) => _tab(t, 'settings'),
  'tasbih': (t) async {
    await _openRahman(t);
    await t.tap(find.byKey(const Key('open-tasbih')));
    await t.pumpAndSettle();
  },
};

void main() {
  setUpAll(loadAppFonts);

  for (final lang in ['en', 'so']) {
    for (final b in Brightness.values) {
      for (final e in screens.entries) {
        testWidgets('${e.key} ($lang, ${b.name}): contrast, tap targets, labels', (tester) async {
          usePhoneSize(tester);
          tester.platformDispatcher.platformBrightnessTestValue = b;
          addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
          final handle = tester.ensureSemantics();
          await pumpApp(tester, firebase: true, language: lang, quizRandom: Random(7));
          await e.value(tester);
          expect(textContrastProblems(tester, b), isEmpty);
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          handle.dispose();
        });
      }
    }
  }

  for (final lang in ['en', 'so']) {
    for (final e in screens.entries) {
      testWidgets('${e.key} ($lang): 200% text, no overflow', (tester) async {
        usePhoneSize(tester);
        tester.platformDispatcher.textScaleFactorTestValue = 2.0;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await pumpApp(tester, firebase: true, language: lang, quizRandom: Random(7));
        await e.value(tester);
        expect(tester.takeException(), isNull);
      });
    }
  }
}

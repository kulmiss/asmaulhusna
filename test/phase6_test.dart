// Phase 6: long Arabic marquee, neutral update wording, back-to-top button.
import 'dart:convert';
import 'dart:io';

import 'package:asmaulhusna/src/data/names_repository.dart';
import 'package:asmaulhusna/src/state/favourites_controller.dart';
import 'package:asmaulhusna/src/ui/strings.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fakes.dart';
import 'helpers.dart';

Future<void> _openName(WidgetTester tester, String number, String finderText) async {
  await tester.enterText(find.byKey(const Key('search')), number);
  await tester.pump(const Duration(milliseconds: 500));
  await tester.tap(find.textContaining(finderText));
  // Not pumpAndSettle: a marquee runs for ever.
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

double _marqueeShift(WidgetTester tester) => tester
    .widget<Transform>(find.byKey(const Key('arabic-marquee-shift')))
    .transform
    .getTranslation()
    .x;

void main() {
  group('long Arabic on the detail screen', () {
    testWidgets('name 85 is too wide: it scrolls slowly and loops', (tester) async {
      usePhoneSize(tester);
      await pumpApp(tester);
      await _openName(tester, '85', 'Dhul');
      expect(find.byKey(const Key('arabic-marquee')), findsOneWidget);
      expect(find.byKey(const Key('arabic-static')), findsNothing);
      final start = _marqueeShift(tester);
      expect(start, 0, reason: 'starts still, showing the beginning of the name');

      await tester.pump(const Duration(seconds: 4));
      final later = _marqueeShift(tester);
      expect(later, isNot(0));
      // Slow: well under 60 logical pixels a second after the pause.
      expect(later.abs(), lessThan(60 * 4));

      // It keeps going (loops) and never throws.
      await tester.pump(const Duration(seconds: 30));
      expect(find.byKey(const Key('arabic-marquee')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a short name stays still', (tester) async {
      usePhoneSize(tester);
      await pumpApp(tester);
      await _openName(tester, '2', 'Ar-Raḥmān');
      expect(find.byKey(const Key('arabic-static')), findsOneWidget);
      expect(find.byKey(const Key('arabic-marquee')), findsNothing);
      await tester.pumpAndSettle();
    });

    testWidgets('reduce motion: name 85 is still and shrunk to fit', (tester) async {
      usePhoneSize(tester);
      tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
        disableAnimations: true,
      );
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      await pumpApp(tester);
      await _openName(tester, '85', 'Dhul');
      expect(find.byKey(const Key('arabic-fit')), findsOneWidget);
      expect(find.byKey(const Key('arabic-marquee')), findsNothing);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });

  group('draft banner', () {
    testWidgets('all 99 approved: no "Draft" banner or "Needs review" badge', (tester) async {
      usePhoneSize(tester);
      await pumpApp(tester);
      expect(find.text(AppText.reviewBanner), findsNothing);
      await _openName(tester, '2', 'Ar-Raḥmān');
      expect(find.text(AppText.needsReview), findsNothing);
    });

    testWidgets('if a name were not approved, the banner would come back', (tester) async {
      usePhoneSize(tester);
      final raw =
          jsonDecode(File(NamesRepository.assetPath).readAsStringSync()) as Map<String, Object?>;
      ((raw['names']! as List<Object?>).first! as Map<String, Object?>)['status'] = 'needs_review';
      await pumpApp(tester, names: NamesRepository.parse(jsonEncode(raw)));
      expect(find.byKey(const Key('review-banner')), findsOneWidget);
    });
  });

  group('no "Kulmiss" anywhere the user can see', () {
    test('app code and shown content never say Kulmiss', () {
      final hits = <String>[];
      for (final f in Directory('lib').listSync(recursive: true).whereType<File>()) {
        if (!f.path.endsWith('.dart')) continue;
        final lines = f.readAsLinesSync();
        for (var i = 0; i < lines.length; i++) {
          if (lines[i].toLowerCase().contains('kulmis')) hits.add('${f.path}:${i + 1}');
        }
      }
      final content =
          jsonDecode(File('content/names-review.json').readAsStringSync()) as Map<String, Object?>;
      for (final row in (content['names']! as List<Object?>).cast<Map<String, Object?>>()) {
        for (final e in row.entries) {
          if ('${e.value}'.toLowerCase().contains('kulmis')) hits.add('name ${row['id']} ${e.key}');
        }
      }
      expect(hits, isEmpty);
    });

    testWidgets('settings: "App updates" section with neutral wording', (tester) async {
      usePhoneSize(tester);
      await pumpApp(tester, pushService: FakePush());
      await tester.tap(
        find.descendant(of: find.byType(NavigationBar), matching: find.text('Settings')),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('APP UPDATES'), 200);
      expect(find.text('Occasional app updates'), findsOneWidget);
      await tester.scrollUntilVisible(find.textContaining('Version 1.0.0 (1)'), 200);
      expect(find.textContaining('Kulmiss'), findsNothing);
    });
  });

  group('back to top', () {
    final button = find.byKey(const Key('back-to-top'));

    testWidgets('names list: shows after scrolling down, scrolls smoothly back up', (tester) async {
      usePhoneSize(tester);
      final handle = tester.ensureSemantics();
      await pumpApp(tester);
      expect(button, findsNothing, reason: 'hidden at the top');

      await tester.drag(find.byType(CustomScrollView).first, const Offset(0, -3000));
      await tester.pumpAndSettle();
      expect(button, findsOneWidget);
      expect(find.bySemanticsLabel('Back to top'), findsOneWidget);
      expect(find.text('Ar-Raḥmān'), findsNothing);

      await tester.tap(button);
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Ar-Raḥmān'), findsNothing, reason: 'smooth, not a jump');
      await tester.pumpAndSettle();
      expect(find.text('Ar-Raḥmān'), findsOneWidget);
      expect(button, findsNothing, reason: 'hides again near the top');
      handle.dispose();
    });

    testWidgets('favourites list has it too', (tester) async {
      usePhoneSize(tester);
      await pumpApp(
        tester,
        prefsValues: {
          FavouritesController.prefsEntry: [for (var i = 1; i <= 40; i++) '$i'],
        },
      );
      await tester.tap(
        find.descendant(of: find.byType(NavigationBar), matching: find.text('Favourites')),
      );
      await tester.pumpAndSettle();
      expect(button, findsNothing);
      await tester.drag(find.byType(CustomScrollView).last, const Offset(0, -2500));
      await tester.pumpAndSettle();
      expect(button, findsOneWidget);
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(button, findsNothing);
      expect(find.text('Favourites').hitTestable(), findsWidgets);
    });

    testWidgets('reduce motion: jumps straight to the top', (tester) async {
      usePhoneSize(tester);
      tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
        disableAnimations: true,
      );
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      await pumpApp(tester);
      await tester.drag(find.byType(CustomScrollView).first, const Offset(0, -3000));
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pump();
      await tester.pump();
      expect(find.text('Ar-Raḥmān'), findsOneWidget);
    });
  });
}

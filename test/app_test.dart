import 'package:asmaulhusna/src/audio/audio_catalog.dart';
import 'package:asmaulhusna/src/state/favourites_controller.dart';
import 'package:asmaulhusna/src/state/settings_controller.dart';
import 'package:asmaulhusna/src/theme/lantern_theme.dart';
import 'package:asmaulhusna/src/ui/motion.dart';
import 'package:asmaulhusna/src/ui/strings.dart';
import 'package:asmaulhusna/l10n/app_strings.g.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'audio_test.dart' show FakeBackend;
import 'helpers.dart';

Color _scaffoldBg(WidgetTester tester) =>
    Theme.of(tester.element(find.byType(NavigationBar))).scaffoldBackgroundColor;

void main() {
  testWidgets('home shows the list, no draft banner (all approved) and no play buttons', (
    tester,
  ) async {
    usePhoneSize(tester);
    await pumpApp(tester);
    expect(find.text(AppText.appName), findsOneWidget);
    expect(find.text(AppText.titleArabic), findsOneWidget);
    expect(find.byKey(const Key('review-banner')), findsNothing);
    expect(find.text(const AppStringsEn().reviewBanner), findsNothing);
    expect(find.text('99 names'), findsOneWidget);
    expect(find.text('Ar-Raḥmān'), findsOneWidget);
    expect(find.byKey(const Key('play-all')), findsNothing);
  });

  testWidgets('search filters, shows empty state, and clears', (tester) async {
    usePhoneSize(tester);
    await pumpApp(tester);
    await tester.enterText(find.byKey(const Key('search')), 'quddus');
    await tester.pumpAndSettle();
    expect(find.text('Al-Quddūs'), findsOneWidget);
    expect(find.text('Ar-Raḥmān'), findsNothing);

    await tester.enterText(find.byKey(const Key('search')), 'zzzz');
    await tester.pumpAndSettle();
    expect(find.text('No name matches your search.'), findsOneWidget);

    await tester.tap(find.byTooltip('Clear search'));
    await tester.pumpAndSettle();
    expect(find.text('Ar-Raḥmān'), findsOneWidget);
  });

  testWidgets('detail: big Arabic, sources, no play without audio, swipe', (tester) async {
    usePhoneSize(tester);
    await pumpApp(tester);
    await tester.tap(find.text('Ar-Raḥmān'));
    await tester.pumpAndSettle();
    expect(find.text('2 / 99'), findsOneWidget);
    expect(find.text(realNames().byId(2).arabic), findsOneWidget);
    expect(find.text('Arabic spelling: Qurʾān 59:22 (Tanzil)'), findsOneWidget);
    expect(find.text(const AppStringsEn().needsReview), findsNothing);
    expect(find.byKey(const Key('play-name')), findsNothing);

    await tester.fling(find.byType(PageView), const Offset(-400, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text('3 / 99'), findsOneWidget);
  });

  testWidgets('a name not in the Quran cites Tirmidhi', (tester) async {
    usePhoneSize(tester);
    await pumpApp(tester);
    await tester.enterText(find.byKey(const Key('search')), '21');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Al-Qābiḍ'));
    await tester.pumpAndSettle();
    expect(find.text('Arabic: Jāmiʿ at-Tirmidhī 3507'), findsOneWidget);
  });

  testWidgets('verse number is hidden where the owner chose so (43)', (tester) async {
    usePhoneSize(tester);
    await pumpApp(tester);
    await tester.enterText(find.byKey(const Key('search')), '43');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Al-Karīm'));
    await tester.pumpAndSettle();
    expect(find.text('Arabic spelling: from the Qurʾān (Tanzil)'), findsOneWidget);
    expect(find.textContaining('44:49'), findsNothing);
  });

  testWidgets('favourite from detail shows in Favourites tab and is saved', (tester) async {
    usePhoneSize(tester);
    final app = await pumpApp(tester);
    await tester.tap(find.text('Ar-Raḥmān'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Add to favourites'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Remove from favourites'), findsOneWidget);
    expect(app.prefs.getStringList(FavouritesController.prefsEntry), ['2']);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Favourites').last);
    await tester.pumpAndSettle();
    expect(find.text('Ar-Raḥmān'), findsOneWidget);
    expect(find.textContaining('No favourites yet'), findsNothing);
  });

  testWidgets('favourites tab empty state', (tester) async {
    usePhoneSize(tester);
    await pumpApp(tester);
    await tester.tap(find.text('Favourites').last);
    await tester.pumpAndSettle();
    expect(find.textContaining('No favourites yet'), findsOneWidget);
  });

  testWidgets('theme switch: light, dark, and back to phone', (tester) async {
    usePhoneSize(tester);
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    final app = await pumpApp(tester);
    expect(_scaffoldBg(tester), LanternPalette.light.background);

    await tester.tap(find.text('Settings').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(_scaffoldBg(tester), LanternPalette.dark.background);
    expect(app.prefs.getString(SettingsController.themeKey), 'dark');

    await tester.tap(find.text('Phone'));
    await tester.pumpAndSettle();
    expect(_scaffoldBg(tester), LanternPalette.light.background);
  });

  testWidgets('follows the phone dark mode by default', (tester) async {
    usePhoneSize(tester);
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await pumpApp(tester);
    expect(_scaffoldBg(tester), LanternPalette.dark.background);
  });

  testWidgets('with approved audio: play buttons appear only where audio exists', (tester) async {
    usePhoneSize(tester);
    final backend = FakeBackend();
    final app = await pumpApp(
      tester,
      audio: const AudioCatalog({2: 'assets/audio/002.m4a'}),
      backend: () => backend,
    );
    expect(find.byKey(const Key('play-all')), findsOneWidget);
    await tester.tap(find.text('Ar-Raḥmān'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('play-name')), findsOneWidget);
    await tester.tap(find.byKey(const Key('play-name')));
    await tester.pump();
    expect(backend.queue, ['assets/audio/002.m4a']);
    expect(app.audio.isPlaying(2), isTrue);
    expect(find.byTooltip('Stop'), findsOneWidget);

    await tester.fling(find.byType(PageView), const Offset(-400, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('play-name')), findsNothing);
  });

  testWidgets('large text (200%) causes no overflow on list and detail', (tester) async {
    usePhoneSize(tester);
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpApp(tester);
    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(
      find.byKey(const Key('search')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.enterText(find.byKey(const Key('search')), '85');
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Dhul'));
    // Name 85 scrolls (marquee), so it never settles: let it run a while.
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('screen reader labels on list rows and buttons', (tester) async {
    usePhoneSize(tester);
    final handle = tester.ensureSemantics();
    await pumpApp(tester);
    expect(find.bySemanticsLabel(RegExp(r'^Name 2\. Ar-Raḥmān\.')), findsOneWidget);
    await tester.tap(find.text('Ar-Raḥmān'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Arabic: Ar-Raḥmān'), findsOneWidget);
    expect(find.bySemanticsLabel('Content needs review'), findsNothing, reason: 'all approved');
    expect(find.byTooltip('Add to favourites'), findsOneWidget);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    handle.dispose();
  });

  test('page transitions skip motion when reduce motion is on', () {
    final theme = buildLanternTheme(Brightness.light);
    expect(
      theme.pageTransitionsTheme.builders[TargetPlatform.android],
      isA<GentlePageTransitionsBuilder>(),
    );
  });

  testWidgets('reduce motion: opening a name needs no animation frames', (tester) async {
    usePhoneSize(tester);
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
      disableAnimations: true,
    );
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await pumpApp(tester);
    await tester.tap(find.text('Ar-Raḥmān'));
    await tester.pump(); // push
    await tester.pump(); // first frame of the new route
    expect(find.text('2 / 99'), findsOneWidget);
    final fades = find.ancestor(of: find.text('2 / 99'), matching: find.byType(FadeTransition));
    for (final e in fades.evaluate()) {
      expect((e.widget as FadeTransition).opacity.value, 1.0);
    }
  });

  testWidgets('reduce motion turns the fade off', (tester) async {
    await tester.pumpWidget(
      const MediaQuery(
        data: MediaQueryData(disableAnimations: true),
        child: FadeIn(child: SizedBox(key: Key('child'))),
      ),
    );
    expect(find.byType(TweenAnimationBuilder<double>), findsNothing);
    expect(find.byKey(const Key('child')), findsOneWidget);

    await tester.pumpWidget(
      const MediaQuery(
        data: MediaQueryData(),
        child: FadeIn(child: SizedBox(key: Key('child'))),
      ),
    );
    expect(find.byType(TweenAnimationBuilder<double>), findsOneWidget);
  });
}

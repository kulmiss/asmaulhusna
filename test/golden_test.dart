// Golden (screenshot) tests with the real fonts. Update on purpose only:
//   flutter test --update-goldens test/golden_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fakes.dart';
import 'helpers.dart';

Future<void> _shoot(
  WidgetTester tester,
  String name,
  Brightness brightness, {
  Future<void> Function()? go,
  FakePush? push,
  int appOpens = 1,
}) async {
  await loadAppFonts();
  usePhoneSize(tester);
  tester.platformDispatcher.platformBrightnessTestValue = brightness;
  addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
  await pumpApp(tester, pushService: push, appOpens: appOpens);
  if (go != null) await go();
  await tester.pumpAndSettle();
  await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/$name.png'));
}

void main() {
  for (final b in Brightness.values) {
    final mode = b.name;

    testWidgets('list $mode', (tester) => _shoot(tester, 'list_$mode', b));

    testWidgets(
      'detail $mode',
      (tester) => _shoot(
        tester,
        'detail_$mode',
        b,
        go: () async {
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
        go: () async {
          await tester.enterText(find.byKey(const Key('search')), '85');
          await tester.pumpAndSettle();
          await tester.tap(find.textContaining('Dhul'));
          await tester.pumpAndSettle();
        },
      ),
    );

    testWidgets(
      'settings $mode',
      (tester) => _shoot(
        tester,
        'settings_$mode',
        b,
        go: () async {
          await tester.tap(find.text('Settings').last);
          await tester.pumpAndSettle();
        },
      ),
    );

    testWidgets(
      'push ask $mode',
      (tester) => _shoot(tester, 'push_ask_$mode', b, push: FakePush(), appOpens: 2),
    );
  }
}

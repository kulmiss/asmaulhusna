import 'package:asmaulhusna/src/state/favourites_controller.dart';
import 'package:asmaulhusna/src/state/settings_controller.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<SharedPreferences> _prefs([Map<String, Object> values = const {}]) async {
  SharedPreferences.setMockInitialValues(values);
  return SharedPreferences.getInstance();
}

void main() {
  group('FavouritesController', () {
    test('starts empty', () async {
      final c = FavouritesController(await _prefs(), maxId: 99);
      expect(c.ids, isEmpty);
      expect(c.isFavourite(1), isFalse);
    });

    test('toggle adds, removes and saves', () async {
      final prefs = await _prefs();
      final c = FavouritesController(prefs, maxId: 99);
      var notified = 0;
      c.addListener(() => notified++);
      await c.toggle(7);
      await c.toggle(3);
      expect(c.ids, [3, 7]);
      expect(prefs.getStringList(FavouritesController.prefsEntry), ['3', '7']);
      await c.toggle(7);
      expect(c.ids, [3]);
      expect(notified, 3);
      expect(FavouritesController(prefs, maxId: 99).ids, [3]);
    });

    test('ignores broken saved values', () async {
      final c = FavouritesController(
        await _prefs({
          FavouritesController.prefsEntry: ['5', 'abc', '0', '100', '-2', '5'],
        }),
        maxId: 99,
      );
      expect(c.ids, [5]);
    });

    test('rejects ids outside 1..99', () async {
      final c = FavouritesController(await _prefs(), maxId: 99);
      expect(() => c.toggle(0), throwsRangeError);
      expect(() => c.toggle(100), throwsRangeError);
    });
  });

  group('SettingsController', () {
    test('defaults to following the phone', () async {
      final s = SettingsController(await _prefs());
      expect(s.themeMode, AppThemeMode.system);
      expect(s.resolve(Brightness.dark), Brightness.dark);
      expect(s.resolve(Brightness.light), Brightness.light);
    });

    test('saves and restores the choice', () async {
      final prefs = await _prefs();
      final s = SettingsController(prefs);
      await s.setThemeMode(AppThemeMode.dark);
      expect(s.resolve(Brightness.light), Brightness.dark);
      expect(SettingsController(prefs).themeMode, AppThemeMode.dark);
    });

    test('unknown saved value falls back to phone', () async {
      final s = SettingsController(await _prefs({SettingsController.themeKey: 'purple'}));
      expect(s.themeMode, AppThemeMode.system);
    });

    test('setting the same mode does not notify', () async {
      final s = SettingsController(await _prefs());
      var notified = 0;
      s.addListener(() => notified++);
      await s.setThemeMode(AppThemeMode.system);
      expect(notified, 0);
    });
  });
}

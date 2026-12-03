import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// App theme choice. [system] follows the phone.
enum AppThemeMode { system, light, dark }

class SettingsController extends ChangeNotifier {
  SettingsController(this._prefs)
    : _themeMode = AppThemeMode.values.firstWhere(
        (m) => m.name == _prefs.getString(themeKey),
        orElse: () => AppThemeMode.system,
      );

  static const themeKey = 'settings.theme.v1';

  final SharedPreferences _prefs;
  AppThemeMode _themeMode;

  AppThemeMode get themeMode => _themeMode;

  Future<void> setThemeMode(AppThemeMode mode) async {
    if (mode == _themeMode) return;
    _themeMode = mode;
    notifyListeners();
    await _prefs.setString(themeKey, mode.name);
  }

  /// Which brightness to use, given the phone's current setting.
  Brightness resolve(Brightness platform) => switch (_themeMode) {
    AppThemeMode.system => platform,
    AppThemeMode.light => Brightness.light,
    AppThemeMode.dark => Brightness.dark,
  };
}

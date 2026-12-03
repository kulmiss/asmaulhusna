import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// App theme choice. [system] follows the phone.
enum AppThemeMode { system, light, dark }

class SettingsController extends ChangeNotifier {
  SettingsController(this._prefs)
    : _themeMode = AppThemeMode.values.firstWhere(
        (m) => m.name == _prefs.getString(themeKey),
        orElse: () => AppThemeMode.system,
      ),
      _language = switch (_prefs.getString(languageKey)) {
        final code? when supportedLanguages.contains(code) => code,
        _ => null,
      };

  static const themeKey = 'settings.theme.v1';
  static const languageKey = 'settings.language.v1';

  /// English and Somali (Af-Soomaali).
  static const supportedLanguages = ['en', 'so'];

  final SharedPreferences _prefs;
  AppThemeMode _themeMode;
  String? _language;

  /// The chosen language, or null before the first-open picker.
  String? get language => _language;

  /// Language to highlight in the picker: the phone's, if we have it.
  static String suggestedLanguage(List<Locale> phoneLocales) {
    for (final l in phoneLocales) {
      if (supportedLanguages.contains(l.languageCode)) return l.languageCode;
    }
    return 'en';
  }

  Future<void> setLanguage(String code) async {
    if (!supportedLanguages.contains(code)) throw ArgumentError.value(code, 'code');
    if (code == _language) return;
    _language = code;
    notifyListeners();
    await _prefs.setString(languageKey, code);
  }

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

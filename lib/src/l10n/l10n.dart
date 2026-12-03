import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoLocalizations, DefaultCupertinoLocalizations;
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../app_scope.dart';
import '../data/divine_name.dart';
import 'strings_for.dart';

export 'strings_for.dart';

/// English and Somali. Somali is written left to right; Arabic names keep
/// their own right-to-left direction where they are shown.
const supportedLocales = [Locale('en'), Locale('so')];

class AppStringsDelegate extends LocalizationsDelegate<AppStrings> {
  const AppStringsDelegate();

  @override
  bool isSupported(Locale locale) => supportedLocales.contains(Locale(locale.languageCode));

  @override
  Future<AppStrings> load(Locale locale) => SynchronousFuture(stringsFor(locale.languageCode));

  @override
  bool shouldReload(AppStringsDelegate old) => false;
}

/// Material's own words (dialog buttons, time picker, back) in Somali.
/// Anything not listed here stays in English.
class SomaliMaterialLocalizations extends DefaultMaterialLocalizations {
  const SomaliMaterialLocalizations();

  @override
  String get okButtonLabel => 'Haye';
  @override
  String get cancelButtonLabel => 'Ka noqo';
  @override
  String get backButtonTooltip => 'Dib u noqo';
  @override
  String get closeButtonTooltip => 'Xir';
  @override
  String get timePickerDialHelpText => 'Dooro waqtiga';
  @override
  String get timePickerInputHelpText => 'Geli waqtiga';
  @override
  String get timePickerHourLabel => 'Saac';
  @override
  String get timePickerMinuteLabel => 'Daqiiqad';
  @override
  String get dialModeButtonLabel => 'U beddel saacadda wareegsan';
  @override
  String get inputTimeModeButtonLabel => 'U beddel qorista waqtiga';
}

class LanternMaterialLocalizationsDelegate extends LocalizationsDelegate<MaterialLocalizations> {
  const LanternMaterialLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => supportedLocales.contains(Locale(locale.languageCode));

  @override
  Future<MaterialLocalizations> load(Locale locale) => SynchronousFuture(
    locale.languageCode == 'so'
        ? const SomaliMaterialLocalizations()
        : const DefaultMaterialLocalizations(),
  );

  @override
  bool shouldReload(LanternMaterialLocalizationsDelegate old) => false;
}

/// Somali reads left to right, like English.
class LtrWidgetsLocalizationsDelegate extends LocalizationsDelegate<WidgetsLocalizations> {
  const LtrWidgetsLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => supportedLocales.contains(Locale(locale.languageCode));

  @override
  Future<WidgetsLocalizations> load(Locale locale) =>
      SynchronousFuture(const DefaultWidgetsLocalizations());

  @override
  bool shouldReload(LtrWidgetsLocalizationsDelegate old) => false;
}

/// The app has no iOS-style screens; Somali uses the English defaults here.
class CupertinoFallbackLocalizationsDelegate extends LocalizationsDelegate<CupertinoLocalizations> {
  const CupertinoFallbackLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => supportedLocales.contains(Locale(locale.languageCode));

  @override
  Future<CupertinoLocalizations> load(Locale locale) =>
      SynchronousFuture(const DefaultCupertinoLocalizations());

  @override
  bool shouldReload(CupertinoFallbackLocalizationsDelegate old) => false;
}

const appLocalizationsDelegates = <LocalizationsDelegate<Object?>>[
  AppStringsDelegate(),
  LanternMaterialLocalizationsDelegate(),
  CupertinoFallbackLocalizationsDelegate(),
  LtrWidgetsLocalizationsDelegate(),
];

extension L10nContext on BuildContext {
  /// All text in the chosen language.
  AppStrings get strings => Localizations.of<AppStrings>(this, AppStrings) ?? const AppStringsEn();

  /// The meaning of [name] in the chosen language (English if missing).
  String meaningOf(DivineName name) =>
      AppScope.of(this).meanings.meaning(name, strings.languageCode);
}

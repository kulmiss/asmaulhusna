import '../../l10n/app_strings.g.dart';

export '../../l10n/app_strings.g.dart';

/// Text for a language code ('so' = Somali; anything else = English).
AppStrings stringsFor(String? languageCode) =>
    languageCode == 'so' ? const AppStringsSo() : const AppStringsEn();

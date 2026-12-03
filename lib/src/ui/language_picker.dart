import 'package:material_ui/material_ui.dart';

import '../app_scope.dart';
import '../l10n/l10n.dart';
import '../state/settings_controller.dart';
import '../theme/lantern_theme.dart';
import '../theme/patterns.dart';
import 'strings.dart';

/// First open only: "Choose your language". Shown in both languages, so
/// everyone can read it. The phone's language is highlighted first.
class LanguagePickerScreen extends StatefulWidget {
  const LanguagePickerScreen({super.key});

  @override
  State<LanguagePickerScreen> createState() => _LanguagePickerScreenState();
}

class _LanguagePickerScreenState extends State<LanguagePickerScreen> {
  late String _selected = SettingsController.suggestedLanguage(
    WidgetsBinding.instance.platformDispatcher.locales,
  );

  @override
  Widget build(BuildContext context) {
    final p = LanternPalette.of(context);
    final text = Theme.of(context).textTheme;
    const en = AppStringsEn(), so = AppStringsSo();
    final chosen = stringsFor(_selected);
    return Scaffold(
      body: LanternBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Center(child: NumberMedallion(number: 99, size: 64)),
                    const SizedBox(height: 18),
                    Text(
                      AppText.titleArabic,
                      textAlign: TextAlign.center,
                      textDirection: TextDirection.rtl,
                      style: TextStyle(
                        fontFamily: AppFonts.arabic,
                        fontSize: 30,
                        height: 1.6,
                        color: p.goldText,
                      ),
                    ),
                    const SizedBox(height: 22),
                    Semantics(
                      header: true,
                      child: Text(
                        en.pickerTitle,
                        textAlign: TextAlign.center,
                        style: text.headlineMedium,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      so.pickerTitle,
                      textAlign: TextAlign.center,
                      style: text.titleMedium?.copyWith(color: p.inkMuted),
                    ),
                    const SizedBox(height: 26),
                    _Option(
                      key: const Key('language-en'),
                      label: en.languageEnglish,
                      selected: _selected == 'en',
                      onTap: () => setState(() => _selected = 'en'),
                    ),
                    const SizedBox(height: 12),
                    _Option(
                      key: const Key('language-so'),
                      label: so.languageSomali,
                      selected: _selected == 'so',
                      onTap: () => setState(() => _selected = 'so'),
                    ),
                    const SizedBox(height: 26),
                    FilledButton(
                      key: const Key('language-continue'),
                      style: FilledButton.styleFrom(
                        backgroundColor: p.buttonFill,
                        foregroundColor: p.onButton,
                        minimumSize: const Size.fromHeight(52),
                      ),
                      onPressed: () => AppScope.of(context).settings.setLanguage(_selected),
                      child: Text(chosen.pickerContinue),
                    ),
                    const SizedBox(height: 12),
                    Text(chosen.pickerNote, textAlign: TextAlign.center, style: text.bodySmall),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Option extends StatelessWidget {
  const _Option({super.key, required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = LanternPalette.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      container: true,
      button: true,
      inMutuallyExclusiveGroup: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: selected ? scheme.secondaryContainer : p.surface.withValues(alpha: 0.9),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: selected ? p.gold : p.line, width: selected ? 2 : 1),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: Theme.of(context).textTheme.titleLarge
                        ?.copyWith(color: scheme.onSecondaryContainer),
                  ),
                ),
                Icon(
                  selected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                  color: p.goldText,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

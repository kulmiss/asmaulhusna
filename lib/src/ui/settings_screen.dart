import 'package:material_ui/material_ui.dart';

import '../app_scope.dart';
import '../state/settings_controller.dart';
import '../theme/lantern_theme.dart';
import 'strings.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final text = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 32),
      children: [
        Semantics(header: true, child: Text('Settings', style: text.displaySmall)),
        const SizedBox(height: 20),
        Text('THEME', style: text.labelSmall),
        const SizedBox(height: 10),
        ListenableBuilder(
          listenable: scope.settings,
          builder: (context, _) => SegmentedButton<AppThemeMode>(
            key: const Key('theme-mode'),
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(
                value: AppThemeMode.system,
                label: Text('Phone'),
                icon: Icon(Icons.phone_android),
              ),
              ButtonSegment(
                value: AppThemeMode.light,
                label: Text('Light'),
                icon: Icon(Icons.light_mode_outlined),
              ),
              ButtonSegment(
                value: AppThemeMode.dark,
                label: Text('Dark'),
                icon: Icon(Icons.dark_mode_outlined),
              ),
            ],
            selected: {scope.settings.themeMode},
            onSelectionChanged: (s) => scope.settings.setThemeMode(s.single),
          ),
        ),
        const SizedBox(height: 28),
        Text('ABOUT THE CONTENT', style: text.labelSmall),
        const SizedBox(height: 10),
        _InfoCard(
          lines: [
            'List of names: ${scope.names.listSource}.',
            'Arabic: copied word for word from the Tanzil Quran text where the name '
                'appears exactly; otherwise from the Arabic text of Jāmiʿ at-Tirmidhī 3507.',
            'Transliteration and meanings: Darussalam English translation of '
                'Jāmiʿ at-Tirmidhī 3507 (sunnah.com).',
            AppText.reviewBanner,
          ],
        ),
        const SizedBox(height: 20),
        Text('CREDITS', style: text.labelSmall),
        const SizedBox(height: 10),
        const _InfoCard(
          lines: [
            AppText.tanzilCredit,
            'Fonts: Amiri, Cormorant Garamond and Manrope, under the SIL Open Font Licence.',
            'Made by Kulmiss.',
          ],
        ),
      ],
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.lines});

  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    final p = LanternPalette.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.surface.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final l in lines)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Text(l, style: Theme.of(context).textTheme.bodySmall),
            ),
        ],
      ),
    );
  }
}

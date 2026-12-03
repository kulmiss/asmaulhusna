import 'package:material_ui/material_ui.dart';

import '../app_scope.dart';
import '../notifications/reminder_controller.dart';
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
        Text('DAILY REMINDER', style: text.labelSmall),
        const SizedBox(height: 6),
        const _ReminderSettings(),
        const _PushSettings(),
        const SizedBox(height: 28),
        Text('ABOUT THE CONTENT', style: text.labelSmall),
        const SizedBox(height: 10),
        _InfoCard(
          lines: [
            'List of names: ${scope.names.listSource}.',
            'Arabic: copied word for word from the Tanzil Quran text where the name '
                'appears exactly; otherwise from the Arabic text of Jāmiʿ at-Tirmidhī 3507.',
            'Transliteration and meanings: Darussalam English translations, used with '
                'permission (Jāmiʿ at-Tirmidhī 3507; four meanings from Hilali & Khan).',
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

void _notificationsOff(BuildContext context) {
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(
      content: Text(
        'Notifications are off for this app. You can allow them in your phone settings.',
      ),
    ),
  );
}

class _ReminderSettings extends StatelessWidget {
  const _ReminderSettings();

  @override
  Widget build(BuildContext context) {
    final reminders = AppScope.of(context).reminders;
    final text = Theme.of(context).textTheme;
    return ListenableBuilder(
      listenable: reminders,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SwitchListTile(
            key: const Key('reminder-switch'),
            contentPadding: EdgeInsets.zero,
            title: const Text('Remind me of the name of the day'),
            value: reminders.enabled,
            onChanged: (on) async {
              final ok = await reminders.setEnabled(on);
              if (!ok && context.mounted) _notificationsOff(context);
            },
          ),
          ListTile(
            key: const Key('reminder-time'),
            contentPadding: EdgeInsets.zero,
            enabled: reminders.enabled,
            title: const Text('Time'),
            trailing: Text(reminders.time.label, style: text.titleMedium),
            onTap: () async {
              final picked = await showTimePicker(
                context: context,
                initialTime: TimeOfDay(hour: reminders.time.hour, minute: reminders.time.minute),
              );
              if (picked != null) {
                await reminders.setTime(ReminderTime(picked.hour, picked.minute));
              }
            },
          ),
          Text('It may arrive a few minutes late. This saves battery.', style: text.bodySmall),
        ],
      ),
    );
  }
}

/// Shown only when push is set up (google-services.json present).
class _PushSettings extends StatelessWidget {
  const _PushSettings();

  @override
  Widget build(BuildContext context) {
    final push = AppScope.of(context).push;
    if (!push.available) return const SizedBox.shrink();
    final text = Theme.of(context).textTheme;
    return ListenableBuilder(
      listenable: push,
      builder: (context, _) => Padding(
        padding: const EdgeInsets.only(top: 22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('UPDATES', style: text.labelSmall),
            SwitchListTile(
              key: const Key('push-switch'),
              contentPadding: EdgeInsets.zero,
              title: const Text('Occasional updates from Kulmiss'),
              value: push.optedIn,
              onChanged: (on) async {
                final ok = await push.setOptIn(on);
                if (!ok && on && context.mounted) _notificationsOff(context);
              },
            ),
          ],
        ),
      ),
    );
  }
}

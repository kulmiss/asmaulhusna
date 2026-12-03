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
            showSelectedIcon: true,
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
            onSelectionChanged: (s) {
              scope.telemetry.event('theme', {'mode': s.single.name});
              scope.settings.setThemeMode(s.single);
            },
          ),
        ),
        const SizedBox(height: 28),
        Text('DAILY REMINDER', style: text.labelSmall),
        const SizedBox(height: 6),
        const _ReminderSettings(),
        const _PushSettings(),
        const _PrivacySettings(),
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
            if (scope.names.names.any((n) => n.needsReview)) AppText.reviewBanner,
          ],
        ),
        const SizedBox(height: 20),
        Text('CREDITS', style: text.labelSmall),
        const SizedBox(height: 10),
        _InfoCard(
          lines: [
            AppText.tanzilCredit,
            'Fonts: Amiri, Cormorant Garamond and Manrope, under the SIL Open Font Licence.',
            'Version ${scope.appVersion}.',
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
              if (ok && context.mounted) {
                AppScope.of(context).telemetry.event('reminder', {'on': on ? 1 : 0});
              }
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
            Text('APP UPDATES', style: text.labelSmall),
            SwitchListTile(
              key: const Key('push-switch'),
              contentPadding: EdgeInsets.zero,
              title: const Text('Occasional app updates'),
              value: push.optedIn,
              onChanged: (on) async {
                final ok = await push.setOptIn(on);
                if (ok && context.mounted) {
                  AppScope.of(context).telemetry.event('push_optin', {'on': on ? 1 : 0});
                }
                if (!ok && on && context.mounted) _notificationsOff(context);
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Shown only when Firebase is set up.
class _PrivacySettings extends StatelessWidget {
  const _PrivacySettings();

  @override
  Widget build(BuildContext context) {
    final telemetry = AppScope.of(context).telemetry;
    if (!telemetry.available) return const SizedBox.shrink();
    final text = Theme.of(context).textTheme;
    return ListenableBuilder(
      listenable: telemetry,
      builder: (context, _) => Padding(
        padding: const EdgeInsets.only(top: 22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('PRIVACY', style: text.labelSmall),
            SwitchListTile(
              key: const Key('telemetry-switch'),
              contentPadding: EdgeInsets.zero,
              title: const Text('Share anonymous usage and crash reports'),
              subtitle: const Text('No name, no email, no advertising ID. Helps fix problems.'),
              value: telemetry.enabled,
              onChanged: telemetry.setEnabled,
            ),
          ],
        ),
      ),
    );
  }
}

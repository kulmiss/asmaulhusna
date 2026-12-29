import 'package:material_ui/material_ui.dart';

import '../app_scope.dart';
import '../notifications/reminder_controller.dart';
import '../state/settings_controller.dart';
import '../theme/lantern_theme.dart';
import '../l10n/l10n.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final text = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 32),
      children: [
        Semantics(
          header: true,
          child: Text(context.strings.settingsTitle, style: text.displaySmall),
        ),
        const SizedBox(height: 20),
        Text(context.strings.languageHeader, style: text.labelSmall),
        const SizedBox(height: 10),
        ListenableBuilder(
          listenable: scope.settings,
          builder: (context, _) => SegmentedButton<String>(
            key: const Key('language'),
            showSelectedIcon: true,
            segments: [
              ButtonSegment(value: 'en', label: Text(context.strings.languageEnglish)),
              ButtonSegment(value: 'so', label: Text(context.strings.languageSomali)),
            ],
            selected: {scope.settings.language ?? 'en'},
            onSelectionChanged: (s) => scope.settings.setLanguage(s.single),
          ),
        ),
        const SizedBox(height: 28),
        Text(context.strings.themeHeader, style: text.labelSmall),
        const SizedBox(height: 10),
        ListenableBuilder(
          listenable: scope.settings,
          builder: (context, _) => SegmentedButton<AppThemeMode>(
            key: const Key('theme-mode'),
            showSelectedIcon: true,
            segments: [
              ButtonSegment(
                value: AppThemeMode.system,
                label: Text(context.strings.themePhone),
                icon: Icon(Icons.phone_android),
              ),
              ButtonSegment(
                value: AppThemeMode.light,
                label: Text(context.strings.themeLight),
                icon: Icon(Icons.light_mode_outlined),
              ),
              ButtonSegment(
                value: AppThemeMode.dark,
                label: Text(context.strings.themeDark),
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
        Text(context.strings.reminderHeader, style: text.labelSmall),
        const SizedBox(height: 6),
        const _ReminderSettings(),
        const _PushSettings(),
        const _PrivacySettings(),
        const SizedBox(height: 28),
        Text(context.strings.aboutHeader, style: text.labelSmall),
        const SizedBox(height: 10),
        _InfoCard(
          lines: [
            context.strings.aboutList(scope.names.listSource),
            context.strings.aboutArabic,
            context.strings.aboutMeanings,
            context.strings.aboutSomali,
            if (scope.names.names.any((n) => n.needsReview)) context.strings.reviewBanner,
          ],
        ),
        const SizedBox(height: 20),
        Text(context.strings.creditsHeader, style: text.labelSmall),
        const SizedBox(height: 10),
        _InfoCard(
          lines: [
            context.strings.tanzilCredit,
            context.strings.fontsCredit,
            context.strings.versionLine(scope.appVersion),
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
  ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(context.strings.notificationsOff)));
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
            title: Text(context.strings.reminderSwitch),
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
            title: Text(context.strings.reminderTime),
            // In the phone's own style: "8:00 PM" or "20:00".
            trailing: Text(
              TimeOfDay(hour: reminders.time.hour, minute: reminders.time.minute).format(context),
              style: text.titleMedium,
            ),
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
          if (reminders.enabled && reminders.onTime)
            Text(context.strings.reminderOnTime, style: text.bodySmall)
          else if (reminders.enabled) ...[
            Text(context.strings.reminderMayBeLate, style: text.bodySmall),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                key: const Key('reminder-on-time'),
                icon: const Icon(Icons.alarm_on_outlined),
                label: Text(context.strings.reminderAllowOnTime),
                onPressed: reminders.askOnTime,
              ),
            ),
          ],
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
            Text(context.strings.appUpdatesHeader, style: text.labelSmall),
            SwitchListTile(
              key: const Key('push-switch'),
              contentPadding: EdgeInsets.zero,
              title: Text(context.strings.appUpdatesSwitch),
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
            Text(context.strings.privacyHeader, style: text.labelSmall),
            SwitchListTile(
              key: const Key('telemetry-switch'),
              contentPadding: EdgeInsets.zero,
              title: Text(context.strings.privacySwitch),
              subtitle: Text(context.strings.privacySub),
              value: telemetry.enabled,
              onChanged: telemetry.setEnabled,
            ),
          ],
        ),
      ),
    );
  }
}

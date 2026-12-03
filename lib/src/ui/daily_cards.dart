import 'package:material_ui/material_ui.dart';

import '../app_scope.dart';
import '../theme/lantern_theme.dart';
import 'detail_screen.dart';

/// "Name of the day" card on the home screen.
class NameOfDayCard extends StatelessWidget {
  const NameOfDayCard({super.key});

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final p = LanternPalette.of(context);
    final text = Theme.of(context).textTheme;
    return ListenableBuilder(
      listenable: scope.daily,
      builder: (context, _) {
        final name = scope.names.byId(scope.daily.todayId);
        return Semantics(
          button: true,
          label: 'Name of the day: ${name.transliteration}. ${name.meaning}.',
          onTapHint: 'open',
          excludeSemantics: true,
          child: Material(
            key: const Key('name-of-day'),
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () => Navigator.of(context).push(
                detailRoute(
                  ids: [for (final n in scope.names.names) n.id],
                  initialIndex: name.id - 1,
                ),
              ),
              child: Ink(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: p.gold.withValues(alpha: 0.7)),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [p.surface, p.surfaceStrong],
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('NAME OF THE DAY', style: text.labelSmall),
                          const SizedBox(height: 2),
                          Text(name.transliteration, style: text.titleLarge),
                          Text(name.meaning, style: text.bodySmall),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    // Ends on the card's right edge, like the list below.
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Text(
                          name.arabic,
                          textDirection: TextDirection.rtl,
                          style: TextStyle(
                            fontFamily: AppFonts.arabic,
                            fontSize: 32,
                            height: 1.6,
                            color: p.arabic,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// A gentle, one-time question about push updates. Never on the first open.
class PushAskCard extends StatelessWidget {
  const PushAskCard({super.key});

  @override
  Widget build(BuildContext context) {
    final push = AppScope.of(context).push;
    final p = LanternPalette.of(context);
    final text = Theme.of(context).textTheme;
    return ListenableBuilder(
      listenable: push,
      builder: (context, _) {
        if (!push.shouldAsk) return const SizedBox.shrink();
        return Container(
          key: const Key('push-ask'),
          margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
          decoration: BoxDecoration(
            color: p.surface.withValues(alpha: 0.9),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: p.line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Stay in touch?', style: text.titleMedium),
              const SizedBox(height: 4),
              Text(
                'May we tell you now and then when a new version is available? '
                'You can change this any time in Settings.',
                style: text.bodySmall,
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(onPressed: push.decline, child: const Text('Not now')),
                  TextButton(
                    onPressed: () async {
                      final on = await push.accept();
                      if (on && context.mounted) {
                        AppScope.of(context).telemetry.event('push_optin', {'on': 1});
                      }
                      if (!on && context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Notifications are off for this app. You can allow them in your phone settings.',
                            ),
                          ),
                        );
                      }
                    },
                    child: const Text('Yes, please'),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

import 'package:material_ui/material_ui.dart';

import '../app_scope.dart';
import '../theme/lantern_theme.dart';
import '../l10n/l10n.dart';

/// Play/stop for one name. Shows nothing when that name has no approved audio.
class PlayNameButton extends StatelessWidget {
  const PlayNameButton({super.key, required this.id});

  final int id;

  @override
  Widget build(BuildContext context) {
    final audio = AppScope.of(context).audio;
    if (!audio.canPlay(id)) return const SizedBox.shrink();
    final p = LanternPalette.of(context);
    return ListenableBuilder(
      listenable: audio,
      builder: (context, _) {
        final playing = audio.isPlaying(id);
        return IconButton.filledTonal(
          key: const Key('play-name'),
          iconSize: 30,
          tooltip: playing ? context.strings.stop : context.strings.playRecitation,
          style: IconButton.styleFrom(
            backgroundColor: p.gold.withValues(alpha: 0.18),
            foregroundColor: p.goldText,
            minimumSize: const Size(56, 56),
          ),
          onPressed: () => playing ? audio.stop() : audio.playOne(id),
          icon: Icon(playing ? Icons.stop_rounded : Icons.play_arrow_rounded),
        );
      },
    );
  }
}

/// "Play all" for the list screen. Hidden until approved audio exists.
class PlayAllButton extends StatelessWidget {
  const PlayAllButton({super.key});

  @override
  Widget build(BuildContext context) {
    final audio = AppScope.of(context).audio;
    if (!audio.available) return const SizedBox.shrink();
    return ListenableBuilder(
      listenable: audio,
      builder: (context, _) {
        final on = audio.playingAll;
        return TextButton.icon(
          key: const Key('play-all'),
          onPressed: () => on ? audio.stop() : audio.playAll(),
          icon: Icon(on ? Icons.stop_rounded : Icons.play_circle_outline),
          label: Text(on ? context.strings.stop : context.strings.playAll),
        );
      },
    );
  }
}

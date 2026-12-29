import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app_scope.dart';
import '../data/divine_name.dart';
import '../tasbih/tasbih_controller.dart';
import '../theme/lantern_theme.dart';
import '../theme/patterns.dart';
import '../l10n/l10n.dart';

/// Tasbih for one name. Almost the whole screen is one big tap area.
class TasbihScreen extends StatelessWidget {
  const TasbihScreen({super.key, required this.name});

  final DivineName name;

  void _tap(BuildContext context, TasbihController t) {
    final tick = t.increment(name.id);
    if (tick.reachedGoal) {
      AppScope.of(context).telemetry.event('tasbih_goal', {'name_id': name.id, 'goal': t.goal});
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(context.strings.dailyGoalReached(t.goal))));
    }
    // Not awaited: the count must never wait for the vibration.
    if (t.vibrate) {
      unawaited(tick.reachedGoal ? HapticFeedback.vibrate() : HapticFeedback.lightImpact());
    }
  }

  Future<void> _confirmReset(BuildContext context, TasbihController t) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.strings.resetTodayQuestion),
        content: Text(context.strings.totalStays),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.strings.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.strings.reset),
          ),
        ],
      ),
    );
    if (ok ?? false) t.resetToday(name.id);
  }

  Future<void> _pickGoal(BuildContext context, TasbihController t) async {
    final picked = await showModalBottomSheet<int>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(title: Text(context.strings.dailyGoal)),
            for (final g in TasbihController.goalChoices)
              ListTile(
                title: Text('$g'),
                trailing: g == t.goal ? const Icon(Icons.check) : null,
                onTap: () => Navigator.pop(context, g),
              ),
            ListTile(
              title: Text(context.strings.otherGoal),
              onTap: () async {
                final custom = await _askNumber(context, t.goal);
                if (context.mounted) Navigator.pop(context, custom);
              },
            ),
          ],
        ),
      ),
    );
    if (picked != null) await t.setGoal(picked);
  }

  static Future<int?> _askNumber(BuildContext context, int current) => showDialog<int>(
    context: context,
    builder: (_) => _GoalNumberDialog(current: current),
  );

  @override
  Widget build(BuildContext context) {
    final t = AppScope.of(context).tasbih;
    final p = LanternPalette.of(context);
    final text = Theme.of(context).textTheme;
    return ListenableBuilder(
      // The daily clock too: at midnight "today" starts again from 0.
      listenable: Listenable.merge([t, AppScope.of(context).daily]),
      builder: (context, _) {
        final today = t.today(name.id);
        final total = t.total(name.id);
        return Scaffold(
          appBar: AppBar(
            title: Text(name.transliteration),
            actions: [
              IconButton(
                key: const Key('tasbih-vibrate'),
                tooltip: t.vibrate ? context.strings.vibrationOn : context.strings.vibrationOff,
                onPressed: () => t.setVibrate(!t.vibrate),
                icon: Icon(t.vibrate ? Icons.vibration : Icons.mobile_off),
              ),
              IconButton(
                key: const Key('tasbih-goal'),
                tooltip: context.strings.dailyGoal,
                onPressed: () => _pickGoal(context, t),
                icon: const Icon(Icons.flag_outlined),
              ),
              IconButton(
                key: const Key('tasbih-reset'),
                tooltip: context.strings.resetToday,
                onPressed: today == 0 ? null : () => _confirmReset(context, t),
                icon: const Icon(Icons.restart_alt),
              ),
            ],
          ),
          body: LanternBackground(
            child: SafeArea(
              top: false,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        name.arabic,
                        textDirection: TextDirection.rtl,
                        textScaler: TextScaler.noScaling,
                        style: TextStyle(
                          fontFamily: AppFonts.arabic,
                          fontWeight: FontWeight.w700,
                          fontSize: 52,
                          height: 1.7,
                          color: p.arabic,
                        ),
                      ),
                    ),
                  ),
                  Text(context.meaningOf(name), style: text.bodySmall, textAlign: TextAlign.center),
                  Expanded(
                    child: Semantics(
                      button: true,
                      liveRegion: true,
                      label: context.strings.tasbihCountLabel(today, t.goal, total),
                      onTapHint: context.strings.countOneHint,
                      excludeSemantics: true,
                      child: GestureDetector(
                        key: const Key('tasbih-tap'),
                        behavior: HitTestBehavior.opaque,
                        onTap: () => _tap(context, t),
                        child: Center(
                          child: LayoutBuilder(
                            builder: (context, c) {
                              final size = math.min(c.maxWidth, c.maxHeight) * 0.78;
                              return SizedBox.square(
                                dimension: size,
                                child: CustomPaint(
                                  painter: _Ring(
                                    progress: today / t.goal,
                                    track: p.line,
                                    color: p.gold,
                                  ),
                                  // Big text must stay inside the ring: shrink to fit.
                                  child: Padding(
                                    padding: EdgeInsets.all(size * 0.16),
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            '$today',
                                            key: const Key('tasbih-count'),
                                            style: TextStyle(
                                              fontFamily: AppFonts.ui,
                                              fontWeight: FontWeight.w700,
                                              fontSize: size * 0.26,
                                              color: p.ink,
                                            ),
                                          ),
                                          Text(
                                            context.strings.tasbihOfToday(t.goal),
                                            style: text.bodyMedium,
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            context.strings.tasbihTotal(total),
                                            style: text.bodySmall,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 18),
                    child: Text(context.strings.tapToCount, style: text.bodySmall),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _Ring extends CustomPainter {
  const _Ring({required this.progress, required this.track, required this.color});

  final double progress;
  final Color track;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * 0.045;
    final rect = (Offset.zero & size).deflate(stroke / 2);
    canvas.drawArc(
      rect,
      0,
      math.pi * 2,
      false,
      Paint()
        ..color = track
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke,
    );
    final sweep = math.pi * 2 * progress.clamp(0.0, 1.0);
    if (sweep > 0) {
      canvas.drawArc(
        rect,
        -math.pi / 2,
        sweep,
        false,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = stroke,
      );
    }
    // A quiet 8-point star in the middle.
    canvas.drawPath(
      octagramPath(size.center(Offset.zero), size.width * 0.33),
      Paint()
        ..color = color.withValues(alpha: 0.12)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(_Ring old) =>
      old.progress != progress || old.track != track || old.color != color;
}

/// Asks for a custom daily goal. Owns its text field, so the field lives as
/// long as the dialog (also during its closing animation).
class _GoalNumberDialog extends StatefulWidget {
  const _GoalNumberDialog({required this.current});

  final int current;

  @override
  State<_GoalNumberDialog> createState() => _GoalNumberDialogState();
}

class _GoalNumberDialogState extends State<_GoalNumberDialog> {
  late final _field = TextEditingController(text: '${widget.current}');

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  void _submit() {
    final v = int.tryParse(_field.text);
    if (v != null && v >= TasbihController.minGoal && v <= TasbihController.maxGoal) {
      Navigator.pop(context, v);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(context.strings.dailyGoal),
      content: TextField(
        controller: _field,
        autofocus: true,
        keyboardType: TextInputType.number,
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(4),
        ],
        decoration: InputDecoration(helperText: context.strings.goalRange),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(context.strings.cancel)),
        TextButton(onPressed: _submit, child: Text(context.strings.ok)),
      ],
    );
  }
}

import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../app_scope.dart';
import '../data/divine_name.dart';
import '../theme/lantern_theme.dart';
import '../theme/patterns.dart';
import 'motion.dart';
import '../l10n/l10n.dart';

enum _Deck { toLearn, all }

/// Flip cards: Arabic on the front, meaning on the back. Mark "I know it".
class LearnScreen extends StatefulWidget {
  const LearnScreen({super.key});

  @override
  State<LearnScreen> createState() => _LearnScreenState();
}

class _LearnScreenState extends State<LearnScreen> {
  _Deck _deck = _Deck.toLearn;
  List<int>? _ids; // fixed while the user works through it
  final _pages = PageController(viewportFraction: 0.88);
  int _index = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _rebuildDeck() {
    final learn = AppScope.of(context).learn;
    _ids = _deck == _Deck.toLearn ? learn.toLearn : [for (var i = 1; i <= learn.total; i++) i];
    _index = 0;
    if (_pages.hasClients) _pages.jumpToPage(0);
  }

  Future<void> _mark(int id, bool learned) async {
    final scope = AppScope.of(context);
    await scope.learn.setLearned(id, learned);
    if (learned) {
      scope.telemetry.event('learn_mark', {
        'name_id': id,
        'learned_count': scope.learn.learnedCount,
      });
      unawaited(scope.review.onLearnedCount(scope.learn.learnedCount));
    }
    if (!mounted) return;
    final ids = _ids!;
    // The last one in "To learn": show the "all learned" message.
    if (learned && _deck == _Deck.toLearn && scope.learn.toLearn.isEmpty) {
      setState(_rebuildDeck);
      return;
    }
    if (learned && _index < ids.length - 1) {
      final d = Motion.of(context);
      if (d == Duration.zero) {
        _pages.jumpToPage(_index + 1);
      } else {
        await _pages.nextPage(duration: d, curve: Curves.easeOutCubic);
      }
    }
  }

  Future<void> _confirmReset() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.strings.startAgainQuestion),
        content: Text(context.strings.startAgainBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.strings.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.strings.clear),
          ),
        ],
      ),
    );
    if (ok ?? false) {
      if (!mounted) return;
      await AppScope.of(context).learn.resetAll();
      setState(_rebuildDeck);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final learn = scope.learn;
    final p = LanternPalette.of(context);
    final text = Theme.of(context).textTheme;
    if (_ids == null) _rebuildDeck();
    final ids = _ids!;

    return ListenableBuilder(
      listenable: learn,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(context.strings.learnTitle, style: text.displaySmall),
                      ),
                    ),
                    if (learn.learnedCount > 0)
                      TextButton(onPressed: _confirmReset, child: Text(context.strings.startAgain)),
                  ],
                ),
                const SizedBox(height: 6),
                Semantics(
                  label: context.strings.learnedLabel(learn.learnedCount, learn.total),
                  excludeSemantics: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.strings.learnedShort(learn.learnedCount, learn.total),
                        key: const Key('learn-progress'),
                        style: text.bodySmall,
                      ),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(99),
                        child: LinearProgressIndicator(
                          value: learn.progress,
                          minHeight: 6,
                          color: p.gold,
                          backgroundColor: p.line,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                SegmentedButton<_Deck>(
                  showSelectedIcon: true,
                  segments: [
                    ButtonSegment(value: _Deck.toLearn, label: Text(context.strings.deckToLearn)),
                    ButtonSegment(value: _Deck.all, label: Text(context.strings.deckAll)),
                  ],
                  selected: {_deck},
                  onSelectionChanged: (s) => setState(() {
                    _deck = s.single;
                    _rebuildDeck();
                  }),
                ),
              ],
            ),
          ),
          Expanded(
            child: ids.isEmpty
                ? _AllLearned(
                    onReviewAll: () => setState(() {
                      _deck = _Deck.all;
                      _rebuildDeck();
                    }),
                  )
                : PageView.builder(
                    key: const Key('learn-deck'),
                    controller: _pages,
                    itemCount: ids.length,
                    onPageChanged: (i) => setState(() => _index = i),
                    itemBuilder: (context, i) => Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                      // Keyed by name: a flipped card never stays flipped for another name.
                      child: FlipCard(key: ValueKey(ids[i]), name: scope.names.byId(ids[i])),
                    ),
                  ),
          ),
          if (ids.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
              child: Builder(
                builder: (context) {
                  final id = ids[_index.clamp(0, ids.length - 1)];
                  final learned = learn.isLearned(id);
                  return Row(
                    children: [
                      Text('${_index + 1} / ${ids.length}', style: text.bodySmall),
                      const Spacer(),
                      if (learned)
                        OutlinedButton.icon(
                          key: const Key('unlearn'),
                          onPressed: () => _mark(id, false),
                          icon: const Icon(Icons.undo),
                          label: Text(context.strings.stillLearning),
                        )
                      else
                        FilledButton.icon(
                          key: const Key('learned'),
                          style: FilledButton.styleFrom(
                            backgroundColor: p.buttonFill,
                            foregroundColor: p.onButton,
                          ),
                          onPressed: () => _mark(id, true),
                          icon: const Icon(Icons.check),
                          label: Text(context.strings.iKnowIt),
                        ),
                    ],
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _AllLearned extends StatelessWidget {
  const _AllLearned({required this.onReviewAll});

  final VoidCallback onReviewAll;

  @override
  Widget build(BuildContext context) {
    final p = LanternPalette.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.verified_outlined, size: 44, color: p.goldText),
            const SizedBox(height: 12),
            Text(
              context.strings.allLearned,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: onReviewAll, child: Text(context.strings.reviewAll)),
          ],
        ),
      ),
    );
  }
}

/// Tap to turn the card over. Turns instantly when "reduce motion" is on.
class FlipCard extends StatefulWidget {
  const FlipCard({super.key, required this.name});

  final DivineName name;

  @override
  State<FlipCard> createState() => _FlipCardState();
}

class _FlipCardState extends State<FlipCard> {
  bool _back = false;

  @override
  Widget build(BuildContext context) {
    final learned = AppScope.of(context).learn.isLearned(widget.name.id);
    final n = widget.name;
    return Semantics(
      button: true,
      label: [
        if (_back)
          context.strings.nameRowLabel(n.id, n.transliteration, context.meaningOf(n))
        else
          context.strings.cardFrontLabel(n.id),
        if (learned) context.strings.learnedMark,
      ].join(' '),
      onTapHint: _back ? context.strings.showArabicHint : context.strings.showMeaningHint,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: () => setState(() => _back = !_back),
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: _back ? 1 : 0),
          duration: Motion.of(context, const Duration(milliseconds: 420)),
          curve: Curves.easeInOutCubic,
          builder: (context, t, _) {
            final showBack = t >= 0.5;
            final angle = t * math.pi;
            return Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()
                ..setEntry(3, 2, 0.0012)
                ..rotateY(showBack ? angle - math.pi : angle),
              child: _CardFace(name: n, back: showBack, learned: learned),
            );
          },
        ),
      ),
    );
  }
}

class _CardFace extends StatelessWidget {
  const _CardFace({required this.name, required this.back, required this.learned});

  final DivineName name;
  final bool back;
  final bool learned;

  @override
  Widget build(BuildContext context) {
    final p = LanternPalette.of(context);
    final text = Theme.of(context).textTheme;
    return Container(
      key: Key(back ? 'card-back' : 'card-front'),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: p.gold.withValues(alpha: 0.75)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.10),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: StarLatticePainter(color: p.pattern.withValues(alpha: p.patternOpacity)),
            ),
          ),
          LayoutBuilder(
            // A short card (landscape, small phones): only the name, scaled to fit.
            builder: (context, box) {
              final roomy = box.maxHeight >= compactCardHeight;
              return Column(
                children: [
                  if (roomy) const ArabesqueBand(),
                  if (roomy)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                      child: Row(
                        children: [
                          NumberMedallion(number: name.id, size: 36),
                          const Spacer(),
                          if (learned) Icon(Icons.check_circle, color: p.goldText, size: 22),
                        ],
                      ),
                    ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Center(
                        child: back
                            ? FittedBox(
                                fit: BoxFit.scaleDown,
                                child: ConstrainedBox(
                                  constraints: BoxConstraints(
                                    maxWidth: math.max(0, box.maxWidth - 40),
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        name.transliteration,
                                        textAlign: TextAlign.center,
                                        style: text.headlineMedium,
                                      ),
                                      const SizedBox(height: 10),
                                      Text(
                                        context.meaningOf(name),
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontFamily: AppFonts.display,
                                          fontStyle: FontStyle.italic,
                                          fontWeight: FontWeight.w500,
                                          fontSize: 22,
                                          height: 1.3,
                                          color: p.goldText,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              )
                            : FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  name.arabic,
                                  textDirection: TextDirection.rtl,
                                  textScaler: TextScaler.noScaling,
                                  style: TextStyle(
                                    fontFamily: AppFonts.arabic,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 64,
                                    height: 1.75,
                                    color: p.arabic,
                                  ),
                                ),
                              ),
                      ),
                    ),
                  ),
                  if (roomy)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(
                        back ? context.strings.tapSeeArabic : context.strings.tapSeeMeaning,
                        style: text.bodySmall,
                      ),
                    ),
                  if (roomy) const ArabesqueBand(),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

/// Below this card height the card shows only the name (no bands or hints).
const compactCardHeight = 260.0;

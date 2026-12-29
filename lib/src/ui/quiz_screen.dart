import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../app_scope.dart';
import '../data/divine_name.dart';
import '../quiz/quiz.dart';
import '../theme/lantern_theme.dart';
import 'motion.dart';
import '../l10n/l10n.dart';

/// Name ↔ meaning quiz from the reviewed data. [random] is for tests.
class QuizScreen extends StatefulWidget {
  const QuizScreen({super.key, this.random});

  final Random? random;

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  List<QuizQuestion>? _questions;
  int _index = 0;
  DivineName? _picked;
  final List<QuizQuestion> _missed = [];
  int _score = 0;

  void _start(int length) {
    final scope = AppScope.of(context);
    // The quiz keeps the language it started in, even if it is changed meanwhile.
    final language = context.strings.languageCode;
    setState(() {
      _questions = buildQuiz(
        scope.names.names,
        length: length,
        random: widget.random,
        meaningOf: (n) => scope.meanings.meaning(n, language),
      );
      _index = 0;
      _picked = null;
      _missed.clear();
      _score = 0;
    });
  }

  void _answer(DivineName choice) {
    if (_picked != null) return;
    final q = _questions![_index];
    setState(() {
      _picked = choice;
      if (q.isCorrect(choice)) {
        _score++;
      } else {
        _missed.add(q);
      }
    });
  }

  void _next() {
    if (_picked == null) return; // a second fast tap: this question is already done
    setState(() {
      _index++;
      _picked = null;
    });
    final total = _questions!.length;
    if (_index == total) {
      final scope = AppScope.of(context);
      scope.telemetry.event('quiz_complete', {'score': _score, 'total': total});
      unawaited(scope.review.onQuizFinished(score: _score, total: total));
    }
  }

  @override
  Widget build(BuildContext context) {
    final qs = _questions;
    final Widget body;
    if (qs == null) {
      body = _Start(key: const ValueKey('start'), onStart: _start);
    } else if (_index >= qs.length) {
      body = _Result(
        key: const ValueKey('result'),
        score: _score,
        total: qs.length,
        missed: _missed,
        onAgain: () => _start(qs.length),
        onDone: () => setState(() => _questions = null),
      );
    } else {
      body = _QuestionView(
        key: ValueKey('q$_index'),
        question: qs[_index],
        number: _index + 1,
        total: qs.length,
        score: _score,
        picked: _picked,
        onPick: _answer,
        onNext: _next,
      );
    }
    return AnimatedSwitcher(duration: Motion.of(context), child: body);
  }
}

class _Start extends StatelessWidget {
  const _Start({super.key, required this.onStart});

  final void Function(int length) onStart;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final p = LanternPalette.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
      children: [
        Semantics(header: true, child: Text(context.strings.quizTitle, style: text.displaySmall)),
        const SizedBox(height: 8),
        Text(context.strings.quizIntro, style: text.bodyMedium?.copyWith(color: p.inkMuted)),
        const SizedBox(height: 24),
        FilledButton(
          key: const Key('quiz-start-10'),
          style: FilledButton.styleFrom(
            backgroundColor: p.buttonFill,
            foregroundColor: p.onButton,
            minimumSize: const Size.fromHeight(52),
          ),
          onPressed: () => onStart(10),
          child: Text(context.strings.quizStart10),
        ),
        const SizedBox(height: 10),
        OutlinedButton(
          key: const Key('quiz-start-25'),
          style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          onPressed: () => onStart(25),
          child: Text(context.strings.quizStart25),
        ),
      ],
    );
  }
}

class _QuestionView extends StatelessWidget {
  const _QuestionView({
    super.key,
    required this.question,
    required this.number,
    required this.total,
    required this.score,
    required this.picked,
    required this.onPick,
    required this.onNext,
  });

  final QuizQuestion question;
  final int number;
  final int total;
  final int score;
  final DivineName? picked;
  final void Function(DivineName) onPick;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final p = LanternPalette.of(context);
    final text = Theme.of(context).textTheme;
    final q = question;
    final a = q.answer;
    final toMeaning = q.direction == QuizDirection.nameToMeaning;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(context.strings.quizQuestionOf(number, total), style: text.labelSmall),
            ),
            const SizedBox(width: 8),
            Text(context.strings.quizScore(score), style: text.bodySmall),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: LinearProgressIndicator(
            value: (number - 1) / total,
            minHeight: 4,
            color: p.gold,
            backgroundColor: p.line,
          ),
        ),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
          decoration: BoxDecoration(
            color: p.surface.withValues(alpha: 0.85),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: p.gold.withValues(alpha: 0.6)),
          ),
          child: Column(
            children: [
              Text(
                toMeaning ? context.strings.quizWhatMeaning : context.strings.quizWhichName,
                style: text.bodySmall,
              ),
              const SizedBox(height: 16),
              if (toMeaning) ...[
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    a.arabic,
                    textDirection: TextDirection.rtl,
                    textScaler: TextScaler.noScaling,
                    style: TextStyle(
                      fontFamily: AppFonts.arabic,
                      fontSize: 48,
                      height: 1.7,
                      color: p.arabic,
                    ),
                  ),
                ),
                Text(a.transliteration, style: text.headlineSmall, textAlign: TextAlign.center),
              ] else
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Text(
                    q.meaningOf(a),
                    key: const Key('quiz-prompt'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: AppFonts.display,
                      fontStyle: FontStyle.italic,
                      fontWeight: FontWeight.w500,
                      fontSize: 26,
                      height: 1.25,
                      color: p.goldText,
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        for (final (i, o) in q.options.indexed) ...[
          _Option(
            key: Key('quiz-option-$i'),
            text: q.optionText(o),
            arabic: toMeaning ? null : o.arabic,
            state: picked == null
                ? _OptionState.open
                : q.isCorrect(o)
                ? _OptionState.correct
                : picked!.id == o.id
                ? _OptionState.wrong
                : _OptionState.dim,
            onTap: () => onPick(o),
          ),
          const SizedBox(height: 10),
        ],
        if (picked != null) ...[
          const SizedBox(height: 4),
          Semantics(
            liveRegion: true,
            child: Text(
              q.isCorrect(picked!)
                  ? context.strings.quizCorrect
                  : context.strings.quizWrong(a.transliteration, q.meaningOf(a)),
              key: const Key('quiz-feedback'),
              style: text.bodyMedium,
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 12),
          FilledButton(
            key: const Key('quiz-next'),
            style: FilledButton.styleFrom(
              backgroundColor: p.buttonFill,
              foregroundColor: p.onButton,
              minimumSize: const Size.fromHeight(50),
            ),
            onPressed: onNext,
            child: Text(number == total ? context.strings.quizSeeScore : context.strings.quizNext),
          ),
        ],
      ],
    );
  }
}

enum _OptionState { open, correct, wrong, dim }

class _Option extends StatelessWidget {
  const _Option({
    super.key,
    required this.text,
    required this.arabic,
    required this.state,
    required this.onTap,
  });

  final String text;
  final String? arabic;
  final _OptionState state;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = LanternPalette.of(context);
    final scheme = Theme.of(context).colorScheme;
    final good = Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFF8CC7A0)
        : const Color(0xFF2E7D4F);
    final (Color border, IconData? icon, String status) = switch (state) {
      _OptionState.correct => (good, Icons.check_circle, ', ${context.strings.quizCorrectAnswer}'),
      _OptionState.wrong => (scheme.error, Icons.cancel, ', ${context.strings.quizWrongAnswer}'),
      _OptionState.dim => (p.line, null, ''),
      _OptionState.open => (p.gold.withValues(alpha: 0.6), null, ''),
    };
    return Semantics(
      button: state == _OptionState.open,
      label: '$text$status',
      excludeSemantics: true,
      child: Material(
        color: p.surface.withValues(alpha: state == _OptionState.dim ? 0.5 : 0.9),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: border, width: state == _OptionState.open ? 1 : 2),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: state == _OptionState.open ? onTap : null,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                children: [
                  Expanded(child: Text(text, style: Theme.of(context).textTheme.bodyLarge)),
                  if (arabic != null)
                    // Long names (e.g. Dhul Jalāli wal Ikrām) shrink to fit.
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: MediaQuery.sizeOf(context).width * 0.34,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.only(left: 8),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerRight,
                          child: Text(
                            arabic!,
                            textDirection: TextDirection.rtl,
                            textScaler: TextScaler.noScaling,
                            style: TextStyle(
                              fontFamily: AppFonts.arabic,
                              fontSize: 22,
                              height: 1.5,
                              color: p.arabic,
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (icon != null) ...[const SizedBox(width: 8), Icon(icon, color: border)],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Result extends StatelessWidget {
  const _Result({
    super.key,
    required this.score,
    required this.total,
    required this.missed,
    required this.onAgain,
    required this.onDone,
  });

  final int score;
  final int total;
  final List<QuizQuestion> missed;
  final VoidCallback onAgain;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final p = LanternPalette.of(context);
    final text = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
      children: [
        Text(context.strings.quizYourScore, style: text.labelSmall, textAlign: TextAlign.center),
        const SizedBox(height: 6),
        Semantics(
          label: context.strings.quizScoreLabel(score, total),
          excludeSemantics: true,
          child: Text(
            '$score / $total',
            key: const Key('quiz-score'),
            textAlign: TextAlign.center,
            style: text.displaySmall?.copyWith(fontSize: 56, color: p.goldText),
          ),
        ),
        const SizedBox(height: 20),
        if (missed.isNotEmpty) ...[
          Text(context.strings.quizToReview, style: text.labelSmall),
          const SizedBox(height: 6),
          for (final q in missed)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(q.answer.transliteration, style: text.titleMedium),
              subtitle: Text(q.meaningOf(q.answer)),
              trailing: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 130),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    q.answer.arabic,
                    textDirection: TextDirection.rtl,
                    textScaler: TextScaler.noScaling,
                    style: TextStyle(fontFamily: AppFonts.arabic, fontSize: 22, color: p.arabic),
                  ),
                ),
              ),
            ),
          const SizedBox(height: 12),
        ],
        FilledButton(
          key: const Key('quiz-again'),
          style: FilledButton.styleFrom(
            backgroundColor: p.buttonFill,
            foregroundColor: p.onButton,
            minimumSize: const Size.fromHeight(50),
          ),
          onPressed: onAgain,
          child: Text(context.strings.quizPlayAgain),
        ),
        const SizedBox(height: 10),
        OutlinedButton(
          style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(50)),
          onPressed: onDone,
          child: Text(context.strings.quizDone),
        ),
      ],
    );
  }
}

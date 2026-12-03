import 'package:material_ui/material_ui.dart';

import 'motion.dart';

/// Shows one line of Arabic at its full size.
///
/// - Fits: shown still, in the middle.
/// - Too wide: scrolls slowly and loops (a marquee), after a short pause on
///   the start of the name. The edges fade softly.
/// - Too wide and the phone asks to reduce motion: shown still, shrunk to fit.
class ArabicMarquee extends StatefulWidget {
  const ArabicMarquee({
    super.key,
    required this.text,
    required this.style,
    this.speed = 55,
    this.gap = 72,
    this.pause = const Duration(milliseconds: 1500),
  });

  final String text;
  final TextStyle style;

  /// Logical pixels per second.
  final double speed;

  /// Space between the end of the name and its next copy.
  final double gap;

  /// Rest on the start of the name before each pass.
  final Duration pause;

  @override
  State<ArabicMarquee> createState() => _ArabicMarqueeState();
}

/// Share of the width that fades out softly at each edge.
const arabicMarqueeFade = 0.04;

class _ArabicMarqueeState extends State<ArabicMarquee> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this);
  double _travel = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Text _text() => Text(
    widget.text,
    textDirection: TextDirection.rtl,
    textScaler: TextScaler.noScaling,
    maxLines: 1,
    softWrap: false,
    style: widget.style,
  );

  double _textWidth() {
    final painter = TextPainter(
      text: TextSpan(text: widget.text, style: widget.style),
      textDirection: TextDirection.rtl,
      textScaler: TextScaler.noScaling,
      maxLines: 1,
    )..layout();
    final width = painter.width;
    painter.dispose();
    return width;
  }

  Duration _cycle(double travel) =>
      widget.pause + Duration(milliseconds: (travel / widget.speed * 1000).round());

  /// Starts (or restarts) the loop after this frame, never during layout.
  void _run(double travel) {
    if (travel == _travel) return;
    _travel = travel;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _travel != travel) return;
      _controller
        ..duration = _cycle(travel)
        ..repeat();
    });
  }

  void _stop() {
    _travel = 0;
    if (_controller.isAnimating) _controller.stop();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = _textWidth();
        if (width <= constraints.maxWidth) {
          _stop();
          return KeyedSubtree(key: const Key('arabic-static'), child: _text());
        }
        if (Motion.reduced(context)) {
          _stop();
          return FittedBox(key: const Key('arabic-fit'), fit: BoxFit.scaleDown, child: _text());
        }

        final travel = width + widget.gap;
        _run(travel);
        final pauseShare = widget.pause.inMicroseconds / _cycle(travel).inMicroseconds;
        return ShaderMask(
          key: const Key('arabic-marquee'),
          blendMode: BlendMode.dstIn,
          shaderCallback: (rect) => const LinearGradient(
            colors: [Color(0x00000000), Color(0xFF000000), Color(0xFF000000), Color(0x00000000)],
            stops: [0, arabicMarqueeFade, 1 - arabicMarqueeFade, 1],
          ).createShader(rect),
          child: ClipRect(
            child: SizedBox(
              width: constraints.maxWidth,
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, child) {
                  final t = _controller.value;
                  final linear = t <= pauseShare ? 0.0 : (t - pauseShare) / (1 - pauseShare);
                  // Each pass starts and ends gently.
                  final moving = Curves.easeInOutSine.transform(linear);
                  // Arabic reads right to left, so the line moves to the right.
                  return Transform.translate(
                    key: const Key('arabic-marquee-shift'),
                    offset: Offset(moving * travel, 0),
                    child: child,
                  );
                },
                // Drawn once, then only moved: smooth even on slower phones.
                child: RepaintBoundary(
                  key: const Key('arabic-marquee-picture'),
                  child: OverflowBox(
                    alignment: Alignment.centerRight,
                    maxWidth: double.infinity,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      textDirection: TextDirection.rtl,
                      children: [
                        // Keeps the start of the name clear of the soft edge.
                        SizedBox(width: constraints.maxWidth * arabicMarqueeFade),
                        _text(),
                        SizedBox(width: widget.gap),
                        // The second copy makes the loop seamless; screen readers skip it.
                        ExcludeSemantics(child: _text()),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

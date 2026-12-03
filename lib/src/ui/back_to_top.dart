import 'package:material_ui/material_ui.dart';

import '../theme/lantern_theme.dart';
import 'motion.dart';
import '../l10n/l10n.dart';

/// A long scrolling list with a small round "back to top" button.
///
/// The button appears after the user has scrolled down a little more than
/// one screen, and hides again near the top. Tapping it glides back to the
/// top (or jumps there when the phone asks to reduce motion).
class BackToTop extends StatefulWidget {
  const BackToTop({super.key, required this.builder, this.showAfter = 900});

  /// Builds the scroll view. It must use the given controller.
  final Widget Function(BuildContext context, ScrollController controller) builder;

  /// Scroll distance (logical pixels) before the button shows.
  final double showAfter;

  @override
  State<BackToTop> createState() => _BackToTopState();
}

class _BackToTopState extends State<BackToTop> {
  final _controller = ScrollController();
  bool _show = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onScroll);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onScroll() {
    final show = _controller.hasClients && _controller.offset > widget.showAfter;
    if (show != _show) setState(() => _show = show);
  }

  Future<void> _toTop() async {
    if (!_controller.hasClients) return;
    if (Motion.reduced(context)) {
      _controller.jumpTo(0);
      return;
    }
    await _controller.animateTo(
      0,
      duration: const Duration(milliseconds: 650),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.builder(context, _controller),
        PositionedDirectional(
          end: 16,
          bottom: 16,
          child: AnimatedSwitcher(
            duration: Motion.of(context, const Duration(milliseconds: 220)),
            transitionBuilder: (child, animation) => FadeTransition(
              opacity: animation,
              child: ScaleTransition(
                scale: Tween(begin: 0.8, end: 1.0).animate(animation),
                child: child,
              ),
            ),
            child: _show ? _Button(onTap: _toTop) : const SizedBox.shrink(),
          ),
        ),
      ],
    );
  }
}

class _Button extends StatelessWidget {
  const _Button({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = LanternPalette.of(context);
    return Semantics(
      key: const Key('back-to-top'),
      container: true,
      button: true,
      label: context.strings.backToTop,
      onTap: onTap,
      excludeSemantics: true,
      child: Tooltip(
        message: context.strings.backToTop,
        excludeFromSemantics: true,
        child: Material(
          color: p.surface,
          elevation: 2,
          shadowColor: const Color(0x33000000),
          shape: CircleBorder(side: BorderSide(color: p.gold.withValues(alpha: 0.7))),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox.square(
              dimension: 48,
              child: Icon(Icons.arrow_upward_rounded, color: p.goldText, size: 24),
            ),
          ),
        ),
      ),
    );
  }
}

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'lantern_theme.dart';

/// Night/paper background: a soft glow and a fine 8-point star lattice.
class LanternBackground extends StatelessWidget {
  const LanternBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final p = LanternPalette.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: const Alignment(0, -0.75),
          radius: 1.2,
          colors: [p.backgroundGlow, p.background],
          stops: const [0, 0.65],
        ),
      ),
      child: CustomPaint(
        painter: StarLatticePainter(color: p.pattern.withValues(alpha: p.patternOpacity)),
        child: child,
      ),
    );
  }
}

/// Repeating khatam (two squares, one turned 45°) with small joining lines.
class StarLatticePainter extends CustomPainter {
  const StarLatticePainter({required this.color, this.cell = 44});

  final Color color;
  final double cell;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;
    final star = octagramPath(Offset.zero, cell * 0.3);
    for (var y = cell / 2; y < size.height + cell; y += cell) {
      for (var x = cell / 2; x < size.width + cell; x += cell) {
        canvas.drawPath(star.shift(Offset(x, y)), paint);
        canvas
          ..drawLine(Offset(x + cell * 0.42, y), Offset(x + cell * 0.58, y), paint)
          ..drawLine(Offset(x, y + cell * 0.42), Offset(x, y + cell * 0.58), paint);
      }
    }
  }

  @override
  bool shouldRepaint(StarLatticePainter old) => old.color != color || old.cell != cell;
}

/// Outline of an 8-point star made from two squares, centred on [c].
Path octagramPath(Offset c, double halfSide) {
  final path = Path();
  for (final turn in [0.0, math.pi / 4]) {
    final pts = [
      for (var k = 0; k < 4; k++)
        c + Offset.fromDirection(turn + math.pi / 4 + k * math.pi / 2, halfSide * math.sqrt2),
    ];
    path.addPolygon(pts, true);
  }
  return path;
}

/// Small 8-point star medallion with the name number inside.
class NumberMedallion extends StatelessWidget {
  const NumberMedallion({super.key, required this.number, this.size = 42});

  final int number;
  final double size;

  @override
  Widget build(BuildContext context) {
    final p = LanternPalette.of(context);
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _MedallionPainter(fill: p.surface, stroke: p.gold),
        child: Center(
          child: Text(
            '$number',
            textScaler: TextScaler.noScaling,
            style: TextStyle(
              fontFamily: AppFonts.ui,
              fontSize: size * 0.28,
              fontWeight: FontWeight.w700,
              color: p.goldText,
            ),
          ),
        ),
      ),
    );
  }
}

class _MedallionPainter extends CustomPainter {
  const _MedallionPainter({required this.fill, required this.stroke});

  final Color fill;
  final Color stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final path = octagramPath(size.center(Offset.zero), size.width * 0.27);
    canvas
      ..drawPath(path, Paint()..color = fill)
      ..drawPath(
        path,
        Paint()
          ..color = stroke
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.1,
      );
  }

  @override
  bool shouldRepaint(_MedallionPainter old) => old.fill != fill || old.stroke != stroke;
}

/// Band of interlaced circles: the arabesque border from Direction 2.
class ArabesqueBand extends StatelessWidget {
  const ArabesqueBand({super.key, this.height = 16});

  final double height;

  @override
  Widget build(BuildContext context) {
    final p = LanternPalette.of(context);
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(painter: _BandPainter(p.gold)),
    );
  }
}

class _BandPainter extends CustomPainter {
  const _BandPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final h = size.height;
    final paint = Paint()
      ..color = color.withValues(alpha: 0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    for (var x = 0.0; x <= size.width + h; x += h) {
      canvas
        ..drawCircle(Offset(x, h / 2), h / 2 - 1, paint)
        ..drawCircle(Offset(x + h / 2, h / 2), h / 4, paint);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_BandPainter old) => old.color != color;
}

/// Arch-shaped frame used behind the big Arabic name on the detail screen.
class ArchFramePainter extends CustomPainter {
  const ArchFramePainter({required this.stroke, required this.fill});

  final Color stroke;
  final Color fill;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final shoulder = h * 0.42;
    final path = Path()
      ..moveTo(0, h)
      ..lineTo(0, shoulder)
      ..quadraticBezierTo(0, 0, w / 2, 0)
      ..quadraticBezierTo(w, 0, w, shoulder)
      ..lineTo(w, h);
    canvas
      ..drawPath(path, Paint()..color = fill)
      ..drawPath(
        path,
        Paint()
          ..color = stroke
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );
  }

  @override
  bool shouldRepaint(ArchFramePainter old) => old.stroke != stroke || old.fill != fill;
}

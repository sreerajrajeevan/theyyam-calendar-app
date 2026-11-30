import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme.dart';

/// The red/white/black triangle border used on Theyyam costumes and the
/// website's header art.
class KolamBorder extends StatelessWidget {
  final double height;
  final bool flip;
  final Color background;
  const KolamBorder({super.key, this.height = 14, this.flip = false, this.background = TC.cream});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(painter: _KolamPainter(flip, background)),
    );
  }
}

class _KolamPainter extends CustomPainter {
  final bool flip;
  final Color bg;
  _KolamPainter(this.flip, this.bg);

  @override
  void paint(Canvas canvas, Size size) {
    if (flip) {
      canvas.translate(0, size.height);
      canvas.scale(1, -1);
    }
    final h = size.height;
    canvas.drawRect(Offset.zero & size, Paint()..color = TC.red);
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, h * 0.18), Paint()..color = TC.night);
    final w = h * 1.1;
    var i = 0;
    for (double x = 0; x < size.width + w; x += w) {
      final p = Path()
        ..moveTo(x, h)
        ..lineTo(x + w / 2, h * 0.3)
        ..lineTo(x + w, h)
        ..close();
      canvas.drawPath(p, Paint()..color = TC.white);
      final p2 = Path()
        ..moveTo(x + w * 0.25, h)
        ..lineTo(x + w / 2, h * 0.62)
        ..lineTo(x + w * 0.75, h)
        ..close();
      canvas.drawPath(p2, Paint()..color = i.isEven ? TC.red : TC.night);
      canvas.drawCircle(Offset(x + w, h * 0.42), h * 0.08, Paint()..color = TC.gold);
      i++;
    }
  }

  @override
  bool shouldRepaint(covariant _KolamPainter old) => false;
}

/// Slowly turning mandala used as a decorative watermark.
class Mandala extends StatefulWidget {
  final double size;
  final Color color;
  final bool spin;
  const Mandala({super.key, this.size = 220, this.color = TC.red, this.spin = true});

  @override
  State<Mandala> createState() => _MandalaState();
}

class _MandalaState extends State<Mandala> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(seconds: 60));

  @override
  void initState() {
    super.initState();
    if (widget.spin) _c.repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: SizedBox.square(
          dimension: widget.size,
          child: AnimatedBuilder(
            animation: _c,
            builder: (_, __) => Transform.rotate(
              angle: _c.value * math.pi * 2,
              child: CustomPaint(painter: _MandalaPainter(widget.color)),
            ),
          ),
        ),
      ),
    );
  }
}

class _MandalaPainter extends CustomPainter {
  final Color color;
  _MandalaPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    final tau = math.pi * 2;
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..color = color
      ..strokeWidth = r * 0.012;
    final fill = Paint()..color = color;
    for (final f in [0.98, 0.78, 0.5, 0.22]) {
      canvas.drawCircle(c, r * f, stroke);
    }
    const n = 24;
    for (var i = 0; i < n; i++) {
      final a = i * tau / n;
      // petals
      final p = Path()
        ..moveTo(c.dx + math.cos(a) * r * 0.5, c.dy + math.sin(a) * r * 0.5)
        ..quadraticBezierTo(
          c.dx + math.cos(a + 0.13) * r * 0.66,
          c.dy + math.sin(a + 0.13) * r * 0.66,
          c.dx + math.cos(a) * r * 0.78,
          c.dy + math.sin(a) * r * 0.78,
        )
        ..quadraticBezierTo(
          c.dx + math.cos(a - 0.13) * r * 0.66,
          c.dy + math.sin(a - 0.13) * r * 0.66,
          c.dx + math.cos(a) * r * 0.5,
          c.dy + math.sin(a) * r * 0.5,
        );
      canvas.drawPath(p, stroke);
      canvas.drawCircle(Offset(c.dx + math.cos(a) * r * 0.88, c.dy + math.sin(a) * r * 0.88), r * 0.025, fill);
      final tri = Path()
        ..moveTo(c.dx + math.cos(a - 0.1) * r * 0.22, c.dy + math.sin(a - 0.1) * r * 0.22)
        ..lineTo(c.dx + math.cos(a) * r * 0.36, c.dy + math.sin(a) * r * 0.36)
        ..lineTo(c.dx + math.cos(a + 0.1) * r * 0.22, c.dy + math.sin(a + 0.1) * r * 0.22);
      canvas.drawPath(tri, stroke);
    }
  }

  @override
  bool shouldRepaint(covariant _MandalaPainter old) => old.color != color;
}

/// Palm trees, a kavu roof and a setting sun — the Malabar evening skyline.
class MalabarSkyline extends StatelessWidget {
  final double height;
  const MalabarSkyline({super.key, this.height = 160});

  @override
  Widget build(BuildContext context) =>
      SizedBox(height: height, width: double.infinity, child: CustomPaint(painter: _SkylinePainter()));
}

class _SkylinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    canvas.drawCircle(Offset(w * 0.62, h * 0.62), h * 0.36,
        Paint()..shader = const RadialGradient(colors: [TC.redBright, TC.red]).createShader(
            Rect.fromCircle(center: Offset(w * 0.62, h * 0.62), radius: h * 0.36)));
    final ink = Paint()..color = TC.night;
    // ground
    final ground = Path()
      ..moveTo(0, h * 0.86)
      ..quadraticBezierTo(w * 0.3, h * 0.78, w * 0.55, h * 0.84)
      ..quadraticBezierTo(w * 0.8, h * 0.9, w, h * 0.8)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(ground, ink);
    // kavu (shrine) with sloped roofs
    final kx = w * 0.42, ky = h * 0.84;
    canvas.drawRect(Rect.fromLTWH(kx - 22, ky - 22, 44, 22), ink);
    final roof = Path()
      ..moveTo(kx - 34, ky - 20)
      ..lineTo(kx, ky - 44)
      ..lineTo(kx + 34, ky - 20)
      ..close();
    canvas.drawPath(roof, ink);
    final roof2 = Path()
      ..moveTo(kx - 22, ky - 38)
      ..lineTo(kx, ky - 56)
      ..lineTo(kx + 22, ky - 38)
      ..close();
    canvas.drawPath(roof2, ink);
    canvas.drawRect(Rect.fromLTWH(kx - 1.5, ky - 66, 3, 12), ink);
    // palms
    void palm(double x, double base, double height, double lean) {
      final top = Offset(x + lean, base - height);
      final trunk = Path()
        ..moveTo(x - 3, base)
        ..quadraticBezierTo(x + lean * 0.3, base - height * 0.5, top.dx - 1.5, top.dy)
        ..lineTo(top.dx + 1.5, top.dy)
        ..quadraticBezierTo(x + lean * 0.3 + 4, base - height * 0.5, x + 3, base)
        ..close();
      canvas.drawPath(trunk, ink);
      for (var i = 0; i < 7; i++) {
        final a = -math.pi + i * math.pi / 6 + (i.isEven ? 0.15 : -0.1);
        final len = height * 0.42;
        final end = Offset(top.dx + math.cos(a) * len, top.dy + math.sin(a) * len * 0.55 + len * 0.25);
        final ctrl = Offset(top.dx + math.cos(a) * len * 0.5, top.dy - len * 0.18);
        final leaf = Path()
          ..moveTo(top.dx, top.dy)
          ..quadraticBezierTo(ctrl.dx, ctrl.dy - 3, end.dx, end.dy)
          ..quadraticBezierTo(ctrl.dx, ctrl.dy + 4, top.dx, top.dy);
        canvas.drawPath(leaf, ink);
      }
    }

    palm(w * 0.1, h * 0.88, h * 0.62, 10);
    palm(w * 0.2, h * 0.86, h * 0.42, -8);
    palm(w * 0.85, h * 0.84, h * 0.7, -12);
    palm(w * 0.94, h * 0.82, h * 0.45, 6);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

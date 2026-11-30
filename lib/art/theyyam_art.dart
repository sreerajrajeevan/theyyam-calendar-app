import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme.dart';

/// Colour sets so different Theyyams / kavus get visibly different art.
class TheyyamPalette {
  final Color face;
  final Color faceDark;
  final Color petalA;
  final Color petalB;
  final Color ring;
  final Color accent;
  const TheyyamPalette(this.face, this.faceDark, this.petalA, this.petalB, this.ring, this.accent);

  static const vermilion = TheyyamPalette(
      Color(0xFFEE5A1F), Color(0xFFC2331A), Color(0xFFC8102E), Color(0xFFFFF4E6), TC.gold, Color(0xFF111111));
  static const turmeric = TheyyamPalette(
      Color(0xFFF2B630), Color(0xFFD9861A), Color(0xFFB8121B), Color(0xFFFFF4E6), Color(0xFFFFD36B), Color(0xFF1A0A0A));
  static const night = TheyyamPalette(
      Color(0xFF2B2B2B), Color(0xFF121212), Color(0xFFB8121B), Color(0xFFF4C430), TC.gold, Color(0xFFFFF4E6));
  static const crimson = TheyyamPalette(
      Color(0xFFD9381E), Color(0xFF9E1B14), Color(0xFF7D0A12), Color(0xFFF4C430), Color(0xFFFFE08A), Color(0xFF111111));

  static const all = [vermilion, turmeric, crimson, night];
  static TheyyamPalette forSeed(int seed) => all[seed % all.length];
}

/// Original, stylised Theyyam face with a rotating thirumudi (halo headdress),
/// twinkling mirror-work and blinking eyes. Pure vector — no photos.
class TheyyamFace extends StatefulWidget {
  final double size;
  final TheyyamPalette palette;
  final bool animate;
  final bool glow;
  const TheyyamFace({
    super.key,
    this.size = 220,
    this.palette = TheyyamPalette.vermilion,
    this.animate = true,
    this.glow = true,
  });

  @override
  State<TheyyamFace> createState() => _TheyyamFaceState();
}

class _TheyyamFaceState extends State<TheyyamFace> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(seconds: 24));

  @override
  void initState() {
    super.initState();
    if (widget.animate) _c.repeat();
  }

  @override
  void didUpdateWidget(covariant TheyyamFace old) {
    super.didUpdateWidget(old);
    if (widget.animate && !_c.isAnimating) _c.repeat();
    if (!widget.animate && _c.isAnimating) _c.stop();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: SizedBox.square(
        dimension: widget.size,
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, __) => CustomPaint(
            painter: TheyyamFacePainter(t: _c.value, palette: widget.palette, glow: widget.glow),
          ),
        ),
      ),
    );
  }
}

class TheyyamFacePainter extends CustomPainter {
  final double t; // 0..1 loop
  final TheyyamPalette palette;
  final bool glow;
  TheyyamFacePainter({required this.t, required this.palette, this.glow = true});

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide / 200.0;
    canvas.save();
    canvas.translate((size.width - 200 * s) / 2, (size.height - 200 * s) / 2);
    canvas.scale(s);
    const c = Offset(100, 100);
    final tau = math.pi * 2;
    final rot = t * tau;
    // gentle breathing
    final breathe = 1 + 0.012 * math.sin(t * tau * 6);

    if (glow) {
      canvas.drawCircle(
        c,
        100,
        Paint()
          ..shader = RadialGradient(colors: [
            TC.gold.withValues(alpha: 0.55),
            TC.saffron.withValues(alpha: 0.18),
            Colors.transparent,
          ], stops: const [0.0, 0.55, 1.0])
              .createShader(Rect.fromCircle(center: c, radius: 100)),
      );
    }

    // ---- Thirumudi (halo) ----
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.scale(breathe);

    // Outer petals (coconut-frond tips), rotating.
    canvas.save();
    canvas.rotate(rot);
    const petals = 40;
    for (var i = 0; i < petals; i++) {
      final a = i * tau / petals;
      final p = Path()
        ..moveTo(math.cos(a - 0.07) * 66, math.sin(a - 0.07) * 66)
        ..lineTo(math.cos(a) * 95, math.sin(a) * 95)
        ..lineTo(math.cos(a + 0.07) * 66, math.sin(a + 0.07) * 66)
        ..close();
      canvas.drawPath(p, Paint()..color = i.isEven ? palette.petalA : palette.petalB);
      canvas.drawCircle(Offset(math.cos(a) * 91, math.sin(a) * 91), 1.6,
          Paint()..color = i.isEven ? palette.ring : palette.petalA);
    }
    canvas.restore();

    // Gold ring
    canvas.drawCircle(Offset.zero, 67, Paint()..color = palette.ring);
    canvas.drawCircle(Offset.zero, 63, Paint()..color = TC.redDeep);

    // Mirror-work ring, counter-rotating with twinkle.
    canvas.save();
    canvas.rotate(-rot * 1.5);
    const mirrors = 24;
    for (var i = 0; i < mirrors; i++) {
      final a = i * tau / mirrors;
      final tw = 0.55 + 0.45 * math.sin(t * tau * 8 + i * 1.3);
      final o = Offset(math.cos(a) * 57, math.sin(a) * 57);
      canvas.drawCircle(o, 4.2, Paint()..color = palette.ring);
      canvas.drawCircle(o, 2.8, Paint()..color = Color.lerp(const Color(0xFFBFC7CC), Colors.white, tw)!);
    }
    canvas.restore();

    // Zigzag band
    canvas.drawCircle(Offset.zero, 50, Paint()..color = const Color(0xFF141010));
    const zig = 30;
    for (var i = 0; i < zig; i++) {
      final a = i * tau / zig;
      final p = Path()
        ..moveTo(math.cos(a - 0.1) * 49, math.sin(a - 0.1) * 49)
        ..lineTo(math.cos(a) * 41, math.sin(a) * 41)
        ..lineTo(math.cos(a + 0.1) * 49, math.sin(a + 0.1) * 49)
        ..close();
      canvas.drawPath(p, Paint()..color = i.isEven ? palette.petalA : palette.ring);
    }
    canvas.drawCircle(Offset.zero, 41, Paint()..color = palette.petalA);
    canvas.restore();

    // ---- Face ----
    final face = Rect.fromCenter(center: const Offset(100, 116), width: 66, height: 82);
    final faceShader = RadialGradient(
      center: const Alignment(0, -0.3),
      radius: 0.9,
      colors: [palette.face, palette.faceDark],
    ).createShader(face);

    // Crown band over forehead
    final crown = Path()
      ..moveTo(63, 98)
      ..quadraticBezierTo(100, 62, 137, 98)
      ..lineTo(133, 104)
      ..quadraticBezierTo(100, 74, 67, 104)
      ..close();

    // Ear ornaments (thoda)
    for (final x in [64.0, 136.0]) {
      canvas.drawCircle(Offset(x, 120), 9, Paint()..color = palette.ring);
      canvas.drawCircle(Offset(x, 120), 5.5, Paint()..color = palette.petalA);
      canvas.drawCircle(Offset(x, 120), 2, Paint()..color = Colors.white);
    }

    canvas.drawOval(face, Paint()..shader = faceShader);
    canvas.drawOval(
        face,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = const Color(0xFF2A0A06));

    canvas.drawPath(crown, Paint()..color = palette.ring);
    for (var i = 0; i < 7; i++) {
      final x = 72.0 + i * 9.3;
      final y = 96 - math.sin((i / 6) * math.pi) * 14;
      canvas.drawCircle(Offset(x, y), 2.4, Paint()..color = i.isEven ? palette.petalA : Colors.white);
    }

    final ink = Paint()
      ..color = palette.accent
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final white = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    // Forehead naamam
    canvas.drawLine(const Offset(100, 92), const Offset(100, 104), white..strokeWidth = 3);
    canvas.drawCircle(const Offset(100, 106), 2.6, Paint()..color = palette.petalA);

    // Brows: sweeping arcs, white under black
    for (final sx in [-1.0, 1.0]) {
      final brow = Path()
        ..moveTo(100 + sx * 4, 106)
        ..quadraticBezierTo(100 + sx * 16, 96, 100 + sx * 31, 104);
      canvas.drawPath(brow, white..strokeWidth = 5);
      canvas.drawPath(brow, ink..strokeWidth = 2.6);
    }

    // Eyes with kohl wings, blinking every few seconds.
    final phase = (t * 24) % 4.0; // ~every 4 s
    final blink = phase < 0.12 ? math.sin(phase / 0.12 * math.pi) : 0.0;
    for (final sx in [-1.0, 1.0]) {
      final cx = 100 + sx * 15;
      const cy = 115.0;
      final h = 7.5 * (1 - 0.9 * blink);
      final eye = Path()
        ..moveTo(cx - 10, cy)
        ..quadraticBezierTo(cx, cy - h, cx + 10, cy)
        ..quadraticBezierTo(cx, cy + h, cx - 10, cy)
        ..close();
      canvas.drawPath(eye, Paint()..color = Colors.white);
      if (blink < 0.6) {
        final look = math.sin(t * tau * 3) * 2.2;
        canvas.drawCircle(Offset(cx + look, cy), 3.3, Paint()..color = palette.accent == Colors.white ? Colors.black : palette.accent);
        canvas.drawCircle(Offset(cx + look + 1, cy - 1), 0.9, Paint()..color = Colors.white);
      }
      canvas.drawPath(eye, ink..strokeWidth = 2.4);
      // wing
      final wing = Path()
        ..moveTo(cx + sx * 10, cy)
        ..quadraticBezierTo(cx + sx * 18, cy - 1, cx + sx * 21, cy - 6)
        ..quadraticBezierTo(cx + sx * 22, cy - 10, cx + sx * 18, cy - 9);
      canvas.drawPath(wing, ink..strokeWidth = 2);
    }

    // Cheek spirals (white curls)
    for (final sx in [-1.0, 1.0]) {
      final ox = 100 + sx * 21;
      const oy = 134.0;
      final sp = Path();
      for (var i = 0; i <= 40; i++) {
        final a = i / 40 * tau * 1.6;
        final r = 1.2 + i * 0.17;
        final p = Offset(ox + sx * math.cos(a) * r, oy + math.sin(a) * r);
        i == 0 ? sp.moveTo(p.dx, p.dy) : sp.lineTo(p.dx, p.dy);
      }
      canvas.drawPath(sp, white..strokeWidth = 1.8);
    }

    // Nose
    final nose = Path()
      ..moveTo(100, 112)
      ..lineTo(97, 128)
      ..quadraticBezierTo(100, 131, 103, 128);
    canvas.drawPath(nose, ink..strokeWidth = 1.6);

    // Mouth and silver tusks (eka) curling outward
    final mouth = Path()
      ..moveTo(91, 140)
      ..quadraticBezierTo(100, 146, 109, 140)
      ..quadraticBezierTo(100, 143, 91, 140);
    canvas.drawPath(mouth, Paint()..color = TC.redDeep);
    for (final sx in [-1.0, 1.0]) {
      final tusk = Path()
        ..moveTo(100 + sx * 7, 141)
        ..cubicTo(100 + sx * 20, 145, 100 + sx * 30, 140, 100 + sx * 28, 128)
        ..cubicTo(100 + sx * 27, 124, 100 + sx * 22, 125, 100 + sx * 23, 130);
      canvas.drawPath(tusk, white..strokeWidth = 3.4);
    }

    // Chin dots
    for (var i = -3; i <= 3; i++) {
      canvas.drawCircle(Offset(100 + i * 4.5, 152 + (i * i) * -0.3), 1.2, Paint()..color = TC.turmeric);
    }

    // Neck ornaments
    for (var row = 0; row < 3; row++) {
      final y = 164.0 + row * 9;
      final w = 30.0 + row * 12;
      final n = 7 + row * 2;
      for (var i = 0; i < n; i++) {
        final x = 100 - w + (2 * w) * (i / (n - 1));
        final yy = y + math.sin((i / (n - 1)) * math.pi) * 5;
        canvas.drawCircle(Offset(x, yy), 3.2 - row * 0.3,
            Paint()..color = (i + row).isEven ? palette.ring : palette.petalA);
      }
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant TheyyamFacePainter old) => old.t != t || old.palette != palette;
}

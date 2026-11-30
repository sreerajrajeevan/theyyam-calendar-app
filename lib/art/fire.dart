import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme.dart';

/// Flickering torch flames (pandham) with rising embers.
class FireGlow extends StatefulWidget {
  final double height;
  final int flames;
  final int embers;
  final bool showFlames;
  const FireGlow({super.key, this.height = 120, this.flames = 3, this.embers = 26, this.showFlames = true});

  @override
  State<FireGlow> createState() => _FireGlowState();
}

class _FireGlowState extends State<FireGlow> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(seconds: 6))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: SizedBox(
        height: widget.height,
        width: double.infinity,
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, __) => CustomPaint(
            painter: _FirePainter(_c.value, widget.flames, widget.embers, widget.showFlames),
          ),
        ),
      ),
    );
  }
}

class _FirePainter extends CustomPainter {
  final double t;
  final int flames;
  final int embers;
  final bool showFlames;
  _FirePainter(this.t, this.flames, this.embers, this.showFlames);

  double _rand(int i, int salt) {
    final x = math.sin(i * 12.9898 + salt * 78.233) * 43758.5453;
    return x - x.floorToDouble();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final tau = math.pi * 2;
    // Embers
    for (var i = 0; i < embers; i++) {
      final speed = 0.6 + _rand(i, 1) * 0.8;
      final phase = (t * speed + _rand(i, 2)) % 1.0;
      final x = size.width * _rand(i, 3) + math.sin((phase + i) * tau) * 10;
      final y = size.height * (1 - phase);
      final alpha = (1 - phase) * (0.5 + 0.5 * math.sin(phase * tau * 3 + i));
      final r = 1.0 + _rand(i, 4) * 2.2;
      canvas.drawCircle(
        Offset(x, y),
        r,
        Paint()
          ..color = Color.lerp(TC.turmeric, TC.saffron, _rand(i, 5))!.withValues(alpha: alpha.clamp(0.0, 1.0))
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.5),
      );
    }
    if (!showFlames) return;
    // Flames
    for (var i = 0; i < flames; i++) {
      final cx = size.width * (i + 0.5) / flames;
      final base = size.height;
      final h = size.height * (0.55 + 0.1 * math.sin(t * tau * 9 + i * 2));
      final w = 16 + 4 * math.sin(t * tau * 7 + i);
      final sway = 6 * math.sin(t * tau * 5 + i * 1.7);
      Path flame(double scale) {
        final hh = h * scale;
        final ww = w * scale;
        return Path()
          ..moveTo(cx - ww, base)
          ..cubicTo(cx - ww * 1.2, base - hh * 0.45, cx - ww * 0.2 + sway, base - hh * 0.6, cx + sway * 1.4, base - hh)
          ..cubicTo(cx + ww * 0.3 + sway, base - hh * 0.6, cx + ww * 1.2, base - hh * 0.45, cx + ww, base)
          ..close();
      }

      canvas.drawCircle(
        Offset(cx, base - h * 0.35),
        h * 0.6,
        Paint()
          ..color = TC.saffron.withValues(alpha: 0.18)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18),
      );
      canvas.drawPath(flame(1.0), Paint()..color = TC.redBright.withValues(alpha: 0.9));
      canvas.drawPath(flame(0.75), Paint()..color = TC.saffron);
      canvas.drawPath(flame(0.45), Paint()..color = TC.turmeric);
      canvas.drawPath(flame(0.2), Paint()..color = const Color(0xFFFFF3C4));
    }
  }

  @override
  bool shouldRepaint(covariant _FirePainter old) => old.t != t;
}

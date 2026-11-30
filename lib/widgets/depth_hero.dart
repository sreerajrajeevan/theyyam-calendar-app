import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:sensors_plus/sensors_plus.dart';

import '../art/fire.dart';
import '../photos.dart';
import '../theme.dart';

/// Phone tilt, smoothed, shared by every depth layer (-1..1 on each axis).
class Tilt {
  Tilt._();
  static final instance = Tilt._();
  final ValueNotifier<Offset> value = ValueNotifier(Offset.zero);
  StreamSubscription<AccelerometerEvent>? _sub;
  int _users = 0;

  void attach() {
    _users++;
    if (_sub != null || kIsWeb) return;
    try {
      _sub = accelerometerEventStream(samplingPeriod: SensorInterval.gameInterval).listen((e) {
        final target = Offset((e.x / 6).clamp(-1.0, 1.0), ((e.y - 6) / 6).clamp(-1.0, 1.0));
        value.value = Offset.lerp(value.value, target, 0.12)!;
      }, onError: (_) {}, cancelOnError: true);
    } catch (_) {}
  }

  void detach() {
    _users--;
    if (_users <= 0) {
      _users = 0;
      _sub?.cancel();
      _sub = null;
    }
  }
}

/// A real Theyyam photograph split into depth layers:
///   background photo  ->  title text  ->  cut-out Theyyam  ->  embers
/// As the page scrolls the background sinks and blurs, the title rises away
/// and the Theyyam grows towards the viewer. Tilting the phone shifts the
/// layers against each other.
class DepthHero extends StatefulWidget {
  final String photoId;
  final ScrollController? controller;
  final Widget? behind;
  final Widget? front;
  final bool intro;
  final Alignment alignment;
  final double embers;
  const DepthHero({
    super.key,
    required this.photoId,
    this.controller,
    this.behind,
    this.front,
    this.intro = true,
    this.alignment = Alignment.center,
    this.embers = 1,
  });

  @override
  State<DepthHero> createState() => _DepthHeroState();
}

class _DepthHeroState extends State<DepthHero> with SingleTickerProviderStateMixin {
  late final AnimationController _intro =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 2200));

  @override
  void initState() {
    super.initState();
    Tilt.instance.attach();
    if (widget.intro) {
      _intro.forward();
    } else {
      _intro.value = 1;
    }
  }

  @override
  void dispose() {
    Tilt.instance.detach();
    _intro.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lib = PhotoLibrary.instance;
    final bg = lib.image(widget.photoId);
    final cut = lib.cutout(widget.photoId);
    final listen = Listenable.merge([
      _intro,
      Tilt.instance.value,
      if (widget.controller != null) widget.controller!,
    ]);
    return LayoutBuilder(builder: (context, box) {
      final h = box.maxHeight;
      return AnimatedBuilder(
        animation: listen,
        builder: (context, _) {
          final c = widget.controller;
          final p = (c != null && c.hasClients) ? (c.offset / (h * 0.9)).clamp(0.0, 1.0) : 0.0;
          final i = Curves.easeOutCubic.transform(_intro.value);
          final tilt = Tilt.instance.value.value;

          Widget layer(ImageProvider img, {required double scale, required Offset shift}) => Positioned.fill(
                child: Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.translationValues(shift.dx, shift.dy, 0)..scale(scale, scale, 1),
                  child: Image(image: img, fit: BoxFit.cover, alignment: widget.alignment, gaplessPlayback: true),
                ),
              );

          return ClipRect(
            child: Stack(fit: StackFit.expand, children: [
              const ColoredBox(color: TC.bg),
              // Background: zooms out on entry, sinks and softens on scroll.
              ImageFiltered(
                imageFilter: _blur(p * 6),
                child: Stack(fit: StackFit.expand, children: [
                  layer(bg,
                      scale: 1.10 + 0.10 * p + (1 - i) * 0.22,
                      shift: Offset(-tilt.dx * 10, p * h * 0.42 - tilt.dy * 8)),
                ]),
              ),
              // Darken the scene so the cut-out reads as the subject.
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.55),
                        Colors.black.withValues(alpha: cut == null ? 0.15 : 0.35 + 0.3 * p),
                        TC.bg.withValues(alpha: 0.95),
                      ],
                      stops: const [0, 0.5, 1],
                    ),
                  ),
                ),
              ),
              if (widget.behind != null)
                Positioned.fill(
                  child: Transform.translate(
                    offset: Offset(-tilt.dx * 4, -p * h * 0.55 + (1 - i) * 50),
                    child: Opacity(opacity: (i - p * 1.6).clamp(0.0, 1.0), child: widget.behind),
                  ),
                ),
              // The Theyyam itself, lifted out of the photo, moving towards you.
              if (cut != null)
                Opacity(
                  opacity: Curves.easeIn.transform(((_intro.value - 0.15) / 0.85).clamp(0.0, 1.0)),
                  child: Stack(fit: StackFit.expand, children: [
                    layer(cut,
                        scale: 1.10 + 0.10 * p + 0.22 * p + (1 - i) * 0.12,
                        shift: Offset(tilt.dx * 12, -p * h * 0.06 + (1 - i) * 70 + tilt.dy * 6)),
                  ]),
                ),
              if (widget.embers > 0)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: h * 0.7,
                  child: IgnorePointer(
                    child: Opacity(
                      opacity: widget.embers,
                      child: const FireGlow(height: 400, flames: 0, embers: 34, showFlames: false),
                    ),
                  ),
                ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: h * 0.35,
                child: const IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0x000C0405), TC.bg],
                      ),
                    ),
                  ),
                ),
              ),
              if (widget.front != null)
                Positioned.fill(
                  child: Opacity(
                    opacity: (math.min(i * 1.4, 1.0) - p * 2.2).clamp(0.0, 1.0),
                    child: Transform.translate(offset: Offset(0, (1 - i) * 30 - p * 40), child: widget.front),
                  ),
                ),
            ]),
          );
        },
      );
    });
  }

  static ImageFilter _blur(double sigma) => ImageFilter.blur(sigmaX: sigma, sigmaY: sigma, tileMode: TileMode.decal);
}

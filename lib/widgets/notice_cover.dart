import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../app_state.dart';
import '../art/fire.dart';
import '../theme.dart';

/// Cover for a festival that has an uploaded notice: the whole poster,
/// readable, floating over a blurred copy of itself. Scrolling eases it back;
/// tapping opens it full-screen.
class NoticeCover extends StatelessWidget {
  final String url;
  final ScrollController controller;
  final Widget fallback;
  const NoticeCover({super.key, required this.url, required this.controller, required this.fallback});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context).s;
    final top = MediaQuery.paddingOf(context).top;
    return LayoutBuilder(builder: (context, box) {
      final h = box.maxHeight;
      return AnimatedBuilder(
        animation: controller,
        builder: (context, _) {
          final p = controller.hasClients ? (controller.offset / h).clamp(0.0, 1.0) : 0.0;
          return ClipRect(
            child: Stack(fit: StackFit.expand, children: [
              const ColoredBox(color: TC.bg),
              // Blurred, darkened poster fills the frame.
              Transform.scale(
                scale: 1.25 + 0.15 * p,
                child: ImageFiltered(
                  imageFilter: ImageFilter.blur(sigmaX: 26, sigmaY: 26, tileMode: TileMode.decal),
                  child: Image.network(url, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const SizedBox.shrink()),
                ),
              ),
              ColoredBox(color: Colors.black.withValues(alpha: 0.45 + 0.3 * p)),
              const Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: 260,
                child: IgnorePointer(child: FireGlow(height: 260, flames: 0, embers: 22, showFlames: false)),
              ),
              // The poster itself, whole and readable.
              Positioned.fill(
                top: top + 58,
                bottom: 40,
                left: 22,
                right: 22,
                child: Transform.translate(
                  offset: Offset(0, p * h * 0.28),
                  child: Transform.scale(
                    scale: 1 - 0.1 * p,
                    child: Opacity(
                      opacity: (1 - p * 1.2).clamp(0.0, 1.0),
                      child: GestureDetector(
                        onTap: () => NoticeViewer.open(context, url),
                        child: Hero(
                          tag: 'notice-$url',
                          child: Image.network(
                            url,
                            fit: BoxFit.contain,
                            frameBuilder: (_, child, frame, sync) => sync
                                ? child
                                : AnimatedOpacity(
                                    opacity: frame == null ? 0 : 1,
                                    duration: const Duration(milliseconds: 500),
                                    child: AnimatedScale(
                                      scale: frame == null ? 0.94 : 1,
                                      duration: const Duration(milliseconds: 600),
                                      curve: Curves.easeOutCubic,
                                      child: child,
                                    ),
                                  ),
                            loadingBuilder: (_, child, progress) => progress == null
                                ? child
                                : const Center(child: CircularProgressIndicator(color: TC.gold, strokeWidth: 2)),
                            errorBuilder: (_, __, ___) => fallback,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: 70,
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
              Positioned(
                right: 18,
                bottom: 14,
                child: Opacity(
                  opacity: (1 - p * 3).clamp(0.0, 1.0),
                  child: GestureDetector(
                    onTap: () => NoticeViewer.open(context, url),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: TC.gold.withValues(alpha: 0.5)),
                      ),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        const Icon(Icons.zoom_out_map_rounded, color: TC.gold, size: 15),
                        const SizedBox(width: 6),
                        Text(s.viewNotice, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
                      ]),
                    ),
                  ),
                ),
              ),
            ]),
          );
        },
      );
    }).animate().fadeIn(duration: 400.ms);
  }
}

/// Full-screen notice with pinch-to-zoom.
class NoticeViewer extends StatelessWidget {
  final String url;
  const NoticeViewer(this.url, {super.key});

  static void open(BuildContext context, String url) => Navigator.of(context).push(PageRouteBuilder(
        opaque: false,
        barrierColor: Colors.black,
        transitionDuration: const Duration(milliseconds: 350),
        pageBuilder: (_, __, ___) => NoticeViewer(url),
        transitionsBuilder: (_, a, __, child) => FadeTransition(opacity: a, child: child),
      ));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(children: [
        Positioned.fill(
          child: InteractiveViewer(
            maxScale: 6,
            child: Center(child: Hero(tag: 'notice-$url', child: Image.network(url, fit: BoxFit.contain))),
          ),
        ),
        Positioned(
          top: MediaQuery.paddingOf(context).top + 8,
          right: 12,
          child: IconButton.filled(
            style: IconButton.styleFrom(backgroundColor: Colors.white.withValues(alpha: 0.15)),
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.close_rounded, color: Colors.white),
          ),
        ),
      ]),
    );
  }
}

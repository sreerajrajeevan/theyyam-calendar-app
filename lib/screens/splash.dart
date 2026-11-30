import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../app_state.dart';
import '../art/fire.dart';
import '../art/patterns.dart';
import '../art/theyyam_art.dart';
import '../data/models.dart';
import '../theme.dart';
import 'shell.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  Timer? _timer;
  bool _leaving = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final app = AppScope.read(context);
      if (!app.firstRun) _timer = Timer(const Duration(milliseconds: 2600), _go);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _go() {
    if (_leaving || !mounted) return;
    _leaving = true;
    Navigator.of(context).pushReplacement(PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 700),
      pageBuilder: (_, __, ___) => const Shell(),
      transitionsBuilder: (_, a, __, child) => FadeTransition(
        opacity: CurvedAnimation(parent: a, curve: Curves.easeOut),
        child: ScaleTransition(scale: Tween(begin: 1.06, end: 1.0).animate(CurvedAnimation(parent: a, curve: Curves.easeOutCubic)), child: child),
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = app.s;
    final size = MediaQuery.sizeOf(context);
    return Scaffold(
      backgroundColor: TC.night,
      body: Stack(children: [
        Positioned.fill(
          child: Container(
            decoration: const BoxDecoration(
              gradient: RadialGradient(center: Alignment(0, -0.3), radius: 1.1, colors: [TC.redDeep, TC.maroon, TC.night]),
            ),
          ),
        ),
        Positioned(
          top: size.height * 0.06,
          left: 0,
          right: 0,
          child: Center(child: Mandala(size: size.width * 1.2, color: TC.gold.withValues(alpha: 0.07))),
        ),
        const Positioned(left: 0, right: 0, bottom: 0, child: FireGlow(height: 220, flames: 0, embers: 40, showFlames: false)),
        SafeArea(
          child: Column(children: [
            const Spacer(flex: 2),
            TheyyamFace(size: size.width * 0.78)
                .animate()
                .scale(begin: const Offset(0.4, 0.4), duration: 1100.ms, curve: Curves.easeOutBack)
                .fadeIn(duration: 600.ms)
                .then()
                .shimmer(duration: 1400.ms, color: TC.gold.withValues(alpha: 0.35)),
            const SizedBox(height: 18),
            Text(s.appName, textAlign: TextAlign.center, style: displayFont(app.lang, size: 40, color: Colors.white))
                .animate(delay: 500.ms)
                .fadeIn(duration: 600.ms)
                .slideY(begin: 0.4, end: 0, curve: Curves.easeOutCubic),
            Container(width: 56, height: 3, margin: const EdgeInsets.symmetric(vertical: 12), color: TC.red)
                .animate(delay: 800.ms)
                .scaleX(begin: 0, end: 1, duration: 500.ms, curve: Curves.easeOut),
            Text(s.tagline, style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 15, letterSpacing: 0.4))
                .animate(delay: 950.ms)
                .fadeIn(duration: 600.ms),
            const Spacer(flex: 2),
            if (app.firstRun) _languagePicker(app) else const SizedBox(height: 40),
            const SizedBox(height: 18),
            const KolamBorder(height: 18, background: TC.night),
          ]),
        ),
      ]),
    );
  }

  Widget _languagePicker(AppState app) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(children: [
        Text('Choose language · ഭാഷ · भाषा', style: TextStyle(color: Colors.white.withValues(alpha: 0.75), fontSize: 13)),
        const SizedBox(height: 12),
        Row(
          children: [
            for (final l in Lang.values)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  child: OutlinedButton(
                    onPressed: () async {
                      await app.setLang(l);
                      _go();
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: TC.gold, width: 1.4),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    child: Text(l.nativeName, style: const TextStyle(fontWeight: FontWeight.w700)),
                  ),
                ),
              ),
          ],
        ),
      ]),
    ).animate(delay: 1300.ms).fadeIn(duration: 500.ms).slideY(begin: 0.3, end: 0);
  }
}

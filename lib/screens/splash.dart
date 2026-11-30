import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../app_state.dart';
import '../art/patterns.dart';
import '../data/models.dart';
import '../photos.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/depth_hero.dart';
import 'shell.dart';

/// Opening scene: a real Theyyam steps out of the dark, the title sits
/// behind it, embers rise.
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
      final lib = PhotoLibrary.instance;
      for (final id in lib.heroes.take(2)) {
        precacheImage(lib.image(id), context);
        final c = lib.cutout(id);
        if (c != null) precacheImage(c, context);
      }
      if (!AppScope.read(context).firstRun) _timer = Timer(const Duration(milliseconds: 3000), _go);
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
      transitionDuration: const Duration(milliseconds: 900),
      pageBuilder: (_, __, ___) => const Shell(),
      transitionsBuilder: (_, a, __, child) => FadeTransition(
        opacity: CurvedAnimation(parent: a, curve: Curves.easeOut),
        child: ScaleTransition(scale: Tween(begin: 1.08, end: 1.0).animate(CurvedAnimation(parent: a, curve: Curves.easeOutCubic)), child: child),
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = app.s;
    final heroes = PhotoLibrary.instance.heroes;
    final id = heroes.isEmpty ? null : heroes.first;

    final behind = Align(
      alignment: const Alignment(0, -0.5),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text('THEYYAM',
              style: displayFont(Lang.en, size: 96, color: Colors.white.withValues(alpha: 0.9)).copyWith(letterSpacing: 8)),
        ),
      ),
    );

    final front = SafeArea(
      child: Column(children: [
        const Spacer(),
        const AppLogo(size: 112)
            .animate(delay: 600.ms)
            .scale(begin: const Offset(0.3, 0.3), duration: 900.ms, curve: Curves.easeOutBack)
            .rotate(begin: -0.25, end: 0, duration: 900.ms, curve: Curves.easeOutCubic)
            .fadeIn(duration: 400.ms),
        const SizedBox(height: 14),
        Text(s.appName, textAlign: TextAlign.center, style: displayFont(app.lang, size: 38))
            .animate(delay: 900.ms)
            .fadeIn(duration: 700.ms)
            .slideY(begin: 0.4, end: 0, curve: Curves.easeOutCubic),
        Container(width: 56, height: 3, margin: const EdgeInsets.symmetric(vertical: 12), color: TC.red)
            .animate(delay: 1200.ms)
            .scaleX(begin: 0, end: 1, duration: 500.ms, curve: Curves.easeOut),
        Text(s.tagline, style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 15, letterSpacing: 0.4))
            .animate(delay: 1350.ms)
            .fadeIn(duration: 600.ms),
        const SizedBox(height: 28),
        if (app.firstRun) _languagePicker(app) else const SizedBox(height: 60),
        const SizedBox(height: 18),
        const KolamBorder(height: 14),
      ]),
    );

    return Scaffold(
      backgroundColor: TC.bg,
      body: id == null
          ? front
          : DepthHero(photoId: id, behind: behind, front: front, alignment: const Alignment(0.2, -0.3)),
    );
  }

  Widget _languagePicker(AppState app) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(children: [
        Text('Choose language · ഭാഷ · भाषा', style: TextStyle(color: Colors.white.withValues(alpha: 0.75), fontSize: 13)),
        const SizedBox(height: 12),
        Row(children: [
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
                    backgroundColor: Colors.black.withValues(alpha: 0.35),
                    side: const BorderSide(color: TC.gold, width: 1.2),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  child: Text(l.nativeName, style: const TextStyle(fontWeight: FontWeight.w700)),
                ),
              ),
            ),
        ]),
      ]),
    ).animate(delay: 1700.ms).fadeIn(duration: 500.ms).slideY(begin: 0.3, end: 0);
  }
}

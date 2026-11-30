import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../app_state.dart';
import '../art/patterns.dart';
import '../art/theyyam_art.dart';
import '../data/models.dart';
import '../data/wiki.dart';
import '../screens/festival_detail.dart';
import '../theme.dart';

/// Springy press feedback for any tappable surface.
class Pressable extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double scale;
  const Pressable({super.key, required this.child, this.onTap, this.scale = 0.96});

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _down = true),
      onTapCancel: () => setState(() => _down = false),
      onTapUp: (_) => setState(() => _down = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _down ? widget.scale : 1,
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOutBack,
        child: widget.child,
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  final String title;
  final String? action;
  final VoidCallback? onAction;
  const SectionHeader(this.title, {super.key, this.action, this.onAction});

  @override
  Widget build(BuildContext context) {
    final lang = AppScope.of(context).lang;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 22, 12, 10),
      child: Row(
        children: [
          Container(width: 4, height: 22, decoration: BoxDecoration(color: TC.red, borderRadius: BorderRadius.circular(2))),
          const SizedBox(width: 10),
          Expanded(child: Text(title, style: displayFont(lang, size: 21, color: TC.redDeep))),
          if (action != null)
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(foregroundColor: TC.red),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Text(action!, style: const TextStyle(fontWeight: FontWeight.w600)),
                const Icon(Icons.chevron_right_rounded, size: 20),
              ]),
            ),
        ],
      ),
    );
  }
}

/// Square date tile: day number + short month (+ Malayalam date beneath).
class DateBadge extends StatelessWidget {
  final DateTime date;
  final bool dark;
  const DateBadge(this.date, {super.key, this.dark = false});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final yd = app.data?.yearDay(date);
    return Container(
      width: 58,
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        gradient: dark ? null : const LinearGradient(colors: [TC.redBright, TC.redDeep], begin: Alignment.topLeft, end: Alignment.bottomRight),
        color: dark ? Colors.white.withValues(alpha: 0.12) : null,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text('${date.day}', style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800, height: 1)),
        const SizedBox(height: 2),
        Text(app.s.monthShort(date.month).toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.fade,
            style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 0.6)),
        if (yd != null && yd.kollaDate.isNotEmpty) ...[
          Container(margin: const EdgeInsets.symmetric(vertical: 4), width: 26, height: 1, color: Colors.white24),
          Text('${yd.kollaMonth.of(app.lang).characters.take(app.lang == Lang.en ? 3 : 4)} ${yd.kollaDate}',
              maxLines: 1,
              style: const TextStyle(color: TC.turmeric, fontSize: 9.5, fontWeight: FontWeight.w700)),
        ],
      ]),
    );
  }
}

/// Generated header art for a festival or Theyyam: a deep red stage with the
/// animated Theyyam face, seeded so each kavu looks a little different.
class StageArt extends StatelessWidget {
  final int seed;
  final double faceSize;
  final bool animate;
  final Alignment faceAlign;
  const StageArt({super.key, required this.seed, this.faceSize = 220, this.animate = true, this.faceAlign = Alignment.center});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(gradient: TC.heroGradient),
      child: Stack(fit: StackFit.expand, children: [
        Positioned(
          right: -60,
          top: -60,
          child: Mandala(size: 240, color: Colors.white.withValues(alpha: 0.06)),
        ),
        Align(
          alignment: faceAlign,
          child: TheyyamFace(size: faceSize, palette: TheyyamPalette.forSeed(seed), play: animate),
        ),
      ]),
    );
  }
}

/// Network image with a soft fade-in; falls back to [fallback] on error.
class FadeImage extends StatelessWidget {
  final String url;
  final Widget fallback;
  final BoxFit fit;
  const FadeImage(this.url, {super.key, required this.fallback, this.fit = BoxFit.cover});

  @override
  Widget build(BuildContext context) {
    return Image.network(
      url,
      fit: fit,
      frameBuilder: (_, child, frame, sync) {
        if (sync) return child;
        return Stack(fit: StackFit.expand, children: [
          fallback,
          AnimatedOpacity(opacity: frame == null ? 0 : 1, duration: const Duration(milliseconds: 450), child: child),
        ]);
      },
      errorBuilder: (_, __, ___) => fallback,
    );
  }
}

/// Round Theyyam portrait: Theyyam Wiki photo when there is one, otherwise
/// the generated Theyyam face.
class TheyyamAvatar extends StatelessWidget {
  final Theyyam? theyyam;
  final String englishName;
  final int seed;
  final double size;
  const TheyyamAvatar({super.key, this.theyyam, required this.englishName, required this.seed, this.size = 56});

  @override
  Widget build(BuildContext context) {
    // Crop in on the face so it reads at thumbnail size.
    final art = Container(
      color: TC.maroon,
      child: OverflowBox(
        maxWidth: size * 2.1,
        maxHeight: size * 2.1,
        alignment: const Alignment(0, 0.32),
        child: TheyyamFace(size: size * 2.1, palette: TheyyamPalette.forSeed(seed), play: false, glow: false),
      ),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.28),
      child: SizedBox.square(
        dimension: size,
        child: FutureBuilder<String?>(
          future: WikiPhotos.instance.photoFor(englishName),
          builder: (_, snap) {
            final url = snap.data;
            if (url == null) return art;
            return FadeImage(url, fallback: art);
          },
        ),
      ),
    );
  }
}

class FestivalCard extends StatelessWidget {
  final Festival festival;
  final int index;
  final DateTime? forDay;
  const FestivalCard(this.festival, {super.key, this.index = 0, this.forDay});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = app.s;
    final lang = app.lang;
    final f = festival;
    final saved = app.isSaved(f);
    final today = app.today;
    final ongoing = f.isOn(today);
    final diff = f.start.difference(today).inDays;
    String? chip;
    if (ongoing) {
      chip = s.ongoing;
    } else if (diff == 1) {
      chip = s.tomorrow;
    } else if (diff > 1 && diff <= 7) {
      chip = s.inDays(diff);
    }
    final hasImage = f.image.of(lang).startsWith('http');

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Pressable(
        onTap: () => FestivalDetail.open(context, f),
        child: Container(
          decoration: BoxDecoration(
            color: TC.paper,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: TC.line),
            boxShadow: [BoxShadow(color: TC.redDeep.withValues(alpha: 0.07), blurRadius: 18, offset: const Offset(0, 8))],
          ),
          padding: const EdgeInsets.all(10),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Hero(
              tag: 'art-${f.id}',
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: SizedBox(
                  width: 86,
                  height: 104,
                  child: Stack(fit: StackFit.expand, children: [
                    hasImage
                        ? FadeImage(f.image.of(lang), fallback: StageArt(seed: f.seed, faceSize: 110, animate: false))
                        : StageArt(seed: f.seed, faceSize: 110, animate: false),
                    Positioned(
                      left: 6,
                      bottom: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(8)),
                        child: Text('${f.start.day} ${s.monthShort(f.start.month)}',
                            style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w700)),
                      ),
                    ),
                  ]),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  if (chip != null)
                    Container(
                      margin: const EdgeInsets.only(bottom: 4),
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: ongoing ? TC.red : TC.gold.withValues(alpha: 0.22),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        if (ongoing) ...[
                          Container(width: 6, height: 6, decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle))
                              .animate(onPlay: (c) => c.repeat(reverse: true))
                              .fadeOut(duration: 700.ms),
                          const SizedBox(width: 5),
                        ],
                        Text(chip,
                            style: TextStyle(
                                fontSize: 10.5, fontWeight: FontWeight.w700, color: ongoing ? Colors.white : TC.redDeep)),
                      ]),
                    ),
                  const Spacer(),
                  if (saved) const Icon(Icons.bookmark_rounded, color: TC.red, size: 18),
                ]),
                Text(f.kavuName.of(lang),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: TC.redDeep, height: 1.25)),
                const SizedBox(height: 4),
                _Meta(Icons.place_rounded,
                    [f.place.of(lang), f.district.of(lang)].where((e) => e.isNotEmpty).join(', ')),
                _Meta(Icons.event_rounded,
                    '${s.range(f.start, f.end)}${f.kollavarsham.of(lang).isNotEmpty ? ' · ${f.kollavarsham.of(lang)}' : ''}'),
                if (f.theyyams.isNotEmpty)
                  _Meta(Icons.auto_awesome_rounded, f.theyyams.map((t) => t.name.of(lang)).join(', ')),
              ]),
            ),
          ]),
        ),
      ),
    )
        .animate()
        .fadeIn(duration: 380.ms, delay: (40 * (index % 10)).ms)
        .slideY(begin: 0.12, end: 0, curve: Curves.easeOutCubic, duration: 420.ms, delay: (40 * (index % 10)).ms);
  }
}

class _Meta extends StatelessWidget {
  final IconData icon;
  final String text;
  const _Meta(this.icon, this.text);

  @override
  Widget build(BuildContext context) {
    if (text.trim().isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 3),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(padding: const EdgeInsets.only(top: 1), child: Icon(icon, size: 14, color: TC.red)),
        const SizedBox(width: 5),
        Expanded(
          child: Text(text,
              maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: TC.muted, height: 1.3)),
        ),
      ]),
    );
  }
}

class EmptyState extends StatelessWidget {
  final String title;
  final String? hint;
  final int seed;
  const EmptyState({super.key, required this.title, this.hint, this.seed = 2});

  @override
  Widget build(BuildContext context) {
    final lang = AppScope.of(context).lang;
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Opacity(opacity: 0.9, child: TheyyamFace(size: 130, palette: TheyyamPalette.forSeed(seed))),
        const SizedBox(height: 12),
        Text(title, textAlign: TextAlign.center, style: displayFont(lang, size: 20, color: TC.redDeep)),
        if (hint != null) ...[
          const SizedBox(height: 6),
          Text(hint!, textAlign: TextAlign.center, style: const TextStyle(color: TC.muted)),
        ],
      ]),
    ).animate().fadeIn(duration: 400.ms).scale(begin: const Offset(0.95, 0.95));
  }
}

/// Bottom kolam strip used at the foot of screens, like the mockups.
class FooterKolam extends StatelessWidget {
  const FooterKolam({super.key});
  @override
  Widget build(BuildContext context) => const Padding(
        padding: EdgeInsets.only(top: 24),
        child: KolamBorder(height: 16),
      );
}

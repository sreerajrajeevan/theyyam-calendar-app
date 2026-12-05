import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../app_state.dart';
import '../art/patterns.dart';
import '../data/models.dart';
import '../i18n.dart';
import '../photos.dart';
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
      padding: const EdgeInsets.fromLTRB(20, 26, 12, 12),
      child: Row(
        children: [
          Expanded(child: Text(title, style: displayFont(lang, size: 22))),
          if (action != null)
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(foregroundColor: TC.gold),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Text(action!, style: const TextStyle(fontWeight: FontWeight.w600)),
                const Icon(Icons.arrow_forward_rounded, size: 18),
              ]),
            ),
        ],
      ),
    ).animate().fadeIn(duration: 500.ms).slideX(begin: -0.04, end: 0, curve: Curves.easeOutCubic);
  }
}

/// Network image with a soft fade-in; falls back to [fallback] on error.
class FadeImage extends StatelessWidget {
  final String url;
  final Widget fallback;
  final BoxFit fit;
  final Alignment alignment;
  const FadeImage(this.url, {super.key, required this.fallback, this.fit = BoxFit.cover, this.alignment = Alignment.center});

  @override
  Widget build(BuildContext context) {
    return Image.network(
      url,
      fit: fit,
      alignment: alignment,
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

/// Photo for a festival (the website's poster if there is one, else a real
/// Theyyam photograph), drifting with scroll.
/// Festival artwork: the festival's own notice/poster when the admins have
/// uploaded one, otherwise a plain designed card (never a Theyyam photo that
/// may belong to some other temple).
class FestivalPhoto extends StatelessWidget {
  final Festival festival;
  final double extent;
  const FestivalPhoto(this.festival, {super.key, this.extent = 0.28});

  @override
  Widget build(BuildContext context) {
    final lang = AppScope.of(context).lang;
    final poster = festival.noticeUrl(lang);
    final art = FestivalPattern(festival);
    if (poster != null) return FadeImage(poster, fallback: art, alignment: const Alignment(0, -0.6));
    return art;
  }
}

/// Deep-red gradient with a mandala, shade picked per temple.
class FestivalPattern extends StatelessWidget {
  final Festival festival;
  const FestivalPattern(this.festival, {super.key});

  static const _palettes = [
    [Color(0xFF5A0F0B), Color(0xFF1C0606)],
    [Color(0xFF6B2A08), Color(0xFF1E0A04)],
    [Color(0xFF4A0D1F), Color(0xFF16050A)],
    [Color(0xFF5C3A0A), Color(0xFF1A1004)],
  ];

  @override
  Widget build(BuildContext context) {
    final seed = festival.seed;
    final p = _palettes[seed % _palettes.length];
    final dx = (seed % 3 - 1) * 0.35;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topRight, end: Alignment.bottomLeft, colors: p),
      ),
      child: ClipRect(
        child: Stack(fit: StackFit.expand, children: [
          Align(
            alignment: Alignment(0.9 + dx * 0.2, -0.7),
            child: Opacity(
              opacity: 0.28,
              child: Mandala(size: 230, color: TC.gold, spin: false),
            ),
          ),
        ]),
      ),
    );
  }
}

/// Theyyam portrait: the real photo when we have one for this Theyyam,
/// otherwise a typographic tile (never another Theyyam's photo).
class TheyyamAvatar extends StatelessWidget {
  final String theyyamKey;
  final String name;
  final double size;
  final double radius;
  const TheyyamAvatar({super.key, required this.theyyamKey, required this.name, this.size = 56, this.radius = 0.28});

  @override
  Widget build(BuildContext context) {
    final id = PhotoLibrary.instance.forTheyyamKey(theyyamKey);
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * radius),
      child: SizedBox.square(
        dimension: size,
        child: id != null
            ? Image(image: PhotoLibrary.instance.image(id), fit: BoxFit.cover, alignment: const Alignment(0, -0.35))
            : NameTile(name: name, size: size),
      ),
    );
  }
}

class NameTile extends StatelessWidget {
  final String name;
  final double size;
  const NameTile({super.key, required this.name, required this.size});

  @override
  Widget build(BuildContext context) {
    final initial = name.characters.isEmpty ? '' : name.characters.first;
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF5A0B10), Color(0xFF1E0607)],
        ),
      ),
      child: Stack(fit: StackFit.expand, children: [
        Positioned(
          right: -size * 0.3,
          bottom: -size * 0.3,
          child: Mandala(size: size * 1.1, color: TC.gold.withValues(alpha: 0.18), spin: false),
        ),
        Center(
          child: Text(initial, style: TextStyle(color: TC.gold, fontSize: size * 0.42, fontWeight: FontWeight.w800)),
        ),
      ]),
    );
  }
}

class FestivalCard extends StatelessWidget {
  final Festival festival;
  final int index;
  final bool compact;

  /// When listing one calendar day: the badge shows that day and, for
  /// multi-day festivals, which day of the festival it is.
  final DateTime? day;
  const FestivalCard(this.festival, {super.key, this.index = 0, this.compact = false, this.day});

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
    final h = compact ? (day != null && festival.days > 1 && festival.days <= 45 ? 176.0 : 156.0) : 210.0;
    final d = (50 * (index % 8)).ms;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Pressable(
        scale: 0.97,
        onTap: () => FestivalDetail.open(context, f),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(26),
          child: SizedBox(
            height: h,
            child: Stack(fit: StackFit.expand, children: [
              Hero(tag: 'art-${f.id}', child: FestivalPhoto(f)),
              const DecoratedBox(decoration: BoxDecoration(gradient: TC.fadeDown)),
              Positioned(left: 14, top: 14, child: _GlassDate(date: day ?? f.start, s: s)),
              Positioned(
                right: 12,
                top: 12,
                child: Row(children: [
                  if (chip != null) _Chip(text: chip, live: ongoing),
                  if (saved) ...[
                    const SizedBox(width: 6),
                    const Icon(Icons.bookmark_rounded, color: TC.gold, size: 20),
                  ],
                ]),
              ),
              Positioned(
                left: 16,
                right: 16,
                bottom: 14,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(f.kavuName.of(lang),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w700, color: Colors.white, height: 1.25)),
                  const SizedBox(height: 4),
                  Row(children: [
                    const Icon(Icons.place_rounded, size: 14, color: TC.gold),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        [f.place.of(lang), f.district.of(lang)].where((e) => e.isNotEmpty).join(', '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12.5, color: Colors.white.withValues(alpha: 0.82)),
                      ),
                    ),
                  ]),
                  if (day != null && f.days > 1 && f.days <= 45) ...[
                    const SizedBox(height: 4),
                    Text('${s.dayOf(f.dayNumber(day!), f.days)}  ·  ${s.range(f.start, f.end)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12, color: TC.turmeric, fontWeight: FontWeight.w600)),
                  ],
                  if (!compact && f.theyyams.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(f.theyyams.map((t) => t.name.of(lang)).join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12, color: TC.turmeric, fontWeight: FontWeight.w600)),
                  ],
                ]),
              ),
            ]),
          ),
        ),
      ),
    )
        .animate()
        .fadeIn(duration: 450.ms, delay: d)
        .slideY(begin: 0.10, end: 0, curve: Curves.easeOutCubic, duration: 500.ms, delay: d)
        .scale(begin: const Offset(0.97, 0.97), duration: 500.ms, delay: d);
  }
}

class _GlassDate extends StatelessWidget {
  final DateTime date;
  final S s;
  const _GlassDate({required this.date, required this.s});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
      ),
      child: Column(children: [
        Text('${date.day}', style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800, height: 1)),
        Text(s.monthShort(date.month).toUpperCase(),
            style: const TextStyle(color: TC.gold, fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 0.8)),
      ]),
    );
  }
}

class _Chip extends StatelessWidget {
  final String text;
  final bool live;
  const _Chip({required this.text, required this.live});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(
          color: live ? TC.red : Colors.black.withValues(alpha: 0.45),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (live) ...[
            Container(width: 6, height: 6, decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle))
                .animate(onPlay: (c) => c.repeat(reverse: true))
                .fadeOut(duration: 700.ms),
            const SizedBox(width: 5),
          ],
          Text(text, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white)),
        ]),
      );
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
        Mandala(size: 110, color: TC.gold.withValues(alpha: 0.35)),
        const SizedBox(height: 14),
        Text(title, textAlign: TextAlign.center, style: displayFont(lang, size: 19)),
        if (hint != null) ...[
          const SizedBox(height: 6),
          Text(hint!, textAlign: TextAlign.center, style: const TextStyle(color: TC.muted)),
        ],
      ]),
    ).animate().fadeIn(duration: 400.ms).scale(begin: const Offset(0.95, 0.95));
  }
}

/// Bottom kolam strip used at the foot of screens.
class FooterKolam extends StatelessWidget {
  const FooterKolam({super.key});
  @override
  Widget build(BuildContext context) => const Padding(
        padding: EdgeInsets.only(top: 28),
        child: Opacity(opacity: 0.85, child: KolamBorder(height: 12)),
      );
}

/// The app's logo (round badge).
class AppLogo extends StatelessWidget {
  final double size;
  const AppLogo({super.key, this.size = 40});
  @override
  Widget build(BuildContext context) => Image.asset('assets/brand/logo.webp', width: size, height: size, filterQuality: FilterQuality.medium);
}

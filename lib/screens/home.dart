import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../app_state.dart';
import '../data/models.dart';
import '../photos.dart';
import '../services/ads.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/depth_hero.dart';
import '../widgets/feed_banner.dart';
import 'festival_detail.dart';
import 'search.dart';
import 'settings.dart';
import 'shell.dart';
import 'theyyam_detail.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(CalendarAds.gatherConsent());
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = app.s;
    final data = app.data;
    final today = app.today;
    final todays = data?.on(today) ?? const <Festival>[];
    final upcoming = (data?.upcoming(today) ?? const <Festival>[]).where((f) => !f.isOn(today)).toList();
    final screenH = MediaQuery.sizeOf(context).height;

    // Theyyams with photos, most frequent first.
    final lib = PhotoLibrary.instance;
    final pictured = (data?.theyyams.values.where((t) => lib.forTheyyamKey(t.key) != null).toList() ?? <Theyyam>[])
      ..sort((a, b) => b.festivals.length.compareTo(a.festivals.length));

    return Scaffold(
      body: Stack(children: [
        RefreshIndicator(
          color: TC.red,
          backgroundColor: TC.surface,
          edgeOffset: 80,
          onRefresh: app.refresh,
          child: CustomScrollView(
            controller: _scroll,
            physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
            slivers: [
              SliverToBoxAdapter(
                child: SizedBox(height: screenH * 0.86, child: _HeroCarousel(controller: _scroll, todayCount: todays.length)),
              ),
              if (todays.isNotEmpty) ...[
                SliverToBoxAdapter(child: SectionHeader(s.happeningToday)),
                SliverToBoxAdapter(child: _CoverFlow(todays)),
              ],
              if (pictured.isNotEmpty) ...[
                SliverToBoxAdapter(
                  child: SectionHeader(s.theyyams, action: s.viewAll, onAction: () => Shell.goTo(context, 2)),
                ),
                SliverToBoxAdapter(child: _TheyyamRail(pictured.take(16).toList())),
              ],
              SliverToBoxAdapter(
                child: SectionHeader(s.upcoming, action: s.calendar, onAction: () => Shell.goTo(context, 1)),
              ),
              if (data == null)
                const SliverToBoxAdapter(
                  child: Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator(color: TC.red))),
                )
              else if (upcoming.isEmpty)
                SliverToBoxAdapter(child: EmptyState(title: s.noUpcoming))
              else
                SliverList.builder(
                  itemCount: upcoming.length.clamp(0, 30) +
                      (CalendarAds.enabled && upcoming.length > 3 ? 1 : 0),
                  itemBuilder: (_, i) {
                    const bannerIndex = 3;
                    final showBanner = CalendarAds.enabled && upcoming.length > bannerIndex;
                    if (showBanner && i == bannerIndex) return const FeedBanner();
                    final festivalIndex = showBanner && i > bannerIndex ? i - 1 : i;
                    return FestivalCard(upcoming[festivalIndex], index: festivalIndex);
                  },
                ),
              const SliverToBoxAdapter(child: FooterKolam()),
            ],
          ),
        ),
        _TopBar(controller: _scroll),
      ]),
    );
  }
}

/// Floating top bar: transparent over the hero, solid once you scroll.
class _TopBar extends StatelessWidget {
  final ScrollController controller;
  const _TopBar({required this.controller});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = app.s;
    final top = MediaQuery.paddingOf(context).top;
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final o = controller.hasClients ? controller.offset : 0.0;
        final solid = ((o - 260) / 200).clamp(0.0, 1.0);
        return Container(
          padding: EdgeInsets.fromLTRB(16, top + 8, 12, 10),
          decoration: BoxDecoration(
            color: TC.bg.withValues(alpha: 0.92 * solid),
            border: Border(bottom: BorderSide(color: TC.line.withValues(alpha: solid))),
          ),
          child: Row(children: [
            const AppLogo(size: 44),
            const SizedBox(width: 8),
            Expanded(
              child: Pressable(
                scale: 0.98,
                onTap: () => SearchScreen.open(context),
                child: Hero(
                  tag: 'search-bar',
                  child: Material(
                    color: Colors.transparent,
                    child: Container(
                      height: 44,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.35 + 0.3 * solid),
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
                      ),
                      child: Row(children: [
                        const Icon(Icons.search_rounded, color: TC.gold, size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(s.search,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: Colors.white.withValues(alpha: 0.75), fontSize: 13.5)),
                        ),
                      ]),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            if (app.sync == SyncState.syncing)
              const Padding(
                padding: EdgeInsets.only(right: 8),
                child: SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: TC.gold)),
              ),
            Pressable(
              onTap: () => SettingsScreen.open(context),
              child: Container(
                height: 44,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.35 + 0.3 * solid),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
                ),
                child: Row(children: [
                  const Icon(Icons.translate_rounded, color: TC.gold, size: 18),
                  const SizedBox(width: 6),
                  Text(app.lang.code.toUpperCase(),
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13)),
                ]),
              ),
            ),
          ]),
        );
      },
    );
  }
}

/// Cycles through the hero photographs; each one enters with a slow
/// zoom-out and reacts to scroll and tilt.
class _HeroCarousel extends StatefulWidget {
  final ScrollController controller;
  final int todayCount;
  const _HeroCarousel({required this.controller, required this.todayCount});

  @override
  State<_HeroCarousel> createState() => _HeroCarouselState();
}

class _HeroCarouselState extends State<_HeroCarousel> {
  int _i = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 8), (_) {
      final n = PhotoLibrary.instance.heroes.length;
      if (n > 1 && mounted) {
        final o = widget.controller.hasClients ? widget.controller.offset : 0;
        if (o < 200) setState(() => _i = (_i + 1) % n);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = app.s;
    final lang = app.lang;
    final heroes = PhotoLibrary.instance.heroes;
    if (heroes.isEmpty) return const ColoredBox(color: TC.bg);
    final id = heroes[_i % heroes.length];
    final yd = app.data?.yearDay(app.today);

    final behind = Align(
      alignment: const Alignment(0, -0.42),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('തെയ്യം', style: displayFont(Lang.ml, size: 30, color: TC.gold.withValues(alpha: 0.95))),
            Text('THEYYAM',
                style: displayFont(Lang.en, size: 92, color: Colors.white.withValues(alpha: 0.92))
                    .copyWith(letterSpacing: 6, shadows: [const Shadow(blurRadius: 30, color: Colors.black)])),
          ]),
        ),
      ),
    );

    final front = Align(
      alignment: Alignment.bottomLeft,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 34),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(s.tagline, style: displayFont(lang, size: 24)),
          const SizedBox(height: 6),
          if (yd != null)
            Text(
              '${s.today} · ${yd.kollaDate} ${yd.kollaMonth.of(lang)} ${yd.kollaYear}'
              '${yd.nakshatram.of(lang).isNotEmpty ? ' · ${yd.nakshatram.of(lang)}' : ''}',
              style: const TextStyle(color: TC.turmeric, fontSize: 13, fontWeight: FontWeight.w600),
            ),
          const SizedBox(height: 14),
          Row(children: [
            Pressable(
              onTap: () => Shell.goTo(context, 1),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                decoration: BoxDecoration(
                  color: TC.red,
                  borderRadius: BorderRadius.circular(26),
                  boxShadow: [BoxShadow(color: TC.red.withValues(alpha: 0.5), blurRadius: 22, offset: const Offset(0, 6))],
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.local_fire_department_rounded, color: Colors.white, size: 18),
                  const SizedBox(width: 6),
                  Text(s.liveNow(widget.todayCount),
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13.5)),
                ]),
              ),
            ),
            const Spacer(),
            Row(children: [
              for (var k = 0; k < heroes.length; k++)
                GestureDetector(
                  onTap: () => setState(() => _i = k),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    margin: const EdgeInsets.symmetric(horizontal: 2.5),
                    width: k == _i % heroes.length ? 18 : 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: k == _i % heroes.length ? TC.gold : Colors.white.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
            ]),
          ]),
          const SizedBox(height: 10),
          CreditTag(id),
        ]),
      ),
    );

    return GestureDetector(
      onHorizontalDragEnd: (d) {
        final v = d.primaryVelocity ?? 0;
        if (v.abs() < 150) return;
        setState(() => _i = (_i + (v < 0 ? 1 : heroes.length - 1)) % heroes.length);
      },
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 1100),
        switchInCurve: Curves.easeOut,
        switchOutCurve: Curves.easeIn,
        child: DepthHero(
          key: ValueKey(id),
          photoId: id,
          controller: widget.controller,
          behind: behind,
          front: front,
        ),
      ),
    );
  }
}

/// Today's festivals as a 3D cover-flow: cards turn and scale as they slide.
class _CoverFlow extends StatefulWidget {
  final List<Festival> festivals;
  const _CoverFlow(this.festivals);

  @override
  State<_CoverFlow> createState() => _CoverFlowState();
}

class _CoverFlowState extends State<_CoverFlow> {
  final _pc = PageController(viewportFraction: 0.78);

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final lang = app.lang;
    final lib = PhotoLibrary.instance;
    return SizedBox(
      height: 300,
      child: PageView.builder(
        controller: _pc,
        itemCount: widget.festivals.length,
        itemBuilder: (context, i) {
          final f = widget.festivals[i];
          final id = lib.forFestival(f);
          return AnimatedBuilder(
            animation: _pc,
            builder: (context, child) {
              double page = i.toDouble();
              if (_pc.hasClients && _pc.position.haveDimensions) page = _pc.page ?? 0;
              final d = (i - page).clamp(-1.5, 1.5);
              final m = Matrix4.identity()
                ..setEntry(3, 2, 0.0012)
                ..rotateY(-d * 0.45)
                ..scale(1 - d.abs() * 0.12, 1 - d.abs() * 0.12, 1);
              return Transform(
                alignment: d > 0 ? Alignment.centerLeft : Alignment.centerRight,
                transform: m,
                child: Opacity(opacity: (1 - d.abs() * 0.35).clamp(0.3, 1.0), child: _card(context, f, id, d, lang)),
              );
            },
          );
        },
      ),
    ).animate().fadeIn(duration: 600.ms).slideX(begin: 0.15, end: 0, curve: Curves.easeOutCubic);
  }

  Widget _card(BuildContext context, Festival f, String? id, double d, Lang lang) {
    final s = AppScope.of(context).s;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Pressable(
        onTap: () => FestivalDetail.open(context, f),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: Stack(fit: StackFit.expand, children: [
            if (id != null)
              Image(
                image: PhotoLibrary.instance.image(id),
                fit: BoxFit.cover,
                alignment: Alignment(d.clamp(-1.0, 1.0) * 0.8, -0.2),
              )
            else
              const ColoredBox(color: TC.surface2),
            const DecoratedBox(decoration: BoxDecoration(gradient: TC.fadeDown)),
            Positioned(
              left: 16,
              top: 16,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: TC.red, borderRadius: BorderRadius.circular(14)),
                child: Text(s.ongoing, style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w700)),
              ),
            ),
            Positioned(
              left: 18,
              right: 18,
              bottom: 18,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(f.kavuName.of(lang),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 17, height: 1.25)),
                const SizedBox(height: 4),
                Text([f.place.of(lang), f.district.of(lang)].where((e) => e.isNotEmpty).join(', '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 12.5)),
                const SizedBox(height: 4),
                Text(s.range(f.start, f.end),
                    style: const TextStyle(color: TC.turmeric, fontSize: 12, fontWeight: FontWeight.w600)),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Horizontal rail of Theyyam portraits; each tilts slightly as it passes.
class _TheyyamRail extends StatelessWidget {
  final List<Theyyam> theyyams;
  const _TheyyamRail(this.theyyams);

  @override
  Widget build(BuildContext context) {
    final lang = AppScope.of(context).lang;
    return SizedBox(
      height: 214,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: theyyams.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, i) {
          final t = theyyams[i];
          final id = PhotoLibrary.instance.forTheyyamKey(t.key)!;
          return Pressable(
            onTap: () => TheyyamDetail.open(context, t),
            child: SizedBox(
              width: 132,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(22),
                  child: SizedBox(
                    width: 132,
                    height: 170,
                    child: ParallaxPhoto(image: PhotoLibrary.instance.image(id), extent: 0.35, alignment: const Alignment(0, -0.3)),
                  ),
                ),
                const SizedBox(height: 8),
                Text(t.name.of(lang),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
              ]),
            ),
          ).animate().fadeIn(delay: (60 * math.min(i, 6)).ms, duration: 400.ms).slideX(begin: 0.2, end: 0);
        },
      ),
    );
  }
}

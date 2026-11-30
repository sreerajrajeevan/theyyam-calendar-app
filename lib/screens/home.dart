import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../app_state.dart';
import '../art/fire.dart';
import '../art/patterns.dart';
import '../art/theyyam_art.dart';
import '../data/models.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'festival_detail.dart';
import 'search.dart';
import 'settings.dart';
import 'shell.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = app.s;
    final data = app.data;
    final today = app.today;
    final todays = data?.on(today) ?? const <Festival>[];
    final upcoming = (data?.upcoming(today) ?? const <Festival>[]).where((f) => !f.isOn(today)).toList();

    return Scaffold(
      body: RefreshIndicator(
        color: TC.red,
        onRefresh: app.refresh,
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
          slivers: [
            SliverToBoxAdapter(child: _Header()),
            SliverToBoxAdapter(child: _Hero(todayCount: todays.length)),
            SliverToBoxAdapter(child: _QuickActions()),
            if (todays.isNotEmpty) ...[
              SliverToBoxAdapter(child: SectionHeader(s.happeningToday)),
              SliverToBoxAdapter(child: _TodayCarousel(todays)),
            ],
            SliverToBoxAdapter(
              child: SectionHeader(s.upcoming, action: s.viewAll, onAction: () => Shell.goTo(context, 1)),
            ),
            if (data == null)
              const SliverToBoxAdapter(
                child: Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator(color: TC.red))),
              )
            else if (upcoming.isEmpty)
              SliverToBoxAdapter(child: EmptyState(title: s.noUpcoming))
            else
              SliverList.builder(
                itemCount: upcoming.length.clamp(0, 30),
                itemBuilder: (_, i) => FestivalCard(upcoming[i], index: i),
              ),
            const SliverToBoxAdapter(child: FooterKolam()),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = app.s;
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
        child: Column(children: [
          Row(children: [
            Container(
              width: 50,
              height: 50,
              decoration: const BoxDecoration(color: TC.maroon, shape: BoxShape.circle),
              child: const Center(child: TheyyamFace(size: 58, glow: false)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(s.appName, style: displayFont(app.lang, size: 25, color: TC.redDeep)),
            ),
            _SyncDot(),
            const SizedBox(width: 6),
            Pressable(
              onTap: () => SettingsScreen.open(context),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(color: TC.red, borderRadius: BorderRadius.circular(20)),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Text(app.lang.code.toUpperCase(),
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13)),
                  const Icon(Icons.expand_more_rounded, color: Colors.white, size: 18),
                ]),
              ),
            ),
          ]),
          const SizedBox(height: 14),
          Hero(
            tag: 'search-bar',
            child: Material(
              color: Colors.transparent,
              child: Pressable(
                scale: 0.98,
                onTap: () => SearchScreen.open(context),
                child: Container(
                  height: 50,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: TC.paper,
                    borderRadius: BorderRadius.circular(25),
                    border: Border.all(color: TC.line),
                  ),
                  child: Row(children: [
                    const Icon(Icons.search_rounded, color: TC.red),
                    const SizedBox(width: 10),
                    Expanded(child: Text(s.search, style: const TextStyle(color: TC.muted, fontSize: 14), overflow: TextOverflow.ellipsis)),
                  ]),
                ),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

class _SyncDot extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    switch (app.sync) {
      case SyncState.syncing:
        return const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: TC.red));
      case SyncState.offline:
        return Tooltip(message: app.s.offline, child: const Icon(Icons.cloud_off_rounded, color: TC.muted, size: 20));
      default:
        return const SizedBox.shrink();
    }
  }
}

class _Hero extends StatelessWidget {
  final int todayCount;
  const _Hero({required this.todayCount});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = app.s;
    final yd = app.data?.yearDay(app.today);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Pressable(
        scale: 0.98,
        onTap: () => Shell.goTo(context, 1),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(26),
          child: Container(
            height: 196,
            decoration: const BoxDecoration(gradient: TC.heroGradient),
            child: Stack(children: [
              const Positioned(left: 0, right: 0, bottom: 0, child: FireGlow(height: 196, flames: 0, embers: 18, showFlames: false)),
              Positioned(right: -36, top: -14, child: TheyyamFace(size: 230)),
              Positioned(
                left: 20,
                top: 22,
                right: 150,
                bottom: 18,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(s.season, style: displayFont(app.lang, size: 26, color: Colors.white)),
                  const SizedBox(height: 4),
                  Text(s.seasonMonths, style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 12)),
                  Container(width: 36, height: 3, margin: const EdgeInsets.symmetric(vertical: 10), color: TC.gold),
                  const Spacer(),
                  if (yd != null)
                    Text(
                      '${s.today}: ${yd.kollaDate} ${yd.kollaMonth.of(app.lang)} ${yd.kollaYear}'
                      '${yd.nakshatram.of(app.lang).isNotEmpty ? ' · ${yd.nakshatram.of(app.lang)}' : ''}',
                      maxLines: 2,
                      style: const TextStyle(color: TC.turmeric, fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(20)),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      const Icon(Icons.local_fire_department_rounded, color: TC.turmeric, size: 16),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(s.liveNow(todayCount),
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12.5)),
                      ),
                    ]),
                  ),
                ]),
              ),
            ]),
          ),
        ),
      ),
    ).animate().fadeIn(duration: 500.ms).slideY(begin: 0.06, end: 0, curve: Curves.easeOutCubic);
  }
}

class _QuickActions extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context).s;
    final items = [
      (Icons.calendar_month_rounded, s.calendar, () => Shell.goTo(context, 1)),
      (Icons.place_rounded, s.places, () => Shell.goTo(context, 2)),
      (Icons.theater_comedy_rounded, s.theyyams, () => Shell.goTo(context, 2)),
      (Icons.bookmark_rounded, s.saved, () => Shell.goTo(context, 3)),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 16, 12, 0),
      child: Row(children: [
        for (var i = 0; i < items.length; i++)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Pressable(
                onTap: items[i].$3,
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: TC.paper,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: TC.line),
                  ),
                  child: Column(children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(color: TC.red.withValues(alpha: 0.09), shape: BoxShape.circle),
                      child: Icon(items[i].$1, color: TC.red, size: 21),
                    ),
                    const SizedBox(height: 6),
                    Text(items[i].$2,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: TC.ink)),
                  ]),
                ),
              ),
            ).animate().fadeIn(delay: (120 + i * 70).ms, duration: 400.ms).scale(begin: const Offset(0.8, 0.8), curve: Curves.easeOutBack),
          ),
      ]),
    );
  }
}

class _TodayCarousel extends StatelessWidget {
  final List<Festival> festivals;
  const _TodayCarousel(this.festivals);

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final lang = app.lang;
    return SizedBox(
      height: 210,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        physics: const BouncingScrollPhysics(),
        itemCount: festivals.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, i) {
          final f = festivals[i];
          return Pressable(
            onTap: () => FestivalDetail.open(context, f),
            child: SizedBox(
              width: 260,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(22),
                child: Stack(fit: StackFit.expand, children: [
                  StageArt(seed: f.seed, faceSize: 200, animate: false, faceAlign: const Alignment(0.9, -0.6)),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.transparent, Color(0xE61C0305)],
                        stops: [0.25, 1],
                      ),
                    ),
                  ),
                  const Positioned(left: 0, right: 0, bottom: 0, child: KolamBorder(height: 8)),
                  Positioned(
                    left: 14,
                    right: 14,
                    bottom: 18,
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(color: TC.red, borderRadius: BorderRadius.circular(10)),
                        child: Text(app.s.ongoing,
                            style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w700)),
                      ),
                      const SizedBox(height: 6),
                      Text(f.kavuName.of(lang),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 15, height: 1.25)),
                      const SizedBox(height: 3),
                      Text(
                        [f.place.of(lang), f.district.of(lang)].where((e) => e.isNotEmpty).join(', '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 12),
                      ),
                    ]),
                  ),
                ]),
              ),
            ),
          ).animate().fadeIn(delay: (60 * i).ms).slideX(begin: 0.15, end: 0, curve: Curves.easeOutCubic);
        },
      ),
    );
  }
}

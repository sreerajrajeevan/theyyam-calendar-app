import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../app_state.dart';
import '../art/fire.dart';
import '../art/patterns.dart';
import '../art/theyyam_art.dart';
import '../data/models.dart';
import '../data/wiki.dart';
import '../services/actions.dart';
import '../theme.dart';
import '../widgets/common.dart';

class TheyyamDetail extends StatelessWidget {
  final Theyyam theyyam;
  const TheyyamDetail(this.theyyam, {super.key});

  static void open(BuildContext context, Theyyam t) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => TheyyamDetail(t)));

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = app.s;
    final lang = app.lang;
    final t = theyyam;
    final today = app.today;
    final upcoming = t.festivals.where((f) => !f.end.isBefore(today)).toList();
    final saved = app.isTheyyamSaved(t.key);

    return Scaffold(
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverAppBar(
            expandedHeight: 360,
            pinned: true,
            stretch: true,
            backgroundColor: TC.maroon,
            foregroundColor: Colors.white,
            actions: [
              IconButton(
                icon: Icon(saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded),
                onPressed: () async {
                  final now = await app.toggleTheyyam(t.key);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context)
                      ..hideCurrentSnackBar()
                      ..showSnackBar(SnackBar(content: Text(now ? s.savedToast : s.removedToast)));
                  }
                },
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              stretchModes: const [StretchMode.zoomBackground, StretchMode.blurBackground],
              background: Stack(fit: StackFit.expand, children: [
                Container(decoration: const BoxDecoration(gradient: TC.heroGradient)),
                FutureBuilder<String?>(
                  future: WikiPhotos.instance.photoFor(t.name.en),
                  builder: (_, snap) {
                    final art = Center(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 40),
                        child: TheyyamFace(size: 290, palette: TheyyamPalette.forSeed(t.seed)),
                      ),
                    );
                    if (snap.data == null) return art;
                    return FadeImage(snap.data!, fallback: art);
                  },
                ),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Colors.transparent, Color(0xCC1C0305)],
                      stops: [0.55, 1],
                    ),
                  ),
                ),
                const Positioned(left: 0, right: 0, bottom: 14, child: FireGlow(height: 110, flames: 0, embers: 22, showFlames: false)),
                Positioned(
                  left: 20,
                  right: 20,
                  bottom: 28,
                  child: Text(t.name.of(lang), style: displayFont(lang, size: 34, color: Colors.white))
                      .animate()
                      .fadeIn(duration: 500.ms)
                      .slideY(begin: 0.3, end: 0),
                ),
                const Positioned(left: 0, right: 0, bottom: 0, child: KolamBorder(height: 14)),
              ]),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Row(children: [
                Expanded(
                  child: Text(s.appearsIn(upcoming.length),
                      style: const TextStyle(fontWeight: FontWeight.w600, color: TC.muted)),
                ),
                if (t.name.en.isNotEmpty)
                  TextButton.icon(
                    onPressed: () => openUrl(wikiPageUrl(t.name.en)),
                    icon: const Icon(Icons.menu_book_rounded, size: 18),
                    label: Text(s.readOnWiki),
                    style: TextButton.styleFrom(foregroundColor: TC.red),
                  ),
              ]),
            ),
          ),
          SliverToBoxAdapter(child: SectionHeader(s.upcoming)),
          if (upcoming.isEmpty)
            SliverToBoxAdapter(child: EmptyState(title: s.noUpcoming, seed: t.seed))
          else
            SliverList.builder(
              itemCount: upcoming.length,
              itemBuilder: (_, i) => FestivalCard(upcoming[i], index: i),
            ),
          const SliverToBoxAdapter(child: FooterKolam()),
        ],
      ),
    );
  }
}

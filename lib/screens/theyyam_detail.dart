import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../app_state.dart';
import '../data/models.dart';
import '../data/wiki.dart';
import '../photos.dart';
import '../services/actions.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/depth_hero.dart';

class TheyyamDetail extends StatefulWidget {
  final Theyyam theyyam;
  const TheyyamDetail(this.theyyam, {super.key});

  static void open(BuildContext context, Theyyam t) => Navigator.of(context).push(PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 550),
        pageBuilder: (_, __, ___) => TheyyamDetail(t),
        transitionsBuilder: (_, a, __, child) => FadeTransition(opacity: a, child: child),
      ));

  @override
  State<TheyyamDetail> createState() => _TheyyamDetailState();
}

class _TheyyamDetailState extends State<TheyyamDetail> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = app.s;
    final lang = app.lang;
    final t = widget.theyyam;
    final today = app.today;
    final upcoming = t.festivals.where((f) => !f.end.isBefore(today)).toList();
    final saved = app.isTheyyamSaved(t.key);
    final id = PhotoLibrary.instance.forTheyyamKey(t.key);
    final h = MediaQuery.sizeOf(context).height * 0.72;

    final title = Align(
      alignment: Alignment.bottomLeft,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 30),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(t.name.of(lang), style: displayFont(lang, size: 40).copyWith(shadows: [const Shadow(blurRadius: 20, color: Colors.black)])),
          if (lang != Lang.ml && t.name.ml.isNotEmpty)
            Text(t.name.ml, style: displayFont(Lang.ml, size: 20, color: TC.gold)),
          const SizedBox(height: 8),
          CreditTag(id),
        ]),
      ),
    );

    return Scaffold(
      body: Stack(children: [
        CustomScrollView(
          controller: _scroll,
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: SizedBox(
                height: h,
                child: id != null
                    ? DepthHero(photoId: id, controller: _scroll, front: title, alignment: const Alignment(0, -0.2))
                    : Stack(fit: StackFit.expand, children: [
                        NameTile(name: t.name.of(lang), size: 300),
                        const DecoratedBox(decoration: BoxDecoration(gradient: TC.fadeDown)),
                        title,
                      ]),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 12, 0),
                child: Row(children: [
                  Expanded(
                    child: Text(s.appearsIn(upcoming.length), style: const TextStyle(fontWeight: FontWeight.w600, color: TC.muted)),
                  ),
                  if (t.name.en.isNotEmpty)
                    TextButton.icon(
                      onPressed: () => openUrl(wikiPageUrl(t.name.en)),
                      icon: const Icon(Icons.menu_book_rounded, size: 18),
                      label: Text(s.readOnWiki),
                      style: TextButton.styleFrom(foregroundColor: TC.gold),
                    ),
                ]),
              ).animate().fadeIn(delay: 200.ms),
            ),
            SliverToBoxAdapter(child: SectionHeader(s.upcoming)),
            if (upcoming.isEmpty)
              SliverToBoxAdapter(child: EmptyState(title: s.noUpcoming, seed: t.seed))
            else
              SliverList.builder(
                itemCount: upcoming.length,
                itemBuilder: (_, i) => FestivalCard(upcoming[i], index: i, compact: true),
              ),
            const SliverToBoxAdapter(child: FooterKolam()),
          ],
        ),
        Positioned(
          top: MediaQuery.paddingOf(context).top + 6,
          left: 8,
          right: 8,
          child: Row(children: [
            _Round(icon: Icons.arrow_back_rounded, onTap: () => Navigator.of(context).maybePop()),
            const Spacer(),
            _Round(
              icon: saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
              onTap: () async {
                final now = await app.toggleTheyyam(t.key);
                if (context.mounted) {
                  ScaffoldMessenger.of(context)
                    ..hideCurrentSnackBar()
                    ..showSnackBar(SnackBar(content: Text(now ? s.savedToast : s.removedToast)));
                }
              },
            ),
          ]),
        ),
      ]),
    );
  }
}

class _Round extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _Round({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(4),
        child: Pressable(
          onTap: onTap,
          child: Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.4),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
            ),
            child: Icon(icon, color: Colors.white, size: 21),
          ),
        ),
      );
}

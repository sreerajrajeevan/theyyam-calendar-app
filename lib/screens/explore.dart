import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../app_state.dart';
import '../data/models.dart';
import '../photos.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'festival_detail.dart';
import 'theyyam_detail.dart';

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  int _tab = 0;
  String? _district;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = app.s;
    final lang = app.lang;
    final tabs = [s.theyyams, s.kavus, s.places];

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
            child: Text(s.explore, style: displayFont(lang, size: 32)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 2, 20, 12),
            child: Text(s.discover, style: const TextStyle(color: TC.muted)),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              height: 46,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(color: TC.surface, borderRadius: BorderRadius.circular(23), border: Border.all(color: TC.line)),
              child: LayoutBuilder(builder: (context, c) {
                final w = c.maxWidth / tabs.length;
                return Stack(children: [
                  AnimatedPositioned(
                    duration: const Duration(milliseconds: 320),
                    curve: Curves.easeOutBack,
                    left: w * _tab,
                    top: 0,
                    bottom: 0,
                    width: w,
                    child: Container(decoration: BoxDecoration(color: TC.red, borderRadius: BorderRadius.circular(20))),
                  ),
                  Row(children: [
                    for (var i = 0; i < tabs.length; i++)
                      Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => setState(() => _tab = i),
                          child: Center(
                            child: Text(tabs[i],
                                maxLines: 1,
                                style: TextStyle(
                                    color: i == _tab ? Colors.white : TC.muted, fontWeight: FontWeight.w700, fontSize: 13.5)),
                          ),
                        ),
                      ),
                  ]),
                ]);
              }),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 280),
              child: KeyedSubtree(
                key: ValueKey(_tab),
                child: switch (_tab) {
                  0 => const _TheyyamGrid(),
                  1 => const _KavuList(),
                  _ => _PlacesList(district: _district, onDistrict: (d) => setState(() => _district = d)),
                },
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

/// Theyyams as a two-column wall of photographs that drift as you scroll.
class _TheyyamGrid extends StatelessWidget {
  const _TheyyamGrid();

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final lang = app.lang;
    final today = app.today;
    final lib = PhotoLibrary.instance;
    int up(Theyyam t) => t.festivals.where((f) => !f.end.isBefore(today)).length;
    final list = (app.data?.theyyams.values.toList() ?? <Theyyam>[])
      ..sort((a, b) {
        final pa = lib.forTheyyamKey(a.key) != null ? 0 : 1;
        final pb = lib.forTheyyamKey(b.key) != null ? 0 : 1;
        if (pa != pb) return pa.compareTo(pb);
        final c = up(b).compareTo(up(a));
        return c != 0 ? c : a.name.of(lang).compareTo(b.name.of(lang));
      });
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      physics: const BouncingScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 0.72,
      ),
      itemCount: list.length,
      itemBuilder: (context, i) {
        final t = list[i];
        final id = lib.forTheyyamKey(t.key);
        return Pressable(
          onTap: () => TheyyamDetail.open(context, t),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: Stack(fit: StackFit.expand, children: [
              if (id != null)
                ParallaxPhoto(image: lib.image(id), extent: 0.3, alignment: const Alignment(0, -0.3))
              else
                NameTile(name: t.name.of(lang), size: 180),
              const DecoratedBox(decoration: BoxDecoration(gradient: TC.fadeDown)),
              if (app.isTheyyamSaved(t.key))
                const Positioned(top: 10, right: 10, child: Icon(Icons.bookmark_rounded, color: TC.gold, size: 20)),
              Positioned(
                left: 12,
                right: 12,
                bottom: 12,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(t.name.of(lang),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15, height: 1.2)),
                  const SizedBox(height: 2),
                  Text(app.s.festivalsCount(up(t)),
                      style: const TextStyle(color: TC.turmeric, fontSize: 11.5, fontWeight: FontWeight.w600)),
                ]),
              ),
            ]),
          ),
        ).animate().fadeIn(delay: (40 * (i % 10)).ms, duration: 400.ms).scale(begin: const Offset(0.92, 0.92), curve: Curves.easeOutCubic);
      },
    );
  }
}

class _KavuList extends StatelessWidget {
  const _KavuList();

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final lang = app.lang;
    final s = app.s;
    final byKavu = <String, List<Festival>>{};
    for (final f in app.data?.festivals ?? const <Festival>[]) {
      byKavu.putIfAbsent(f.kavuId.isEmpty ? f.id : f.kavuId, () => []).add(f);
    }
    final kavus = byKavu.values.toList()..sort((a, b) => a.first.kavuName.of(lang).compareTo(b.first.kavuName.of(lang)));
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(0, 6, 0, 24),
      physics: const BouncingScrollPhysics(),
      itemCount: kavus.length,
      itemBuilder: (context, i) {
        final f = kavus[i].first;
        return _Row(
          index: i,
          leading: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: SizedBox.square(dimension: 68, child: FestivalPhoto(f, extent: 0.2)),
          ),
          title: f.kavuName.of(lang),
          subtitle: '${[f.place.of(lang), f.district.of(lang)].where((e) => e.isNotEmpty).join(', ')}\n${s.range(f.start, f.end)}',
          onTap: () => FestivalDetail.open(context, f),
        );
      },
    );
  }
}

class _PlacesList extends StatelessWidget {
  final String? district;
  final ValueChanged<String?> onDistrict;
  const _PlacesList({required this.district, required this.onDistrict});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = app.s;
    final lang = app.lang;
    final all = app.data?.upcoming(app.today) ?? const <Festival>[];
    final counts = <String, int>{};
    final labels = <String, String>{};
    for (final f in all) {
      final k = f.district.en.isNotEmpty ? f.district.en : f.district.ml;
      if (k.isEmpty) continue;
      counts[k] = (counts[k] ?? 0) + 1;
      labels[k] = f.district.of(lang);
    }
    final districts = counts.keys.toList()..sort((a, b) => counts[b]!.compareTo(counts[a]!));
    final shown = district == null
        ? all
        : all.where((f) => (f.district.en.isNotEmpty ? f.district.en : f.district.ml) == district).toList();

    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        SliverToBoxAdapter(
          child: SizedBox(
            height: 112,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              children: [
                _DistrictTile(label: s.allDistricts, count: all.length, selected: district == null, onTap: () => onDistrict(null), index: 0),
                for (var i = 0; i < districts.length; i++)
                  _DistrictTile(
                    label: labels[districts[i]]!,
                    count: counts[districts[i]]!,
                    selected: district == districts[i],
                    onTap: () => onDistrict(districts[i]),
                    index: i + 1,
                  ),
              ],
            ),
          ),
        ),
        SliverList.builder(
          itemCount: shown.length,
          itemBuilder: (_, i) => FestivalCard(shown[i], index: i, compact: true, key: ValueKey('${district}_${shown[i].id}')),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 24)),
      ],
    );
  }
}

class _DistrictTile extends StatelessWidget {
  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;
  final int index;
  const _DistrictTile({required this.label, required this.count, required this.selected, required this.onTap, required this.index});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 10),
      child: Pressable(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 260),
          width: 118,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            gradient: selected ? TC.heroGradient : null,
            color: selected ? null : TC.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: selected ? Colors.transparent : TC.line),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(Icons.place_rounded, color: selected ? TC.turmeric : TC.gold),
            const Spacer(),
            Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, color: TC.text)),
            Text('$count', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: selected ? TC.turmeric : TC.red)),
          ]),
        ),
      ),
    ).animate().fadeIn(delay: (50 * index).ms).slideX(begin: 0.2, end: 0);
  }
}

class _Row extends StatelessWidget {
  final Widget leading;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final int index;
  const _Row({required this.leading, required this.title, required this.subtitle, required this.onTap, required this.index});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
      child: Pressable(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: TC.surface, borderRadius: BorderRadius.circular(20), border: Border.all(color: TC.line)),
          child: Row(children: [
            leading,
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title,
                    maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: TC.text)),
                const SizedBox(height: 2),
                Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: TC.muted)),
              ]),
            ),
            const Icon(Icons.chevron_right_rounded, color: TC.gold),
          ]),
        ),
      ),
    ).animate().fadeIn(delay: (30 * (index % 12)).ms, duration: 300.ms).slideX(begin: 0.06, end: 0);
  }
}

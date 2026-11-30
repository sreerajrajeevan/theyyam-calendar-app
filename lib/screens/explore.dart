import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../app_state.dart';
import '../data/models.dart';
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
            child: Text(s.explore, style: displayFont(lang, size: 30)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            child: Text(s.discover, style: const TextStyle(color: TC.muted)),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              height: 46,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(color: TC.sand, borderRadius: BorderRadius.circular(23)),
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
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(colors: [TC.redBright, TC.redDeep]),
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                  ),
                  Row(children: [
                    for (var i = 0; i < tabs.length; i++)
                      Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => setState(() => _tab = i),
                          child: Center(
                            child: AnimatedDefaultTextStyle(
                              duration: const Duration(milliseconds: 200),
                              style: TextStyle(
                                color: i == _tab ? Colors.white : TC.ink,
                                fontWeight: FontWeight.w700,
                                fontSize: 13.5,
                                fontFamily: DefaultTextStyle.of(context).style.fontFamily,
                              ),
                              child: Text(tabs[i], maxLines: 1),
                            ),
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
                  0 => _TheyyamList(),
                  1 => _KavuList(),
                  _ => _PlacesList(
                      district: _district,
                      onDistrict: (d) => setState(() => _district = d),
                    ),
                },
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

class _TheyyamList extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final lang = app.lang;
    final today = app.today;
    final list = (app.data?.theyyams.values.toList() ?? <Theyyam>[])
      ..sort((a, b) {
        final ca = a.festivals.where((f) => !f.end.isBefore(today)).length;
        final cb = b.festivals.where((f) => !f.end.isBefore(today)).length;
        return cb != ca ? cb.compareTo(ca) : a.name.of(lang).compareTo(b.name.of(lang));
      });
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(0, 6, 0, 24),
      physics: const BouncingScrollPhysics(),
      itemCount: list.length,
      itemBuilder: (context, i) {
        final t = list[i];
        final upcoming = t.festivals.where((f) => !f.end.isBefore(today)).length;
        return _Row(
          index: i,
          leading: TheyyamAvatar(englishName: t.name.en, seed: t.seed, size: 64),
          title: t.name.of(lang),
          subtitle: app.s.festivalsCount(upcoming),
          trailing: app.isTheyyamSaved(t.key) ? const Icon(Icons.bookmark_rounded, color: TC.red, size: 18) : null,
          onTap: () => TheyyamDetail.open(context, t),
        );
      },
    );
  }
}

class _KavuList extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final lang = app.lang;
    final s = app.s;
    final byKavu = <String, List<Festival>>{};
    for (final f in app.data?.festivals ?? const <Festival>[]) {
      byKavu.putIfAbsent(f.kavuId.isEmpty ? f.id : f.kavuId, () => []).add(f);
    }
    final kavus = byKavu.values.toList()
      ..sort((a, b) => a.first.kavuName.of(lang).compareTo(b.first.kavuName.of(lang)));
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(0, 6, 0, 24),
      physics: const BouncingScrollPhysics(),
      itemCount: kavus.length,
      itemBuilder: (context, i) {
        final fs = kavus[i];
        final f = fs.first;
        return _Row(
          index: i,
          leading: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: SizedBox.square(dimension: 64, child: StageArt(seed: f.seed, faceSize: 80, animate: false)),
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
          itemBuilder: (_, i) => FestivalCard(shown[i], index: i, key: ValueKey('${district}_${shown[i].id}')),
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
            color: selected ? null : TC.paper,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: selected ? Colors.transparent : TC.line),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(Icons.place_rounded, color: selected ? TC.turmeric : TC.red),
            const Spacer(),
            Text(label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontWeight: FontWeight.w700, color: selected ? Colors.white : TC.ink)),
            Text('$count',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: selected ? TC.turmeric : TC.red)),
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
  final Widget? trailing;
  final VoidCallback onTap;
  final int index;
  const _Row({required this.leading, required this.title, required this.subtitle, required this.onTap, required this.index, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
      child: Pressable(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: TC.paper,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: TC.line),
          ),
          child: Row(children: [
            leading,
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: TC.redDeep)),
                const SizedBox(height: 2),
                Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: TC.muted)),
              ]),
            ),
            if (trailing != null) trailing!,
            const Icon(Icons.chevron_right_rounded, color: TC.red),
          ]),
        ),
      ),
    ).animate().fadeIn(delay: (30 * (index % 12)).ms, duration: 300.ms).slideX(begin: 0.06, end: 0);
  }
}

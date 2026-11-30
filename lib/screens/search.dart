import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../app_state.dart';
import '../data/models.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'theyyam_detail.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  static void open(BuildContext context) => Navigator.of(context).push(PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 350),
        pageBuilder: (_, __, ___) => const SearchScreen(),
        transitionsBuilder: (_, a, __, child) => FadeTransition(opacity: a, child: child),
      ));

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _ctrl = TextEditingController();
  String _q = '';

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = app.s;
    final lang = app.lang;
    final data = app.data;
    final q = normKey(_q);
    final today = app.today;

    final theyyams = q.isEmpty || data == null
        ? <Theyyam>[]
        : data.theyyams.values.where((t) => normKey(t.name.all).contains(q)).take(12).toList();
    final festivals = q.isEmpty || data == null
        ? <Festival>[]
        : (data.festivals.where((f) => f.searchText.contains(q)).toList()
          ..sort((a, b) {
            final pa = a.end.isBefore(today) ? 1 : 0;
            final pb = b.end.isBefore(today) ? 1 : 0;
            return pa != pb ? pa.compareTo(pb) : a.start.compareTo(b.start);
          }));

    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 8, 16, 8),
            child: Row(children: [
              IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.arrow_back_rounded)),
              Expanded(
                child: Hero(
                  tag: 'search-bar',
                  child: Material(
                    color: Colors.transparent,
                    child: Container(
                      height: 50,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        color: TC.surface,
                        borderRadius: BorderRadius.circular(25),
                        border: Border.all(color: TC.gold.withValues(alpha: 0.6), width: 1.2),
                      ),
                      child: Row(children: [
                        const Icon(Icons.search_rounded, color: TC.gold),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: _ctrl,
                            autofocus: true,
                            onChanged: (v) => setState(() => _q = v),
                            decoration: InputDecoration(hintText: s.search, border: InputBorder.none, isDense: true),
                          ),
                        ),
                        if (_q.isNotEmpty)
                          GestureDetector(
                            onTap: () => setState(() {
                              _ctrl.clear();
                              _q = '';
                            }),
                            child: const Icon(Icons.close_rounded, color: TC.muted),
                          ),
                      ]),
                    ),
                  ),
                ),
              ),
            ]),
          ),
          Expanded(
            child: q.isEmpty
                ? Center(child: EmptyState(title: s.searchPrompt, seed: 1))
                : (theyyams.isEmpty && festivals.isEmpty)
                    ? Center(child: EmptyState(title: s.noResults, seed: 3))
                    : ListView(
                        physics: const BouncingScrollPhysics(),
                        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                        children: [
                          if (theyyams.isNotEmpty)
                            SizedBox(
                              height: 120,
                              child: ListView.separated(
                                scrollDirection: Axis.horizontal,
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                                itemCount: theyyams.length,
                                separatorBuilder: (_, __) => const SizedBox(width: 12),
                                itemBuilder: (context, i) {
                                  final t = theyyams[i];
                                  return Pressable(
                                    onTap: () => TheyyamDetail.open(context, t),
                                    child: SizedBox(
                                      width: 80,
                                      child: Column(children: [
                                        TheyyamAvatar(theyyamKey: t.key, name: t.name.of(lang), size: 70),
                                        const SizedBox(height: 4),
                                        Text(t.name.of(lang),
                                            maxLines: 2,
                                            textAlign: TextAlign.center,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600)),
                                      ]),
                                    ),
                                  ).animate().fadeIn(delay: (40 * i).ms).scale(begin: const Offset(0.85, 0.85));
                                },
                              ),
                            ),
                          if (festivals.isNotEmpty) SectionHeader(s.festivalsCount(festivals.length)),
                          for (var i = 0; i < festivals.length; i++)
                            FestivalCard(festivals[i], index: i, compact: true, key: ValueKey('$q${festivals[i].id}')),
                          const SizedBox(height: 24),
                        ],
                      ),
          ),
        ]),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../app_state.dart';
import '../data/models.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'theyyam_detail.dart';

class SavedScreen extends StatefulWidget {
  const SavedScreen({super.key});

  @override
  State<SavedScreen> createState() => _SavedScreenState();
}

class _SavedScreenState extends State<SavedScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = app.s;
    final lang = app.lang;
    final data = app.data;
    final festivals = (data?.festivals ?? const <Festival>[]).where(app.isSaved).toList();
    final theyyams = app.savedTheyyams.map((k) => data?.theyyams[k]).whereType<Theyyam>().toList();

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
            child: Text(s.saved, style: displayFont(lang, size: 30)),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(children: [
              for (final (i, label) in [(0, '${s.festivals} · ${festivals.length}'), (1, '${s.theyyams} · ${theyyams.length}')])
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Pressable(
                    onTap: () => setState(() => _tab = i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                      decoration: BoxDecoration(
                        color: _tab == i ? TC.red : TC.surface,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: _tab == i ? TC.red : TC.line),
                      ),
                      child: Text(label,
                          style: TextStyle(color: _tab == i ? Colors.white : TC.text, fontWeight: FontWeight.w700)),
                    ),
                  ),
                ),
            ]),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 260),
              child: KeyedSubtree(
                key: ValueKey(_tab),
                child: _tab == 0
                    ? (festivals.isEmpty
                        ? Center(child: EmptyState(title: s.nothingSaved, hint: s.nothingSavedHint))
                        : ListView.builder(
                            padding: const EdgeInsets.only(bottom: 24),
                            physics: const BouncingScrollPhysics(),
                            itemCount: festivals.length,
                            itemBuilder: (_, i) => FestivalCard(festivals[i], index: i, compact: true),
                          ))
                    : (theyyams.isEmpty
                        ? Center(child: EmptyState(title: s.nothingSaved, hint: s.nothingSavedHint, seed: 3))
                        : GridView.builder(
                            padding: const EdgeInsets.all(16),
                            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 3,
                              mainAxisSpacing: 14,
                              crossAxisSpacing: 12,
                              childAspectRatio: 0.72,
                            ),
                            itemCount: theyyams.length,
                            itemBuilder: (context, i) {
                              final t = theyyams[i];
                              return Pressable(
                                onTap: () => TheyyamDetail.open(context, t),
                                child: Column(children: [
                                  TheyyamAvatar(theyyamKey: t.key, name: t.name.of(lang), size: 96),
                                  const SizedBox(height: 6),
                                  Text(t.name.of(lang),
                                      maxLines: 2,
                                      textAlign: TextAlign.center,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5)),
                                ]),
                              ).animate().fadeIn(delay: (40 * i).ms).scale(begin: const Offset(0.85, 0.85));
                            },
                          )),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

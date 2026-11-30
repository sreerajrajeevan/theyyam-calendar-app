import 'package:flutter/material.dart';

import '../app_state.dart';
import '../theme.dart';
import 'calendar.dart';
import 'explore.dart';
import 'home.dart';
import 'saved.dart';

/// Bottom-navigation shell. Tabs keep their state; switching cross-fades.
class Shell extends StatefulWidget {
  const Shell({super.key});

  static void goTo(BuildContext context, int index) =>
      context.findAncestorStateOfType<_ShellState>()?._select(index);

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _index = 0;
  final _visited = <int>{0};

  void _select(int i) => setState(() {
        _index = i;
        _visited.add(i);
      });

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = app.s;
    final pages = <Widget>[
      const HomeScreen(),
      const CalendarScreen(),
      const ExploreScreen(),
      const SavedScreen(),
    ];
    return PopScope(
      canPop: _index == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _select(0);
      },
      child: Scaffold(
        body: Stack(children: [
          for (var i = 0; i < pages.length; i++)
            IgnorePointer(
              ignoring: i != _index,
              child: AnimatedOpacity(
                opacity: i == _index ? 1 : 0,
                duration: const Duration(milliseconds: 260),
                child: HeroMode(
                  enabled: i == _index,
                  child: TickerMode(
                    enabled: i == _index,
                    child: _visited.contains(i) ? pages[i] : const SizedBox.shrink(),
                  ),
                ),
              ),
            ),
        ]),
        bottomNavigationBar: _NavBar(
          index: _index,
          onTap: _select,
          items: [
            (Icons.home_outlined, Icons.home_rounded, s.home),
            (Icons.calendar_month_outlined, Icons.calendar_month_rounded, s.calendar),
            (Icons.explore_outlined, Icons.explore_rounded, s.explore),
            (Icons.bookmark_border_rounded, Icons.bookmark_rounded, s.saved),
          ],
        ),
      ),
    );
  }
}

class _NavBar extends StatelessWidget {
  final int index;
  final ValueChanged<int> onTap;
  final List<(IconData, IconData, String)> items;
  const _NavBar({required this.index, required this.onTap, required this.items});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: TC.paper,
        boxShadow: [BoxShadow(color: TC.redDeep.withValues(alpha: 0.10), blurRadius: 20, offset: const Offset(0, -4))],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 68,
          child: LayoutBuilder(builder: (context, c) {
            final w = c.maxWidth / items.length;
            return Stack(children: [
              AnimatedPositioned(
                duration: const Duration(milliseconds: 380),
                curve: Curves.easeOutBack,
                left: w * index + w / 2 - 26,
                top: 8,
                child: Container(
                  width: 52,
                  height: 32,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [TC.redBright, TC.redDeep]),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [BoxShadow(color: TC.red.withValues(alpha: 0.35), blurRadius: 10, offset: const Offset(0, 4))],
                  ),
                ),
              ),
              Row(children: [
                for (var i = 0; i < items.length; i++)
                  Expanded(
                    child: InkWell(
                      onTap: () => onTap(i),
                      child: Column(mainAxisAlignment: MainAxisAlignment.start, children: [
                        const SizedBox(height: 12),
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 220),
                          transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
                          child: Icon(
                            i == index ? items[i].$2 : items[i].$1,
                            key: ValueKey(i == index),
                            size: 23,
                            color: i == index ? Colors.white : TC.muted,
                          ),
                        ),
                        const SizedBox(height: 9),
                        AnimatedDefaultTextStyle(
                          duration: const Duration(milliseconds: 220),
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: i == index ? FontWeight.w700 : FontWeight.w500,
                            color: i == index ? TC.red : TC.muted,
                          ),
                          child: Text(items[i].$3, maxLines: 1, overflow: TextOverflow.ellipsis),
                        ),
                      ]),
                    ),
                  ),
              ]),
            ]);
          }),
        ),
      ),
    );
  }
}

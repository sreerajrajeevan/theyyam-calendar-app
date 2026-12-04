import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../app_state.dart';
import '../art/patterns.dart';
import '../data/models.dart';
import '../data/repository.dart';
import '../theme.dart';
import '../widgets/common.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  late DateTime _month;
  late DateTime _selected;
  int _dir = 1;
  bool _init = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_init) {
      final today = AppScope.read(context).today;
      _month = DateTime(today.year, today.month);
      _selected = today;
      _init = true;
    }
  }

  void _shift(int delta) {
    final today = AppScope.read(context).today;
    // No going back before the current month: past festivals are not shown.
    if (delta < 0 && !_month.isAfter(DateTime(today.year, today.month))) return;
    setState(() {
      _dir = delta;
      _month = DateTime(_month.year, _month.month + delta);
    });
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = app.s;
    final lang = app.lang;
    final data = app.data;
    // Festivals that begin on the chosen day first, then the ones continuing from earlier days.
    final dayList = [...?data?.on(_selected)]
      ..sort((a, b) {
        final sa = DateUtils.isSameDay(a.start, _selected), sb = DateUtils.isSameDay(b.start, _selected);
        if (sa != sb) return sa ? -1 : 1;
        return b.start.compareTo(a.start);
      });
    final yd = data?.yearDay(_selected);

    // Malayalam months spanning this Gregorian month.
    final mlMonths = <String>[];
    if (data != null) {
      for (final d in [1, 15, DateUtils.getDaysInMonth(_month.year, _month.month)]) {
        final y = data.yearDay(DateTime(_month.year, _month.month, d));
        final m = y?.kollaMonth.of(lang) ?? '';
        if (m.isNotEmpty && !mlMonths.contains(m)) mlMonths.add(m);
      }
    }

    return Scaffold(
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(s.festivalCalendar,
                      style: displayFont(lang, size: 30, color: TC.ink)),
                  Text(s.browseByDate, style: const TextStyle(color: TC.muted)),
                ]),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Container(
                height: 56,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [TC.redBright, TC.redDeep]),
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: [BoxShadow(color: TC.red.withValues(alpha: 0.3), blurRadius: 14, offset: const Offset(0, 6))],
                ),
                child: Row(children: [
                  IconButton(
                      onPressed: _month.isAfter(DateTime(app.today.year, app.today.month)) ? () => _shift(-1) : null,
                      icon: Icon(Icons.chevron_left_rounded,
                          color: _month.isAfter(DateTime(app.today.year, app.today.month)) ? Colors.white : Colors.white24, size: 28)),
                  Expanded(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 250),
                      child: Column(
                        key: ValueKey(_month),
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text('${s.months[_month.month - 1]} ${_month.year}',
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 17)),
                          if (mlMonths.isNotEmpty)
                            Text(mlMonths.join(' – '),
                                style: const TextStyle(color: TC.turmeric, fontSize: 11.5, fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                  ),
                  IconButton(onPressed: () => _shift(1), icon: const Icon(Icons.chevron_right_rounded, color: Colors.white, size: 28)),
                ]),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: GestureDetector(
              onHorizontalDragEnd: (d) {
                final v = d.primaryVelocity ?? 0;
                if (v < -200) _shift(1);
                if (v > 200) _shift(-1);
              },
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 320),
                transitionBuilder: (child, a) {
                  final inFromRight = child.key == ValueKey(_month);
                  final begin = Offset((inFromRight ? 0.25 : -0.25) * _dir, 0);
                  return FadeTransition(
                    opacity: a,
                    child: SlideTransition(position: Tween(begin: begin, end: Offset.zero).animate(a), child: child),
                  );
                },
                child: _MonthGrid(
                  key: ValueKey(_month),
                  month: _month,
                  selected: _selected,
                  onSelect: (d) => setState(() => _selected = d),
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 4),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${s.festivalsOn} ${s.date(_selected)}', style: displayFont(lang, size: 20)),
                if (yd != null && yd.kollaDate.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      [
                        '${yd.kollaMonth.of(lang)} ${yd.kollaDate}, ${yd.kollaYear}',
                        if (yd.nakshatram.of(lang).isNotEmpty) yd.nakshatram.of(lang),
                        if (yd.thithi.of(lang).isNotEmpty) yd.thithi.of(lang),
                      ].join(' · '),
                      style: const TextStyle(color: TC.muted, fontSize: 12.5),
                    ),
                  ),
              ]),
            ),
          ),
          if (dayList.isEmpty)
            SliverToBoxAdapter(child: EmptyState(title: s.noFestivalsDay, seed: _selected.day))
          else
            SliverList.builder(
              itemCount: dayList.length,
              itemBuilder: (_, i) => FestivalCard(dayList[i], index: i, compact: true, day: _selected, key: ValueKey('${_selected}_${dayList[i].id}')),
            ),
          const SliverToBoxAdapter(child: Padding(padding: EdgeInsets.only(top: 24), child: KolamBorder(height: 16))),
        ],
      ),
    );
  }
}

class _MonthGrid extends StatelessWidget {
  final DateTime month;
  final DateTime selected;
  final ValueChanged<DateTime> onSelect;
  const _MonthGrid({super.key, required this.month, required this.selected, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = app.s;
    final data = app.data;
    final today = app.today;
    final first = DateTime(month.year, month.month, 1);
    final lead = first.weekday % 7; // Sunday first
    final days = DateUtils.getDaysInMonth(month.year, month.month);
    final cells = lead + days;
    final rows = (cells / 7).ceil();

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 0),
      child: Container(
        padding: const EdgeInsets.fromLTRB(6, 10, 6, 8),
        decoration: BoxDecoration(
          color: TC.paper,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: TC.line),
        ),
        child: Column(children: [
          Row(children: [
            for (var i = 0; i < 7; i++)
              Expanded(
                child: Center(
                  child: Text(s.weekdaysShort[i],
                      style: TextStyle(
                          fontSize: 11.5, fontWeight: FontWeight.w700, color: i == 0 ? TC.red : TC.muted)),
                ),
              ),
          ]),
          const SizedBox(height: 6),
          for (var r = 0; r < rows; r++)
            Row(children: [
              for (var c = 0; c < 7; c++)
                Expanded(child: _cell(context, r * 7 + c - lead + 1, days, data, today, c == 0)),
            ]),
        ]),
      ),
    );
  }

  Widget _cell(BuildContext context, int day, int days, CalendarData? data, DateTime today, bool sunday) {
    if (day < 1 || day > days) return const SizedBox(height: 54);
    final d = DateTime(month.year, month.month, day);
    final count = data?.on(d).length ?? 0;
    final yd = data?.yearDay(d);
    final isSel = DateUtils.isSameDay(d, selected);
    final isToday = DateUtils.isSameDay(d, today);
    if (d.isBefore(today)) {
      // Past day: shown for orientation only, no festivals, not selectable.
      return SizedBox(
        height: 58,
        child: Center(
          child: Text('$day', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: TC.muted.withValues(alpha: 0.35))),
        ),
      );
    }
    return Pressable(
      onTap: () => onSelect(d),
      scale: 0.88,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
        height: 54,
        margin: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          gradient: isSel ? const LinearGradient(colors: [TC.redBright, TC.redDeep], begin: Alignment.topLeft, end: Alignment.bottomRight) : null,
          borderRadius: BorderRadius.circular(14),
          border: isToday && !isSel ? Border.all(color: TC.red, width: 1.5) : null,
          boxShadow: isSel ? [BoxShadow(color: TC.red.withValues(alpha: 0.35), blurRadius: 10, offset: const Offset(0, 4))] : null,
        ),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Text('$day',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: isSel ? Colors.white : (sunday ? TC.red : TC.ink),
              )),
          if (yd != null && yd.kollaDate.isNotEmpty)
            Text(yd.kollaDate,
                style: TextStyle(fontSize: 9, color: isSel ? TC.turmeric : TC.muted, fontWeight: FontWeight.w600)),
          const SizedBox(height: 2),
          if (count > 0)
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              for (var i = 0; i < count.clamp(0, 3); i++)
                Container(
                  width: 5,
                  height: 5,
                  margin: const EdgeInsets.symmetric(horizontal: 1),
                  decoration: BoxDecoration(color: isSel ? Colors.white : TC.red, shape: BoxShape.circle),
                ),
              if (count > 3)
                Text('+', style: TextStyle(fontSize: 8, height: 0.8, color: isSel ? Colors.white : TC.red, fontWeight: FontWeight.w900)),
            ])
          else
            const SizedBox(height: 5),
        ]),
      ),
    ).animate().fadeIn(delay: (day * 8).ms, duration: 220.ms);
  }
}

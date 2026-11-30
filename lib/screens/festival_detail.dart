import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../app_state.dart';
import '../data/models.dart';
import '../data/schedule.dart';
import '../i18n.dart';
import '../photos.dart';
import '../services/actions.dart';
import '../services/notifications.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/depth_hero.dart';
import 'theyyam_detail.dart';

class FestivalDetail extends StatefulWidget {
  final Festival festival;
  const FestivalDetail(this.festival, {super.key});

  static void open(BuildContext context, Festival f) {
    Navigator.of(context).push(PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 600),
      reverseTransitionDuration: const Duration(milliseconds: 420),
      pageBuilder: (_, __, ___) => FestivalDetail(f),
      transitionsBuilder: (_, a, __, child) => FadeTransition(
        opacity: CurvedAnimation(parent: a, curve: const Interval(0, 0.7)),
        child: child,
      ),
    ));
  }

  @override
  State<FestivalDetail> createState() => _FestivalDetailState();
}

class _FestivalDetailState extends State<FestivalDetail> {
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
    final f = widget.festival;
    final saved = app.isSaved(f);
    final sched = f.schedule(lang);
    final yd = app.data?.yearDay(f.start);
    final hasReminder = app.remindersFor(f).isNotEmpty;
    final photoId = PhotoLibrary.instance.forFestival(f);
    final poster = f.image.of(lang);
    final h = MediaQuery.sizeOf(context).height * 0.62;

    return Scaffold(
      body: Stack(children: [
        CustomScrollView(
          controller: _scroll,
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: SizedBox(
                height: h,
                child: Hero(
                  tag: 'art-${f.id}',
                  child: photoId == null
                      ? const ColoredBox(color: TC.surface2)
                      : DepthHero(
                          photoId: photoId,
                          controller: _scroll,
                          embers: 0.8,
                          front: Align(
                            alignment: Alignment.bottomLeft,
                            child: Padding(padding: const EdgeInsets.fromLTRB(20, 0, 20, 12), child: CreditTag(photoId)),
                          ),
                        ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Transform.translate(
                offset: const Offset(0, -36),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Text(f.kavuName.of(lang), style: displayFont(lang, size: 28)),
                  ).animate().fadeIn(duration: 500.ms).slideY(begin: 0.3, end: 0, curve: Curves.easeOutCubic),
                  const SizedBox(height: 10),
                  _InfoRow(Icons.place_rounded, [f.place.of(lang), f.district.of(lang)].where((e) => e.isNotEmpty).join(', '), delay: 80),
                  _InfoRow(Icons.event_rounded, s.range(f.start, f.end), delay: 140, sub: [
                    if (f.kollavarsham.of(lang).isNotEmpty) '${f.kollavarsham.of(lang)} (${s.malayalamDate})',
                    if (yd != null && yd.nakshatram.of(lang).isNotEmpty) '${s.nakshatram}: ${yd.nakshatram.of(lang)}',
                  ].join('\n')),
                  if (f.contact.isNotEmpty)
                    _InfoRow(Icons.call_rounded, f.contact, delay: 180, onTap: () => openUrl('tel:${f.contact.replaceAll(' ', '')}')),
                  const SizedBox(height: 16),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(children: [
                      Expanded(
                        child: _ActionButton(icon: Icons.near_me_rounded, label: s.getDirections, filled: true, onTap: () => openDirections(f)),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _ActionButton(
                          icon: hasReminder ? Icons.notifications_active_rounded : Icons.notifications_none_rounded,
                          label: hasReminder ? s.reminderOn : s.remindMe,
                          filled: false,
                          onTap: () => ReminderSheet.show(context, f),
                        ),
                      ),
                    ]),
                  ).animate().fadeIn(delay: 220.ms).slideY(begin: 0.3, end: 0),
                  if (f.announcement.of(lang).isNotEmpty) _Callout(icon: Icons.campaign_rounded, text: f.announcement.of(lang)),
                  if (f.theyyams.isNotEmpty) ...[
                    SectionHeader(s.theyyamsAt),
                    _TheyyamStrip(f),
                  ],
                  if (sched != null && sched.days.isNotEmpty) ...[
                    SectionHeader(s.schedule),
                    _ScheduleView(festival: f, schedule: sched),
                  ],
                  if (f.notice.of(lang).isNotEmpty) ...[
                    SectionHeader(s.notice),
                    _Callout(icon: Icons.info_rounded, text: f.notice.of(lang)),
                  ],
                  if (poster.startsWith('http')) ...[
                    SectionHeader(s.notice),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: FadeImage(poster, fit: BoxFit.fitWidth, fallback: const SizedBox(height: 0)),
                      ),
                    ),
                  ],
                  if (sched != null && sched.plain.isNotEmpty) ...[
                    SectionHeader(s.about),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Text(sched.plain, style: const TextStyle(fontSize: 14.5, height: 1.6, color: TC.text)),
                    ),
                  ],
                  const SizedBox(height: 14),
                  Center(
                    child: TextButton.icon(
                      onPressed: () => openUrl(app.data!.kavuLink(f, lang)),
                      icon: const Icon(Icons.open_in_new_rounded, size: 18),
                      label: Text(s.kavuPage),
                      style: TextButton.styleFrom(foregroundColor: TC.gold),
                    ),
                  ),
                  const FooterKolam(),
                  SizedBox(height: MediaQuery.paddingOf(context).bottom),
                ]),
              ),
            ),
          ],
        ),
        // Floating controls.
        Positioned(
          top: MediaQuery.paddingOf(context).top + 6,
          left: 8,
          right: 8,
          child: Row(children: [
            _RoundIcon(icon: Icons.arrow_back_rounded, onTap: () => Navigator.of(context).maybePop()),
            const Spacer(),
            _RoundIcon(icon: Icons.share_rounded, onTap: () => shareFestival(context, f)),
            _RoundIcon(
              icon: saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
              onTap: () async {
                final now = await app.toggleSaved(f);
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

class _RoundIcon extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _RoundIcon({required this.icon, required this.onTap});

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
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
              child: Icon(icon, key: ValueKey(icon), color: Colors.white, size: 21),
            ),
          ),
        ),
      );
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String text;
  final String sub;
  final int delay;
  final VoidCallback? onTap;
  const _InfoRow(this.icon, this.text, {this.sub = '', this.delay = 0, this.onTap});

  @override
  Widget build(BuildContext context) {
    if (text.isEmpty) return const SizedBox.shrink();
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(color: TC.surface2, borderRadius: BorderRadius.circular(11), border: Border.all(color: TC.line)),
            child: Icon(icon, color: TC.gold, size: 19),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const SizedBox(height: 7),
              Text(text, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: TC.text)),
              if (sub.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(sub, style: const TextStyle(fontSize: 12.5, color: TC.muted, height: 1.4)),
                ),
            ]),
          ),
        ]),
      ),
    ).animate().fadeIn(delay: delay.ms, duration: 350.ms).slideX(begin: 0.05, end: 0);
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool filled;
  final VoidCallback onTap;
  const _ActionButton({required this.icon, required this.label, required this.filled, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: Container(
        height: 52,
        decoration: BoxDecoration(
          color: filled ? TC.red : TC.surface,
          borderRadius: BorderRadius.circular(18),
          border: filled ? null : Border.all(color: TC.gold.withValues(alpha: 0.6), width: 1.2),
          boxShadow: filled ? [BoxShadow(color: TC.red.withValues(alpha: 0.4), blurRadius: 18, offset: const Offset(0, 6))] : null,
        ),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, color: filled ? Colors.white : TC.gold, size: 20),
          const SizedBox(width: 8),
          Flexible(
            child: Text(label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: filled ? Colors.white : TC.gold, fontWeight: FontWeight.w700, fontSize: 14)),
          ),
        ]),
      ),
    );
  }
}

class _Callout extends StatelessWidget {
  final IconData icon;
  final String text;
  const _Callout({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.fromLTRB(16, 4, 16, 0),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: TC.gold.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: TC.gold.withValues(alpha: 0.35)),
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, color: TC.gold, size: 20),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 14, height: 1.5, color: TC.text))),
        ]),
      );
}

class _TheyyamStrip extends StatelessWidget {
  final Festival festival;
  const _TheyyamStrip(this.festival);

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final lang = app.lang;
    return SizedBox(
      height: 168,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: festival.theyyams.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, i) {
          final ref = festival.theyyams[i];
          final t = app.data?.theyyams[ref.key];
          return Pressable(
            onTap: t == null ? null : () => TheyyamDetail.open(context, t),
            child: SizedBox(
              width: 100,
              child: Column(children: [
                TheyyamAvatar(theyyamKey: ref.key, name: ref.name.of(lang), size: 100, radius: 0.24),
                const SizedBox(height: 8),
                Text(ref.name.of(lang),
                    maxLines: 2,
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, height: 1.2)),
              ]),
            ),
          ).animate().fadeIn(delay: (50 * i).ms).scale(begin: const Offset(0.85, 0.85), curve: Curves.easeOutBack);
        },
      ),
    );
  }
}

class _ScheduleView extends StatefulWidget {
  final Festival festival;
  final Schedule schedule;
  const _ScheduleView({required this.festival, required this.schedule});

  @override
  State<_ScheduleView> createState() => _ScheduleViewState();
}

class _ScheduleViewState extends State<_ScheduleView> {
  int _day = 0;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = app.s;
    final days = widget.schedule.days;
    if (_day >= days.length) _day = 0;
    final day = days[_day];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (days.length > 1)
        SizedBox(
          height: 44,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            scrollDirection: Axis.horizontal,
            itemCount: days.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, i) {
              final sel = i == _day;
              final date = widget.festival.start.add(Duration(days: days[i].n - 1));
              return Pressable(
                onTap: () => setState(() => _day = i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: sel ? TC.red : TC.surface,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: sel ? TC.red : TC.line),
                  ),
                  child: Text('${s.day(days[i].n)} · ${date.day} ${s.monthShort(date.month)}',
                      style: TextStyle(color: sel ? Colors.white : TC.text, fontWeight: FontWeight.w700, fontSize: 13)),
                ),
              );
            },
          ),
        ),
      AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        transitionBuilder: (c, a) => FadeTransition(
          opacity: a,
          child: SlideTransition(position: Tween(begin: const Offset(0.04, 0), end: Offset.zero).animate(a), child: c),
        ),
        child: Padding(
          key: ValueKey(_day),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Column(children: [
            for (var i = 0; i < day.items.length; i++) _TimelineTile(item: day.items[i], s: s, last: i == day.items.length - 1),
          ]),
        ),
      ),
    ]);
  }
}

class _TimelineTile extends StatelessWidget {
  final SchedItem item;
  final S s;
  final bool last;
  const _TimelineTile({required this.item, required this.s, required this.last});

  @override
  Widget build(BuildContext context) {
    final t = item.time;
    final time = t == null ? '' : (t.isClock ? t.ampm : s.timeWord(t.word!));
    return IntrinsicHeight(
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SizedBox(
          width: 74,
          child: Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(time, textAlign: TextAlign.right, style: const TextStyle(fontWeight: FontWeight.w800, color: TC.gold, fontSize: 12.5)),
          ),
        ),
        SizedBox(
          width: 30,
          child: Column(children: [
            Container(width: 2, height: 14, color: TC.line),
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: item.note ? TC.gold : TC.red,
                shape: BoxShape.circle,
                border: Border.all(color: TC.bg, width: 2),
                boxShadow: [BoxShadow(color: TC.red.withValues(alpha: 0.6), blurRadius: 8)],
              ),
            ),
            Expanded(child: Container(width: 2, color: last ? Colors.transparent : TC.line)),
          ]),
        ),
        Expanded(
          child: Container(
            margin: const EdgeInsets.only(top: 4, bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(color: TC.surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: TC.line)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(item.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: TC.text)),
              if (item.type.isNotEmpty)
                Container(
                  margin: const EdgeInsets.only(top: 4),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(color: TC.red.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(8)),
                  child: Text(item.type, style: const TextStyle(fontSize: 11.5, color: TC.saffron, fontWeight: FontWeight.w600)),
                ),
            ]),
          ),
        ),
      ]),
    );
  }
}

/// Bottom sheet for choosing reminder times.
class ReminderSheet extends StatefulWidget {
  final Festival festival;
  const ReminderSheet(this.festival, {super.key});

  static Future<void> show(BuildContext context, Festival f) => showModalBottomSheet(
        context: context,
        backgroundColor: TC.surface,
        isScrollControlled: true,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
        builder: (_) => ReminderSheet(f),
      );

  @override
  State<ReminderSheet> createState() => _ReminderSheetState();
}

class _ReminderSheetState extends State<ReminderSheet> {
  late Set<int> _sel;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final existing = AppScope.read(context).remindersFor(widget.festival);
    _sel = existing.isEmpty ? {ReminderWhen.twoDaysBefore.index, ReminderWhen.onTheDay.index} : {...existing};
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = app.s;
    final f = widget.festival;
    final has = app.remindersFor(f).isNotEmpty;
    final labels = [s.weekBefore, s.twoDaysBefore, s.onTheDay];
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 40, height: 4, decoration: BoxDecoration(color: TC.line, borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 16),
          const Icon(Icons.notifications_active_rounded, color: TC.gold, size: 46)
              .animate(onPlay: (c) => c.repeat(reverse: true))
              .rotate(begin: -0.04, end: 0.04, duration: 500.ms),
          const SizedBox(height: 8),
          Text(s.festivalAlerts, style: displayFont(app.lang, size: 22)),
          const SizedBox(height: 4),
          Text(s.alertsHint, textAlign: TextAlign.center, style: const TextStyle(color: TC.muted)),
          const SizedBox(height: 14),
          for (var i = 0; i < 3; i++)
            CheckboxListTile(
              value: _sel.contains(i),
              activeColor: TC.red,
              contentPadding: EdgeInsets.zero,
              title: Text(labels[i], style: const TextStyle(fontWeight: FontWeight.w600)),
              onChanged: (v) => setState(() => v == true ? _sel.add(i) : _sel.remove(i)),
            ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton(
              style: FilledButton.styleFrom(backgroundColor: TC.red, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
              onPressed: _busy || _sel.isEmpty ? null : () => _save(context),
              child: Text(s.saveReminder, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: Colors.white)),
            ),
          ),
          if (has)
            TextButton(
              onPressed: () async {
                final messenger = ScaffoldMessenger.of(context);
                await Notifications.instance.cancel(f);
                await app.setReminders(f, {});
                if (context.mounted) Navigator.pop(context);
                messenger.showSnackBar(SnackBar(content: Text(s.reminderRemoved)));
              },
              child: Text(s.removeReminder, style: const TextStyle(color: TC.muted)),
            ),
        ]),
      ),
    );
  }

  Future<void> _save(BuildContext context) async {
    final app = AppScope.read(context);
    final s = app.s;
    final f = widget.festival;
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);
    if (!Notifications.instance.supported) {
      nav.pop();
      messenger.showSnackBar(SnackBar(content: Text(s.remindersOnlyApp)));
      return;
    }
    setState(() => _busy = true);
    await Notifications.instance.requestPermission();
    final whens = _sel.map((i) => ReminderWhen.values[i]).toSet();
    final lang = app.lang;
    final labels = {ReminderWhen.weekBefore: s.weekBefore, ReminderWhen.twoDaysBefore: s.twoDaysBefore, ReminderWhen.onTheDay: s.today};
    final count = await Notifications.instance.schedule(
      f,
      whens,
      title: f.kavuName.of(lang),
      body: (w) => '${labels[w]} · ${s.range(f.start, f.end)} · ${f.place.of(lang)}',
    );
    await app.setReminders(f, count == 0 ? {} : _sel);
    nav.pop();
    messenger.showSnackBar(SnackBar(content: Text(count == 0 ? s.allPast : s.reminderSaved)));
  }
}

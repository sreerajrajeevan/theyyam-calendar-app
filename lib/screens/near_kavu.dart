/// Near Kavu (കാവരികെ): today's / tomorrow's / any day's Theyyam sorted by
/// distance, with timings (now / next), live updates from the kavu, road
/// distance, driving time and routes. A port of the website's kaavarike.html.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../app_state.dart';
import '../data/models.dart';
import '../data/timeline.dart';
import '../services/actions.dart';
import '../services/near.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/notice_cover.dart';
import 'festival_detail.dart';

/// Strings from kaavarike.html (W), in Malayalam, English and Hindi.
const _w = <String, List<String>>{
  'title': ['കാവരികെ', 'Near Kavu', 'कावु के पास'],
  'sub': ['അടുത്തുള്ള തെയ്യം · സമയം · ലൈവ് · ദൂരം · വഴി', 'Theyyam near you · Time · Live · Distance · Route', 'पास के तेय्यम · समय · लाइव · दूरी · रास्ता'],
  'go': ['ഇവിടെ തൊടുക ›', 'Tap here ›', 'यहाँ दबाएँ ›'],
  'tdh': ['ഇന്നത്തെ തെയ്യം · കളിയാട്ടം', 'Today’s Theyyam', 'आज का तेय्यम'],
  'tmh': ['നാളത്തെ തെയ്യം · കളിയാട്ടം', 'Tomorrow’s Theyyam', 'कल का तेय्यम'],
  'tm': ['തെയ്യം സമയം', 'Theyyam time', 'तेय्यम समय'],
  'card': ['കാർഡ് / നോട്ടീസ് കാണുക', 'View card / notice', 'कार्ड / नोटिस देखें'],
  'today': ['ഇന്ന്', 'Today', 'आज'],
  'tom': ['നാളെ', 'Tomorrow', 'कल'],
  'date': ['📅 തീയതി', '📅 Date', '📅 तारीख'],
  'near': ['📍 അടുത്തുള്ള തെയ്യം', '📍 Theyyam near me', '📍 नज़दीकी तेय्यम'],
  'all': ['എല്ലാ ജില്ലയും', 'All districts', 'सभी ज़िले'],
  'kavu': ['കാവുകൾ', 'kavus', 'कावु'],
  'pick': ['തീയതി തിരഞ്ഞെടുക്കുക.', 'Choose a date.', 'तारीख चुनें।'],
  'none': ['ഈ ദിവസം വിവരം ചേർത്തിട്ടില്ല.', 'No details added for this day.', 'इस दिन की जानकारी नहीं है।'],
  'rkm': ['km റോഡ് വഴി', 'km by road', 'km सड़क से'],
  'away': ['km നേർദൂരം', 'km straight line', 'km सीधी दूरी'],
  'noloc': ['ഈ കാവിന്റെ സ്ഥാനം ചേർത്തിട്ടില്ല', 'Location of this kavu is not added', 'इस कावु का स्थान नहीं जोड़ा गया'],
  'allow': ['ദൂരം കാണാൻ ലൊക്കേഷൻ അനുവദിക്കുക', 'Allow location to see distance', 'दूरी देखने के लिए लोकेशन की अनुमति दें'],
  'notime': ['സമയവിവരം ലഭ്യമല്ല.', 'Timings not available.', 'समय की जानकारी उपलब्ध नहीं।'],
  'past': ['കഴിഞ്ഞു', 'Over', 'समाप्त'],
  'now': ['നടക്കുന്നു', 'Now', 'जारी'],
  'soon': ['അര മണിക്കൂറിനകം', 'Within 30 min', '30 मिनट में'],
  'later': ['വരാനുള്ളത്', 'Later', 'आगे'],
  'map': ['🚗 റോഡ് ദൂരം, വഴി', '🚗 Road distance & route', '🚗 सड़क दूरी और रास्ता'],
  'bus': ['🚌 ബസ് വഴി', '🚌 By bus', '🚌 बस से'],
  'call': ['📞 വിളിക്കാം', '📞 Call', '📞 कॉल'],
  'nogeo': ['ലൊക്കേഷൻ ലഭ്യമല്ല.', 'Location not available.', 'लोकेशन उपलब्ध नहीं।'],
  'denied': ['ലൊക്കേഷൻ അനുമതി കിട്ടിയില്ല.', 'Location permission not given.', 'लोकेशन की अनुमति नहीं मिली।'],
  'failed': ['സ്ഥലം കിട്ടിയില്ല. GPS ഓൺ ആണോ എന്ന് നോക്കി വീണ്ടും തൊടൂ.', 'Could not get your location. Check that GPS is on and tap again.', 'स्थान नहीं मिला। GPS चालू करके फिर दबाएँ।'],
  'anyd': ['എല്ലാ ദൂരവും', 'Any distance', 'कोई भी दूरी'],
  'upto': ['{n} കി.മീ. വരെ', 'Within {n} km', '{n} किमी तक'],
  'guide': ['① ലൊക്കേഷൻ അനുവദിക്കുക ② കാവ് തൊടുക ③ വഴി തുറക്കുക', '① Allow location ② Tap a kavu ③ Open the route', '① लोकेशन की अनुमति दें ② कावु चुनें ③ रास्ता खोलें'],
  'next': ['അടുത്തത്', 'Next', 'अगला'],
  'running': ['ഇപ്പോൾ', 'Now', 'अभी'],
  'over': ['ഇന്നത്തെ സമയങ്ങൾ കഴിഞ്ഞു', 'Today’s timings are over', 'आज के कार्यक्रम समाप्त'],
  'ask': ['സമയം ചേർത്തിട്ടില്ല, വിളിച്ചു ചോദിക്കൂ', 'No timing yet, call to check', 'समय नहीं दिया, फ़ोन करके पूछें'],
  'car': ['കാറിൽ ഏകദേശം {n} മിനിറ്റ്', 'About {n} min by car', 'कार से लगभग {n} मिनट'],
  'leave': ['{t}-ന് മുമ്പ് ഇറങ്ങുക', 'leave before {t}', '{t} से पहले निकलें'],
  'late': ['തുടക്കം കിട്ടിയേക്കില്ല', 'you may miss the start', 'शुरुआत छूट सकती है'],
  'loc2': ['ലൊക്കേഷൻ', 'Location', 'लोकेशन'],
  'popNone': ['ഇപ്പോൾ തെയ്യം നടക്കുന്നില്ല', 'No Theyyam is on right now', 'अभी कोई तेय्यम नहीं चल रहा'],
  'less': ['ചുരുക്കുക', 'Show less', 'कम दिखाएँ'],
  'popT': ['ഇപ്പോൾ നടക്കുന്ന തെയ്യം', 'Theyyam happening now', 'अभी चल रहे तेय्यम'],
  'more': ['കൂടുതൽ', 'More', 'और देखें'],
  'lv': ['ലൈവ്', 'LIVE', 'लाइव'],
  'lvall': ['എല്ലാ ചടങ്ങും', 'All rituals', 'सभी अनुष्ठान'],
  'lvlate': ['{n} മിനിറ്റ് വൈകും', 'late by {n} min', '{n} मिनट देरी'],
  'lvstarted': ['തുടങ്ങി', 'Started', 'शुरू हुआ'],
  'lvdone': ['കഴിഞ്ഞു', 'Finished', 'समाप्त'],
  'lvupd': ['{t}-ന് അറിയിച്ചത്', 'reported {t}', '{t} को बताया गया'],
  'why': ['📍 കാവിലേക്കുള്ള ദൂരം കണക്കാക്കാനാണ് ലൊക്കേഷൻ ചോദിക്കുന്നത്.', '📍 We ask for your location to calculate the distance to each kavu.', '📍 कावु तक की दूरी निकालने के लिए आपकी लोकेशन माँगी जाती है।'],
  'banner': ['ഇന്നത്തെ / നാളത്തെ അടുത്തുള്ള തെയ്യം അറിയാൻ കാവരികെ തൊടുക 👇', 'For today’s / tomorrow’s Theyyam nearest to you, tap Near Kavu 👇', 'आज / कल का सबसे नज़दीकी तेय्यम जानने के लिए कावु के पास दबाएँ 👇'],
};

String nw(Lang l, String k) => _w[k]![switch (l) { Lang.ml => 0, Lang.en => 1, Lang.hi => 2 }];

/// Location and road distances, shared by the list and the detail page.
class NearModel extends ChangeNotifier {
  double? lat, lng;
  bool locating = false;
  LocError? error;
  final roads = Roads();

  NearModel() {
    roads.addListener(notifyListeners);
  }

  bool get hasMe => lat != null;

  Future<void> locate() async {
    locating = true;
    notifyListeners();
    final r = await currentLocation();
    locating = false;
    roads.clear();
    if (r.ok) {
      lat = r.lat;
      lng = r.lng;
      error = null;
    } else {
      lat = lng = null;
      error = r.error;
    }
    notifyListeners();
  }

  double? straight(Festival f) => straightKm(lat, lng, f);

  /// far(r, v): "≈ 🚗 12 km by road" / "3.4 km straight line".
  String far(Festival f, Lang lang) {
    final v = straight(f);
    if (v == null) return '';
    final d = roads.kmFor(f);
    final n = d ?? v;
    return '${f.geoType == 'approx' ? '≈ ' : ''}${d != null ? '🚗 ' : ''}${n.toStringAsFixed(n < 10 ? 1 : 0)} ${nw(lang, d != null ? 'rkm' : 'away')}';
  }

  double sortKey(Festival f) => roads.kmFor(f) ?? straight(f) ?? 1e9;

  @override
  void dispose() {
    roads.removeListener(notifyListeners);
    super.dispose();
  }
}

/// Today's festivals whose timetable says a Theyyam is on right now, in time
/// order (the "Theyyam happening now" box).
List<({Festival f, TEvent e})> happeningNow(List<Festival> festivals, Lang lang) {
  final now = keralaNow();
  final k = dayKeyOf(now);
  final out = <({Festival f, TEvent e})>[];
  for (final f in festivals) {
    if (!f.isOn(now)) continue;
    final s = timingStatus(f, lang, k, now);
    if (s.t == TStatus.running && s.e != null) out.add((f: f, e: s.e!));
  }
  out.sort((a, b) => a.e.at!.compareTo(b.e.at!));
  return out;
}

class NearKavuScreen extends StatefulWidget {
  /// Open this festival's timings straight away (from the home "now" box).
  final Festival? open;
  const NearKavuScreen({super.key, this.open});

  static void push(BuildContext context, {Festival? open}) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => NearKavuScreen(open: open)));

  @override
  State<NearKavuScreen> createState() => _NearKavuScreenState();
}

class _NearKavuScreenState extends State<NearKavuScreen> with WidgetsBindingObserver {
  final model = NearModel();
  int tab = 0;
  DateTime? picked;
  String district = '';
  int maxKm = 0;
  bool popAll = false;
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    LiveFeed.instance.attach();
    LiveFeed.instance.addListener(_redraw);
    model.addListener(_redraw);
    // Like the website: redraw every minute, ask for the location on opening.
    _tick = Timer.periodic(const Duration(minutes: 1), (_) => _redraw());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      model.locate();
      final o = widget.open;
      if (o != null) _openDetail(o, dayKeyOf(keralaNow()));
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      LiveFeed.instance.refresh();
      if (model.hasMe) model.locate();
    }
  }

  void _redraw() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _tick?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    LiveFeed.instance.removeListener(_redraw);
    LiveFeed.instance.detach();
    model.removeListener(_redraw);
    model.dispose();
    super.dispose();
  }

  void _openDetail(Festival f, String k) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => NearKavuDetail(festival: f, dateKey: k, model: model)));
  }

  String? get _dayKey {
    final today = dayKeyOf(keralaNow());
    return switch (tab) { 0 => today, 1 => plusDays(today, 1), _ => picked == null ? null : dayKeyOf(picked!) };
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final lang = app.lang;
    final data = app.data;
    final festivals = data?.festivals ?? const <Festival>[];
    final today = dayKeyOf(keralaNow());
    final k = _dayKey;
    final now = keralaNow();

    final districts = <String, String>{};
    for (final f in festivals) {
      final key = f.district.ml.isNotEmpty ? f.district.ml : f.district.en;
      if (key.isNotEmpty) districts.putIfAbsent(key, () => f.district.of(lang));
    }

    List<Festival> list = const [];
    if (k != null) {
      final day = dayOfKey(k);
      list = festivals
          .where((f) => f.isOn(day) && (district.isEmpty || (f.district.ml.isNotEmpty ? f.district.ml : f.district.en) == district))
          .toList();
      if (model.hasMe) list.sort((a, b) => model.sortKey(a).compareTo(model.sortKey(b)));
      if (maxKm > 0 && model.hasMe) {
        list = list.where((f) {
          final v = model.straight(f);
          return v != null && v <= maxKm && (model.roads.kmFor(f) ?? v) <= maxKm;
        }).toList();
      }
      if (model.hasMe) model.roads.fetch(model.lat!, model.lng!, list);
      if (k == today) {
        final over = list.where((f) => timingStatus(f, lang, k, now).t == TStatus.over).toList();
        list = [...list.where((f) => !over.contains(f)), ...over];
      }
    }

    final pop = happeningNow(festivals, lang);
    String msg;
    if (model.locating) {
      msg = '…';
    } else if (model.error != null) {
      msg = nw(lang, model.error == LocError.denied ? 'denied' : model.error == LocError.off ? 'failed' : 'failed');
    } else {
      msg = '${list.length} ${nw(lang, 'kavu')}${model.hasMe ? ' · © OpenStreetMap, OSRM' : ''}';
    }

    Widget chip(String label, bool on, VoidCallback tap) => Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Pressable(
              onTap: tap,
              child: AnimatedContainer(
                duration: 250.ms,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: on ? TC.red : TC.surface2,
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(color: on ? TC.red : TC.line),
                ),
                child: Text(label, style: TextStyle(fontWeight: FontWeight.w700, color: on ? Colors.white : TC.text)),
              ),
            ),
          ),
        );

    Widget dropdown<T>(T value, List<DropdownMenuItem<T>> items, ValueChanged<T?> onChanged) => Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Container(
              height: 44,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: TC.surface2,
                borderRadius: BorderRadius.circular(99),
                border: Border.all(color: TC.line),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<T>(
                  value: value,
                  isExpanded: true,
                  dropdownColor: TC.surface2,
                  style: const TextStyle(color: TC.text, fontWeight: FontWeight.w600, fontSize: 14),
                  items: items,
                  onChanged: onChanged,
                ),
              ),
            ),
          ),
        );

    return Scaffold(
      backgroundColor: TC.bg,
      appBar: AppBar(
        backgroundColor: TC.bg,
        foregroundColor: TC.text,
        title: Text('📍 ${nw(lang, 'title')}', style: displayFont(lang, size: 22)),
      ),
      body: RefreshIndicator(
        color: TC.red,
        onRefresh: () async {
          await Future.wait([LiveFeed.instance.refresh(), model.locate(), app.refresh()]);
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 40),
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
              decoration: BoxDecoration(color: TC.gold.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(12)),
              child: Text(nw(lang, 'guide'), style: const TextStyle(color: TC.turmeric, fontWeight: FontWeight.w700)),
            ),
            Row(children: [
              chip(nw(lang, 'today'), tab == 0, () => setState(() => tab = 0)),
              chip(nw(lang, 'tom'), tab == 1, () => setState(() => tab = 1)),
              chip(nw(lang, 'date'), tab == 2, () async {
                final t = dayOfKey(today);
                final d = await showDatePicker(
                  context: context,
                  initialDate: picked ?? t,
                  firstDate: t,
                  lastDate: DateTime(t.year + 1, t.month, t.day),
                );
                setState(() {
                  tab = 2;
                  if (d != null) picked = d;
                });
              }),
            ]),
            const SizedBox(height: 8),
            Row(children: [
              chip(model.locating ? '📍 …' : nw(lang, 'near'), model.hasMe, model.locate),
              dropdown<String>(
                district,
                [
                  DropdownMenuItem(value: '', child: Text(nw(lang, 'all'), overflow: TextOverflow.ellipsis)),
                  for (final e in districts.entries)
                    DropdownMenuItem(value: e.key, child: Text(e.value, overflow: TextOverflow.ellipsis)),
                ],
                (v) => setState(() => district = v ?? ''),
              ),
            ]),
            if (!model.hasMe)
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 10, 8, 0),
                child: Text(nw(lang, 'why'), style: const TextStyle(color: Color(0xFF9EC9FF), fontSize: 13.5)),
              ),
            const SizedBox(height: 8),
            Row(children: [
              dropdown<int>(
                maxKm,
                [
                  DropdownMenuItem(value: 0, child: Text(nw(lang, 'anyd'))),
                  for (final n in const [5, 10, 15, 20, 25, 30, 40, 50])
                    DropdownMenuItem(value: n, child: Text(nw(lang, 'upto').replaceAll('{n}', '$n'))),
                ],
                (v) {
                  setState(() => maxKm = v ?? 0);
                  if ((v ?? 0) > 0 && !model.hasMe) model.locate();
                },
              ),
            ]),
            _NowBox(items: pop, all: popAll, onToggle: () => setState(() => popAll = !popAll), onOpen: (f) => _openDetail(f, today)),
            Padding(
              padding: const EdgeInsets.fromLTRB(6, 14, 6, 2),
              child: Text(
                k == null
                    ? nw(lang, 'pick')
                    : '${k == today ? '${nw(lang, 'tdh')} · ' : k == plusDays(today, 1) ? '${nw(lang, 'tmh')} · ' : ''}${k.split('-').reversed.join('-')}',
                style: displayFont(lang, size: 19, color: TC.gold),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(6, 2, 6, 6),
              child: Text(msg, style: const TextStyle(color: TC.muted, fontSize: 12.5)),
            ),
            if (k != null && list.isEmpty && data != null)
              Padding(padding: const EdgeInsets.all(16), child: Text(nw(lang, 'none'), style: const TextStyle(color: TC.muted))),
            if (k != null)
              for (final f in list) _NearCard(festival: f, dateKey: k, model: model, onOpen: () => _openDetail(f, k)),
          ],
        ),
      ),
    );
  }
}

class _NowBox extends StatelessWidget {
  final List<({Festival f, TEvent e})> items;
  final bool all;
  final VoidCallback onToggle;
  final ValueChanged<Festival> onOpen;
  const _NowBox({required this.items, required this.all, required this.onToggle, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    final lang = AppScope.of(context).lang;
    final shown = all ? items : items.take(3).toList();
    return Container(
      margin: const EdgeInsets.fromLTRB(4, 12, 4, 4),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF0E2A16),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: TC.turmeric, width: 2),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('🔴 ${nw(lang, 'popT')}${items.isNotEmpty ? ' (${items.length})' : ''}',
            textAlign: TextAlign.center, style: const TextStyle(color: TC.turmeric, fontWeight: FontWeight.w800, fontSize: 16)),
        if (items.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(nw(lang, 'popNone'), textAlign: TextAlign.center, style: const TextStyle(color: TC.muted)),
          ),
        for (final x in shown)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Pressable(
              onTap: () => onOpen(x.f),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                decoration: BoxDecoration(color: const Color(0xFF3A1212), borderRadius: BorderRadius.circular(14)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(x.e.text, style: const TextStyle(fontWeight: FontWeight.w800, color: Colors.white)),
                  Text('${x.f.kavuName.of(lang)} – ${x.f.place.of(lang)}', style: const TextStyle(color: Color(0xFFFFD6D6), fontSize: 13)),
                ]),
              ),
            ),
          ),
        if (items.length > 3)
          Center(
            child: Padding(
              padding: const EdgeInsets.only(top: 8),
              child: FilledButton(
                style: FilledButton.styleFrom(backgroundColor: TC.turmeric, foregroundColor: const Color(0xFF3B2500)),
                onPressed: onToggle,
                child: Text(all ? '${nw(lang, 'less')} ▴' : '${nw(lang, 'more')} (${items.length - 3}) ▾'),
              ),
            ),
          ),
      ]),
    );
  }
}

/// liveHtml(): the latest reports from the kavu.
class _LiveLines extends StatelessWidget {
  final Festival festival;
  final String dateKey;
  final int max;
  const _LiveLines(this.festival, this.dateKey, this.max);

  @override
  Widget build(BuildContext context) {
    final lang = AppScope.of(context).lang;
    final ev = festivalEvents(festival, lang, dateKey);
    final items = LiveFeed.instance.forFestival(festival, dateKey).take(max);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      for (final x in items)
        Container(
          margin: const EdgeInsets.only(top: 6),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            color: x.status == LiveState.started
                ? const Color(0xFF12351C)
                : x.status == LiveState.done
                    ? TC.surface2
                    : const Color(0xFF3A1212),
            border: Border.all(
                color: x.status == LiveState.started
                    ? const Color(0xFF4CAF50)
                    : x.status == LiveState.done
                        ? TC.muted
                        : const Color(0xFFE53935),
                width: 1.5),
          ),
          child: Text.rich(TextSpan(children: [
            TextSpan(text: '🔴 ${nw(lang, 'lv')}: ', style: const TextStyle(fontWeight: FontWeight.w800)),
            TextSpan(
                text: x.ritual.isEmpty
                    ? nw(lang, 'lvall')
                    : (ev.where((e) => e.hm == x.ritual).firstOrNull?.text.isNotEmpty == true
                        ? ev.firstWhere((e) => e.hm == x.ritual).text
                        : ampmOf(x.ritual))),
            const TextSpan(text: ' – '),
            TextSpan(
                text: x.status == LiveState.late
                    ? nw(lang, 'lvlate').replaceAll('{n}', '${x.delay}')
                    : nw(lang, x.status == LiveState.started ? 'lvstarted' : 'lvdone'),
                style: const TextStyle(fontWeight: FontWeight.w800)),
            TextSpan(
                text: '\n${nw(lang, 'lvupd').replaceAll('{t}', ampmOf(_hm(keralaNow(x.updated))))}',
                style: const TextStyle(fontSize: 12, color: TC.muted)),
          ])),
        ),
    ]);
  }
}

final _outline = OutlinedButton.styleFrom(
  foregroundColor: const Color(0xFF81C784),
  side: const BorderSide(color: Color(0xFF2E7D32), width: 1.5),
);

String _hm(DateTime d) => '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

/// soon(): "Now: 7:30 PM Vellattam · Next: 11:00 PM Gulikan".
class _SoonBox extends StatelessWidget {
  final Festival festival;
  final String dateKey;
  const _SoonBox(this.festival, this.dateKey);

  @override
  Widget build(BuildContext context) {
    final lang = AppScope.of(context).lang;
    final s = timingStatus(festival, lang, dateKey, keralaNow());
    String when(TEvent e) => '${e.day != dateKey ? '${e.day!.split('-').reversed.take(2).join('-')} · ' : ''}${e.ampm} ${e.text}';
    final key = switch (s.t) { TStatus.ask => 'ask', TStatus.over => 'over', TStatus.running => 'running', TStatus.next => 'next' };
    final bg = switch (s.t) {
      TStatus.running => const Color(0xFF1B4D27),
      TStatus.next => const Color(0xFF16301C),
      _ => TC.surface2,
    };
    return Container(
      margin: const EdgeInsets.only(top: 6),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)),
      child: s.e == null
          ? Text(nw(lang, key), style: const TextStyle(color: TC.muted))
          : Text.rich(TextSpan(style: const TextStyle(color: TC.text), children: [
              TextSpan(text: '${nw(lang, key)}: ', style: const TextStyle(fontWeight: FontWeight.w800)),
              TextSpan(text: when(s.e!)),
              if (s.t == TStatus.running && s.n != null) ...[
                TextSpan(text: '\n${nw(lang, 'next')}: ', style: const TextStyle(fontWeight: FontWeight.w800)),
                TextSpan(text: when(s.n!)),
              ],
            ])),
    );
  }
}

class _NearCard extends StatelessWidget {
  final Festival festival;
  final String dateKey;
  final NearModel model;
  final VoidCallback onOpen;
  const _NearCard({required this.festival, required this.dateKey, required this.model, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    final lang = AppScope.of(context).lang;
    final f = festival;
    final poster = f.noticeUrl(lang);
    final far = model.far(f, lang);
    return Pressable(
      scale: 0.98,
      onTap: onOpen,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: TC.surface,
          borderRadius: BorderRadius.circular(16),
          border: const Border(left: BorderSide(color: Color(0xFF2E7D32), width: 6)),
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(f.kavuName.of(lang), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5, color: TC.text)),
              const SizedBox(height: 2),
              Text([f.place.of(lang), f.district.of(lang)].where((e) => e.isNotEmpty).join(' · '),
                  style: const TextStyle(color: TC.muted, fontSize: 12.5)),
              if (f.theyyams.isNotEmpty)
                Text(f.theyyams.map((t) => t.name.of(lang)).join(', '),
                    style: const TextStyle(color: TC.turmeric, fontSize: 12.5)),
              _LiveLines(f, dateKey, 1),
              _SoonBox(f, dateKey),
            ]),
          ),
          const SizedBox(width: 10),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            if (far.isNotEmpty)
              Text(far, style: const TextStyle(color: Color(0xFF81C784), fontWeight: FontWeight.w800, fontSize: 13)),
            if (poster != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: GestureDetector(
                  onTap: () => NoticeViewer.open(context, poster),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: SizedBox(width: 72, height: 72, child: FadeImage(poster, fallback: const SizedBox())),
                  ),
                ),
              ),
            if (f.mapLink.trim().startsWith('https://'))
              TextButton(
                onPressed: () => openUrl(f.mapLink.trim()),
                style: TextButton.styleFrom(foregroundColor: const Color(0xFF81C784), padding: EdgeInsets.zero),
                child: Text('📍 ${nw(lang, 'loc2')}', style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
            const SizedBox(height: 4),
            FilledButton(
              onPressed: onOpen,
              style: FilledButton.styleFrom(
                backgroundColor: TC.red,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                minimumSize: const Size(0, 38),
              ),
              child: Text('${nw(lang, 'tm')} ➜', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
            ),
          ]),
        ]),
      ),
    );
  }
}

/// detail(r, k): the kavu's timings, distance, travel time and routes.
class NearKavuDetail extends StatefulWidget {
  final Festival festival;
  final String dateKey;
  final NearModel model;
  const NearKavuDetail({super.key, required this.festival, required this.dateKey, required this.model});

  @override
  State<NearKavuDetail> createState() => _NearKavuDetailState();
}

class _NearKavuDetailState extends State<NearKavuDetail> {
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    widget.model.addListener(_redraw);
    LiveFeed.instance.addListener(_redraw);
    _tick = Timer.periodic(const Duration(minutes: 1), (_) => _redraw());
    final m = widget.model;
    if (m.hasMe) m.roads.fetch(m.lat!, m.lng!, [widget.festival]);
  }

  void _redraw() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _tick?.cancel();
    widget.model.removeListener(_redraw);
    LiveFeed.instance.removeListener(_redraw);
    super.dispose();
  }

  String get _route {
    final f = widget.festival;
    if (f.hasPosition) return 'https://www.google.com/maps/dir/?api=1&destination=${f.lat},${f.lng}';
    if (f.mapLink.trim().startsWith('https://')) return f.mapLink.trim();
    final q = [f.kavuName.ml.isNotEmpty ? f.kavuName.ml : f.kavuName.en, f.place.ml, f.district.ml].join(', ');
    return 'https://www.google.com/maps/dir/?api=1&destination=${Uri.encodeComponent(q)}';
  }

  @override
  Widget build(BuildContext context) {
    final lang = AppScope.of(context).lang;
    final f = widget.festival;
    final k = widget.dateKey;
    final m = widget.model;
    final now = keralaNow();
    final events = festivalEvents(f, lang, k);
    final times = events.where((e) => e.at != null).map((e) => e.at!).toList()..sort();
    final tel = f.contact.split(RegExp(r'[/,]')).first.replaceAll(RegExp(r'[^\d+]'), '');
    final far = m.far(f, lang);

    // trip(): driving time, and when to leave for the next Theyyam today.
    String? trip;
    final sec = m.roads.secondsFor(f);
    if (sec != null) {
      trip = nw(lang, 'car').replaceAll('{n}', '${(sec / 60).ceil()}');
      final s = timingStatus(f, lang, k, now);
      final e = s.t == TStatus.running ? s.n : s.e;
      if (e != null && e.at != null && e.day == dayKeyOf(now)) {
        final by = e.at!.subtract(Duration(seconds: sec.round()));
        trip = '$trip · ${by.isBefore(now) ? nw(lang, 'late') : nw(lang, 'leave').replaceAll('{t}', ampmOf(_hm(by)))}';
      }
    }

    final phaseColors = {
      TPhase.past: const Color(0xFFE57373),
      TPhase.now: const Color(0xFF66BB6A),
      TPhase.soon: const Color(0xFFA5D6A7),
      TPhase.later: TC.text,
      TPhase.none: TC.muted,
    };

    String? lastDay;
    return Scaffold(
      backgroundColor: TC.bg,
      appBar: AppBar(backgroundColor: TC.bg, foregroundColor: TC.text, title: Text('📍 ${nw(lang, 'title')}', style: displayFont(lang, size: 20))),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 40), children: [
        Pressable(
          onTap: () => FestivalDetail.open(context, f),
          child: Text('${f.kavuName.of(lang)} ›', style: displayFont(lang, size: 22, color: TC.gold)),
        ),
        const SizedBox(height: 6),
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton(
            onPressed: () => FestivalDetail.open(context, f),
            style: OutlinedButton.styleFrom(foregroundColor: const Color(0xFF81C784), side: const BorderSide(color: Color(0xFF2E7D32))),
            child: Text('📋 ${nw(lang, 'card')}'),
          ),
        ),
        Text([f.place.of(lang), f.district.of(lang)].where((e) => e.isNotEmpty).join(' · '), style: const TextStyle(color: TC.muted)),
        if (f.theyyams.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(f.theyyams.map((t) => t.name.of(lang)).join(', '), style: const TextStyle(color: TC.turmeric)),
          ),
        _LiveLines(f, k, 9),
        _SoonBox(f, k),
        const SizedBox(height: 10),
        Wrap(spacing: 12, children: [
          for (final p in [TPhase.past, TPhase.now, TPhase.soon, TPhase.later])
            Text('● ${nw(lang, p.name)}', style: TextStyle(color: phaseColors[p], fontSize: 12.5)),
        ]),
        const SizedBox(height: 8),
        if (events.isEmpty)
          Text(nw(lang, 'notime'), style: const TextStyle(color: TC.muted))
        else
          Container(
            margin: const EdgeInsets.only(left: 6),
            decoration: const BoxDecoration(border: Border(left: BorderSide(color: Color(0xFF2E7D32), width: 3))),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              for (final e in events) ...(() {
                final phase = phaseOf(e, times, now);
                final head = e.day != null && e.day != lastDay;
                if (e.day != null) lastDay = e.day;
                return [
                  if (head)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 0, 2),
                      child: Text(e.day!.split('-').reversed.join('-'), style: const TextStyle(color: TC.muted, fontSize: 12)),
                    ),
                  Opacity(
                    opacity: phase == TPhase.past ? 0.75 : 1,
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Transform.translate(
                        offset: const Offset(-7.5, 8),
                        child: Container(
                          width: 12,
                          height: 12,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: phase == TPhase.later || phase == TPhase.none ? TC.bg : phaseColors[phase],
                            border: Border.all(color: phaseColors[phase]!, width: 2),
                          ),
                        ),
                      ),
                      Expanded(
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 10, left: 2),
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: e.hm == null ? null : (e.isNight ? const Color(0xFF1D1E3A) : const Color(0xFF3A3012)),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text.rich(TextSpan(style: TextStyle(color: phaseColors[phase]), children: [
                            if (e.hm != null)
                              TextSpan(text: '${e.isNight ? '🌙 ' : '☀️ '}${e.ampm}   ', style: const TextStyle(fontWeight: FontWeight.w800)),
                            TextSpan(text: e.text, style: TextStyle(fontWeight: phase == TPhase.now || phase == TPhase.soon ? FontWeight.w800 : null)),
                          ])),
                        ),
                      ),
                    ]),
                  ),
                ];
              })(),
            ]),
          ),
        const Divider(color: TC.line, height: 28),
        Text(far.isNotEmpty ? far : (m.hasMe ? nw(lang, 'noloc') : nw(lang, 'allow')),
            style: const TextStyle(fontSize: 19, color: Color(0xFF81C784), fontWeight: FontWeight.w800)),
        if (!m.hasMe)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(onPressed: m.locate, child: Text(nw(lang, 'near'))),
          ),
        if (trip != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text(trip, style: const TextStyle(color: TC.text))),
        const SizedBox(height: 12),
        Wrap(spacing: 10, runSpacing: 10, children: [
          FilledButton(
            onPressed: () => openUrl(_route),
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFF2E7D32), foregroundColor: Colors.white),
            child: Text(nw(lang, 'map')),
          ),
          OutlinedButton(
            onPressed: () => openUrl(_route.contains('/maps/dir/') ? '$_route&travelmode=transit' : _route),
            style: _outline,
            child: Text(nw(lang, 'bus')),
          ),
          if (tel.isNotEmpty) OutlinedButton(onPressed: () => openUrl('tel:$tel'), style: _outline, child: Text(nw(lang, 'call'))),
        ]),
      ]),
    );
  }
}

/// The "Near Kavu" entry block on the home screen, with the Theyyams on now.
class NearKavuBlock extends StatefulWidget {
  const NearKavuBlock({super.key});

  @override
  State<NearKavuBlock> createState() => _NearKavuBlockState();
}

class _NearKavuBlockState extends State<NearKavuBlock> {
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final lang = app.lang;
    final now = happeningNow(app.data?.festivals ?? const [], lang);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 22, 16, 0),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(nw(lang, 'banner'), textAlign: TextAlign.center, style: const TextStyle(color: TC.muted, fontSize: 13)),
        const SizedBox(height: 8),
        Pressable(
          onTap: () => NearKavuScreen.push(context),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              gradient: const LinearGradient(colors: [Color(0xFF0E3B1C), Color(0xFF14532D)], begin: Alignment.topLeft, end: Alignment.bottomRight),
              border: Border.all(color: TC.turmeric, width: 2),
              boxShadow: [BoxShadow(color: TC.turmeric.withValues(alpha: 0.18), blurRadius: 24)],
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                const Icon(Icons.location_on_rounded, color: TC.turmeric, size: 30),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(nw(lang, 'title'), style: displayFont(lang, size: 22, color: Colors.white)),
                    Text(nw(lang, 'sub'), style: const TextStyle(color: Color(0xFFC8E6C9), fontSize: 12.5)),
                  ]),
                ),
                Text(nw(lang, 'go'), style: const TextStyle(color: TC.turmeric, fontWeight: FontWeight.w800)),
              ]),
              if (now.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text('🔴 ${nw(lang, 'popT')}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                for (final (i, x) in now.take(3).indexed)
                  Pressable(
                    onTap: () => NearKavuScreen.push(context, open: x.f),
                    child: Container(
                      margin: const EdgeInsets.only(top: 6),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                      decoration: BoxDecoration(color: const Color(0xFF3A1212), borderRadius: BorderRadius.circular(12)),
                      child: Text('${i + 1}. ${x.e.text} : ${x.f.kavuName.of(lang)} – ${x.f.place.of(lang)}',
                          maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Color(0xFFFFE1E1), fontSize: 13)),
                    ),
                  ),
              ],
            ]),
          ),
        ).animate().fadeIn(duration: 500.ms).slideY(begin: 0.06, end: 0, curve: Curves.easeOutCubic),
      ]),
    );
  }
}

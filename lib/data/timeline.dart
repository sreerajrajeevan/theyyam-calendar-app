/// Festival timings for the Near Kavu screen, ported from the website's
/// kaavarike.html (events(), status(), line()). The description column holds
/// "D1: 18:00 Name; 19:30 Name; D2: 04:00 Name ...". A time without a day
/// marker belongs to the chosen day.
library;

import 'models.dart';

/// Today's wall-clock time in Kerala (IST), as a plain local DateTime, so it
/// compares with the festival times whatever the phone's time zone is.
DateTime keralaNow([DateTime? utcNow]) {
  final t = (utcNow ?? DateTime.now()).toUtc().add(const Duration(hours: 5, minutes: 30));
  return DateTime(t.year, t.month, t.day, t.hour, t.minute, t.second);
}

String dayKeyOf(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

DateTime dayOfKey(String k) {
  final p = k.split('-').map(int.parse).toList();
  return DateTime(p[0], p[1], p[2]);
}

String plusDays(String key, int n) {
  final d = dayOfKey(key);
  return dayKeyOf(DateTime(d.year, d.month, d.day + n));
}

class TEvent {
  /// yyyy-mm-dd of the event (null for text without a time).
  final String? day;

  /// "HH:MM" as written (may be an impossible time such as 25:00).
  final String? hm;

  /// Event time, null when there is no valid time.
  final DateTime? at;
  final String text;
  const TEvent({this.day, this.hm, this.at, required this.text});

  bool get isNight {
    if (hm == null) return false;
    final h = int.parse(hm!.substring(0, 2)) % 24;
    return h < 6 || h >= 18;
  }

  /// "7:30 PM" like the website's ampm().
  String get ampm => hm == null ? '' : ampmOf(hm!);
}

String ampmOf(String hm) {
  final parts = hm.split(':');
  final n = int.parse(parts[0]) % 24;
  return '${n % 12 == 0 ? 12 : n % 12}:${parts[1]}${n < 12 ? ' AM' : ' PM'}';
}

final _dayMark = RegExp(r'D\d*\s*:');
final _dayMarkFull = RegExp(r'^D(\d*)\s*:$');
final _item = RegExp(r'^(\d{1,2})(?:[:.](\d\d))?(?!\d)\s*(.*)$', dotAll: true);

/// events(r, date) from kaavarike.html.
List<TEvent> festivalEvents(Festival f, Lang lang, String dateKey) {
  final desc = lang == Lang.ml ? f.description.ml : f.description.of(lang);
  // JS: desc.split(/(D\d*\s*:)/) keeps the markers as separate parts.
  final parts = <String>[];
  var last = 0;
  for (final m in _dayMark.allMatches(desc)) {
    parts.add(desc.substring(last, m.start));
    parts.add(m[0]!);
    last = m.end;
  }
  parts.add(desc.substring(last));

  final start = dayKeyOf(f.start);
  final out = <TEvent>[];
  String? n;
  for (final p in parts) {
    final mark = _dayMarkFull.firstMatch(p);
    if (mark != null) {
      n = mark[1];
      continue;
    }
    for (final raw in p.split(RegExp(r'[;,\n]+'))) {
      final s = raw.trim();
      if (s.isEmpty) continue;
      final t = _item.firstMatch(s);
      if (t == null) {
        out.add(TEvent(text: s));
        continue;
      }
      final d = (n != null && n.isNotEmpty) ? plusDays(start, int.parse(n) - 1) : dateKey;
      final hh = int.parse(t[1]!), mm = int.parse(t[2] ?? '00');
      final hm = '${t[1]!.padLeft(2, '0')}:${t[2] ?? '00'}';
      final day = dayOfKey(d);
      final at = hh < 24 && mm < 60 ? DateTime(day.year, day.month, day.day, hh, mm) : null;
      out.add(TEvent(day: d, hm: hm, at: at, text: (t[3] ?? '').trim()));
    }
  }
  return out;
}

List<TEvent> timedEvents(List<TEvent> all) => all.where((e) => e.at != null).toList()..sort((a, b) => a.at!.compareTo(b.at!));

enum TStatus { ask, over, running, next }

class TimingStatus {
  final TStatus t;
  final TEvent? e; // running or next event
  final TEvent? n; // the one after it
  const TimingStatus(this.t, [this.e, this.n]);
}

/// status(r, k): what is on now, or comes next.
TimingStatus timingStatus(Festival f, Lang lang, String dateKey, DateTime now) {
  final tl = timedEvents(festivalEvents(f, lang, dateKey));
  if (tl.isEmpty) return const TimingStatus(TStatus.ask);
  final i = tl.indexWhere((e) {
    final nx = tl.where((x) => x.at!.isAfter(e.at!)).firstOrNull;
    final until = nx?.at ?? e.at!.add(const Duration(hours: 1));
    return until.isAfter(now);
  });
  if (i < 0) return const TimingStatus(TStatus.over);
  final e = tl[i];
  final from = now.isAfter(e.at!) ? now : e.at!;
  final n = tl.where((x) => x.at!.isAfter(from)).firstOrNull;
  return TimingStatus(!e.at!.isAfter(now) ? TStatus.running : TStatus.next, e, n);
}

enum TPhase { none, past, now, soon, later }

/// Colour class for one timeline row (line() in kaavarike.html).
TPhase phaseOf(TEvent e, List<DateTime> times, DateTime now) {
  if (e.at == null) return TPhase.none;
  final next = times.where((t) => t.isAfter(e.at!)).firstOrNull ?? e.at!.add(const Duration(hours: 1));
  if (!now.isBefore(next)) return TPhase.past;
  if (!now.isBefore(e.at!)) return TPhase.now;
  if (e.at!.difference(now) <= const Duration(minutes: 30)) return TPhase.soon;
  return TPhase.later;
}

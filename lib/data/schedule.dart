/// Day-wise timetable parsing, ported from the website's schedParse():
/// description = "plain text  D1: 18:00 Name (Type); 19:30 Name; D2: ..."
/// Descriptions without D-markers but with several "HH:MM Name;" items are
/// treated as a single untitled day.
library;

class SchedTime {
  final int? h;
  final int? m;
  final String? word; // dawn, morning, noon, evening, night, next
  const SchedTime.clock(this.h, this.m) : word = null;
  const SchedTime.word(this.word)
      : h = null,
        m = null;

  bool get isClock => h != null;

  String get clock {
    final hh = h!.toString().padLeft(2, '0');
    final mm = m!.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  String get ampm {
    final hour = h! % 12 == 0 ? 12 : h! % 12;
    final mm = m!.toString().padLeft(2, '0');
    return '$hour:$mm ${h! < 12 ? 'AM' : 'PM'}';
  }
}

class SchedItem {
  final bool note;
  final SchedTime? time;
  final String name;
  final String type;
  const SchedItem({required this.note, this.time, required this.name, this.type = ''});
}

class SchedDay {
  final int n; // 0 = untitled single day
  final List<SchedItem> items;
  const SchedDay(this.n, this.items);
}

class Schedule {
  final String plain;
  final List<SchedDay> days;
  const Schedule(this.plain, this.days);
}

const _timeWordsIn = {
  'പുലർച്ചെ': 'dawn',
  'രാവിലെ': 'morning',
  'ഉച്ചയ്ക്ക്': 'noon',
  'ഉച്ചക്ക്': 'noon',
  'വൈകുന്നേരം': 'evening',
  'വൈകീട്ട്': 'evening',
  'രാത്രി': 'night',
  'തുടർന്ന്': 'next',
};

// Any day marker starts the timetable (many festivals list from D2).
final _startRe = RegExp(r'(?:^|[\s\u200b;,.])D\s?\d{1,2}\s*:');
final _dayRe = RegExp(r'(?:^|[\s;,])D\s?(\d{1,2})\s*:');
final _clockRe = RegExp(r'^(\d{1,2})[:.](\d{2})\s*');
final _typeRe = RegExp(r'\(([^()]*)\)\s*$');

SchedItem? parseSchedItem(String txt) {
  var s = txt.trim();
  if (s.isEmpty) return null;
  var note = false;
  if (s.startsWith('*')) {
    note = true;
    s = s.substring(1).trim();
  }
  SchedTime? time;
  final m = _clockRe.firstMatch(s);
  if (m != null && int.parse(m[1]!) < 24 && int.parse(m[2]!) < 60) {
    time = SchedTime.clock(int.parse(m[1]!), int.parse(m[2]!));
    s = s.substring(m[0]!.length);
  } else {
    for (final w in _timeWordsIn.keys) {
      if (s.startsWith(w)) {
        time = SchedTime.word(_timeWordsIn[w]);
        s = s.substring(w.length).trim();
        final m2 = _clockRe.firstMatch(s);
        if (m2 != null && int.parse(m2[1]!) < 24 && int.parse(m2[2]!) < 60) {
          time = SchedTime.clock(int.parse(m2[1]!), int.parse(m2[2]!));
          s = s.substring(m2[0]!.length);
        }
        break;
      }
    }
  }
  var type = '';
  final tm = _typeRe.firstMatch(s);
  if (tm != null) {
    type = tm[1]!.trim();
    s = s.substring(0, tm.start);
  }
  s = s.trim();
  if (s.isEmpty) return null;
  return SchedItem(note: note, time: time, name: s, type: type);
}

List<SchedItem> _items(String seg) => seg
    .split(RegExp(r'[;\n]+'))
    .map(parseSchedItem)
    .whereType<SchedItem>()
    .toList();

Schedule? parseSchedule(String raw) {
  if (raw.trim().isEmpty) return null;
  final start = _startRe.firstMatch(raw);
  if (start == null) {
    // No day markers: accept "HH:MM Name; HH:MM Name" lists as one day.
    final items = _items(raw);
    final timed = items.where((i) => i.time != null).length;
    if (items.length >= 2 && timed >= 2) {
      return Schedule('', [SchedDay(0, items)]);
    }
    return Schedule(raw.trim(), const []);
  }
  final at = start.start + start[0]!.indexOf('D');
  final plain = raw.substring(0, at).trim();
  final body = raw.substring(at);
  final marks = _dayRe.allMatches(body).toList();
  final days = <SchedDay>[];
  for (var i = 0; i < marks.length; i++) {
    final from = marks[i].end;
    final to = i + 1 < marks.length ? marks[i + 1].start : body.length;
    final items = _items(body.substring(from, to));
    if (items.isNotEmpty) days.add(SchedDay(int.parse(marks[i][1]!), items));
  }
  return Schedule(plain, days);
}

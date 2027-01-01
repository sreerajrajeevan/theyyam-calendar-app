import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'csv.dart';
import 'models.dart';

const siteBase = 'https://www.theyyamcalendar.in';

/// Everything the app shows, built from the website's three data files.
class CalendarData {
  final List<Festival> festivals; // sorted by start date
  final Map<String, Theyyam> theyyams; // by key
  final Map<String, YearDay> yearDays; // by yyyy-mm-dd
  final Map<String, String> kavuSlugs;
  final DateTime? fetchedAt;

  CalendarData({
    required this.festivals,
    required this.theyyams,
    required this.yearDays,
    required this.kavuSlugs,
    this.fetchedAt,
  });

  static String dayKey(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  YearDay? yearDay(DateTime d) => yearDays[dayKey(d)];

  List<Festival> on(DateTime day) => festivals.where((f) => f.isOn(day)).toList();

  List<Festival> upcoming(DateTime today) {
    final t = DateTime(today.year, today.month, today.day);
    return festivals.where((f) => !f.end.isBefore(t)).toList();
  }

  Festival? byId(String id) {
    for (final f in festivals) {
      if (f.id == id) return f;
    }
    return null;
  }

  String kavuLink(Festival f, Lang lang) {
    final slug = kavuSlugs[f.kavuId];
    if (slug == null || slug.isEmpty) {
      return '$siteBase/?date=${dayKey(f.start)}';
    }
    final suffix = switch (lang) { Lang.ml => '-ml', Lang.hi => '-hi', Lang.en => '' };
    return '$siteBase/kavu_pages/$slug$suffix.html';
  }

  /// Today's date in Kerala (IST), whatever the phone's time zone.
  static DateTime keralaToday() {
    final ist = DateTime.now().toUtc().add(const Duration(hours: 5, minutes: 30));
    return DateTime(ist.year, ist.month, ist.day);
  }

  /// [from]: festivals that ended before this day are left out (the app shows
  /// only ongoing and upcoming festivals). Null keeps every festival.
  static CalendarData parse({
    required String dataCsv,
    required String yearCsv,
    required String slugsJson,
    DateTime? fetchedAt,
    DateTime? from,
  }) {
    final rows = parseCsvMaps(decodeCsvPayload(dataCsv));
    final festivals = <Festival>[];
    var idx = 0;
    for (final r in rows) {
      idx++;
      String g(String k) => r[k] ?? '';
      L3 l3(String base) => L3(ml: g(base), en: g('${base}_e'), hi: g('${base}_h'));
      final name = l3('kavu_name');
      // Same rows as the website (handleSuccess): Neeliyar Kottam / Parassini
      // Madappura rows only need a name; every other row needs the mandatory
      // columns and an admin-confirmed status. Unconfirmed rows stay hidden.
      final pinned = _isYes(g('neeliyar_kottam')) || _isYes(g('parassini_madappura'));
      if (pinned) {
        if (g('kavu_name').trim().isEmpty) continue;
      } else {
        if (['kavu_name', 'start_date', 'end_date', 'theyyam_list'].any((k) => g(k).trim().isEmpty)) continue;
        if (!const {'yes', 'y', 'confirmed', 'true'}.contains(g('status').trim().toLowerCase())) continue;
      }
      // Pinned rows may list their days in start_date ("2026-12-02, 05, 09").
      final dayList = pinned ? _parseDateList(g('start_date')) : null;
      final start = dayList?.first ?? _parseDate(g('start_date'));
      final end = dayList?.last ?? _parseDate(g('end_date'));
      if (start == null || end == null) continue;
      if (from != null && end.isBefore(from)) continue; // already over

      final ml = splitTheyyams(g('theyyam_list'));
      final en = splitTheyyams(g('theyyam_list_e'));
      final hi = splitTheyyams(g('theyyam_list_h'));
      final refs = <TheyyamRef>[];
      final count = en.isNotEmpty ? en.length : ml.length;
      for (var i = 0; i < count; i++) {
        final n = L3(
          ml: ml.length == count ? ml[i] : (en.isEmpty ? ml[i] : ''),
          en: en.length == count ? en[i] : '',
          hi: hi.length == count ? hi[i] : '',
        );
        final key = normKey(n.en.isNotEmpty ? n.en : n.ml);
        if (key.isEmpty || refs.any((x) => x.key == key)) continue;
        refs.add(TheyyamRef(key, n));
      }

      // Stable id (saved items and reminders survive data updates).
      var id = '${g('kavu_id').isNotEmpty ? g('kavu_id') : 'row$idx'}_${dayKey(start)}';
      while (festivals.any((f) => f.id == id)) {
        id = '${id}_b';
      }
      festivals.add(Festival(
        id: id,
        kavuId: g('kavu_id'),
        kavuName: name,
        place: l3('place'),
        district: l3('district'),
        start: start,
        end: end.isBefore(start) ? start : end,
        kollavarsham: l3('kollavarsham'),
        theyyams: refs,
        description: l3('description'),
        notice: l3('thirumuttam'),
        announcement: l3('scroll_box'),
        mapLink: g('googlemap_link'),
        contact: g('contact_no'),
        image: L3(ml: g('image_url'), en: g('image_url_en'), hi: g('image_url_hi')),
        onlyDays: dayList?.map(dayKey).toSet(),
        lat: _coord(g('lat')),
        lng: _coord(g('lng')),
        geoType: g('geo_type').trim().toLowerCase(),
      ));
    }
    festivals.sort((a, b) {
      final c = a.start.compareTo(b.start);
      return c != 0 ? c : a.kavuName.en.compareTo(b.kavuName.en);
    });

    final theyyams = <String, Theyyam>{};
    for (final f in festivals) {
      for (final t in f.theyyams) {
        final existing = theyyams[t.key];
        if (existing == null) {
          theyyams[t.key] = Theyyam(t.key, t.name, [f]);
        } else {
          existing.festivals.add(f);
        }
      }
    }

    final yearDays = <String, YearDay>{};
    for (final r in parseCsvMaps(yearCsv)) {
      final y = int.tryParse(r['gri_year'] ?? '');
      final m = _monthIndex(r['gri_month'] ?? '');
      final d = int.tryParse(r['gri_date'] ?? '');
      if (y == null || m == null || d == null) continue;
      final date = DateTime(y, m, d);
      yearDays[dayKey(date)] = YearDay(
        date: date,
        kollaYear: r['kolla_year'] ?? '',
        kollaMonth: L3(
          ml: (r['kolla_month_mal'] ?? '').trim(),
          en: (r['kolla_month_eng'] ?? '').trim(),
          hi: (r['kolla_month_hi'] ?? '').trim(),
        ),
        kollaDate: _arabicDigits(r['kolla_date'] ?? ''),
        nakshatram: L3(ml: r['naksha_mal'] ?? '', en: r['naksha_eng'] ?? '', hi: r['naksha_hi'] ?? ''),
        thithi: L3(ml: r['thithi_mal'] ?? '', en: r['thithi_eng'] ?? '', hi: r['thithi_hi'] ?? ''),
      );
    }

    Map<String, String> slugs = {};
    try {
      final j = jsonDecode(slugsJson);
      if (j is Map) slugs = j.map((k, v) => MapEntry('$k', '$v'));
    } catch (_) {}

    return CalendarData(
      festivals: festivals,
      theyyams: theyyams,
      yearDays: yearDays,
      kavuSlugs: slugs,
      fetchedAt: fetchedAt,
    );
  }

  /// Website: `parseFloat(r.lat)`, and 0 / empty means "no position".
  static double? _coord(String v) {
    final d = double.tryParse(v.trim());
    return d == null || d == 0 || d.isNaN ? null : d;
  }

  static bool _isYes(String v) => v.trim().toLowerCase() == 'yes';

  /// The website's parseDateList(): "2026-12-02, 05, 09" or "2026-12-30; 2027-01-02".
  /// Bare day numbers take the year and month of the previous full date.
  static List<DateTime>? _parseDateList(String raw) {
    final s = raw.trim();
    if (s.isEmpty || s.contains('T') || !RegExp(r'[,;]|\d\.\d').hasMatch(s)) return null;
    final out = <DateTime>[];
    int? y, m;
    for (final tok in s.split(RegExp(r'[,;.\s]+'))) {
      final full = RegExp(r'^(\d{4})-(\d{1,2})-(\d{1,2})$').firstMatch(tok);
      if (full != null) {
        y = int.parse(full[1]!);
        m = int.parse(full[2]!);
        out.add(DateTime(y, m, int.parse(full[3]!)));
      } else if (RegExp(r'^\d{1,2}$').hasMatch(tok) && y != null) {
        out.add(DateTime(y, m!, int.parse(tok)));
      }
    }
    if (out.isEmpty) return null;
    out.sort();
    return out;
  }

  static DateTime? _parseDate(String s) {
    final m = RegExp(r'^(\d{4})-(\d{1,2})-(\d{1,2})').firstMatch(s.trim());
    if (m != null) return DateTime(int.parse(m[1]!), int.parse(m[2]!), int.parse(m[3]!));
    final m2 = RegExp(r'^(\d{1,2})[/.-](\d{1,2})[/.-](\d{4})').firstMatch(s.trim());
    if (m2 != null) return DateTime(int.parse(m2[3]!), int.parse(m2[2]!), int.parse(m2[1]!));
    return null;
  }

  static int? _monthIndex(String s) {
    final k = s.trim().toLowerCase();
    if (k.isEmpty) return null;
    const names = ['jan', 'feb', 'mar', 'apr', 'may', 'jun', 'jul', 'aug', 'sep', 'oct', 'nov', 'dec'];
    for (var i = 0; i < names.length; i++) {
      if (k.startsWith(names[i])) return i + 1;
    }
    return int.tryParse(k);
  }

  static String _arabicDigits(String s) {
    const ml = '൦൧൨൩൪൫൬൭൮൯';
    return s.split('').map((c) {
      final i = ml.indexOf(c);
      return i >= 0 ? '$i' : c;
    }).join();
  }
}

/// Loads data: cached copy (or the bundled snapshot) first, then the live
/// files from theyyamcalendar.in.
class Repository {
  static const _kData = 'cache.data.csv';
  static const _kYear = 'cache.year_mapping.csv';
  static const _kSlugs = 'cache.kavu_slugs.json';
  static const _kAt = 'cache.fetched_at';

  Future<CalendarData> loadLocal() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString(_kData);
    final year = prefs.getString(_kYear);
    final slugs = prefs.getString(_kSlugs);
    final at = prefs.getInt(_kAt);
    return CalendarData.parse(
      dataCsv: data ?? await rootBundle.loadString('assets/data/data.csv'),
      yearCsv: year ?? await rootBundle.loadString('assets/data/year_mapping.csv'),
      slugsJson: slugs ?? await rootBundle.loadString('assets/data/kavu_slugs.json'),
      fetchedAt: at == null ? null : DateTime.fromMillisecondsSinceEpoch(at),
      from: CalendarData.keralaToday(),
    );
  }

  Future<CalendarData> fetchRemote() async {
    final ts = DateTime.now().millisecondsSinceEpoch;
    Future<String> get(String file) async {
      final res = await http
          .get(Uri.parse('$siteBase/$file?_=$ts'))
          .timeout(const Duration(seconds: 20));
      if (res.statusCode != 200) throw Exception('$file HTTP ${res.statusCode}');
      return utf8.decode(res.bodyBytes);
    }

    final results = await Future.wait([
      get('data.csv'),
      get('year_mapping.csv').catchError((_) => ''),
      get('kavu_slugs.json').catchError((_) => ''),
    ]);
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now();
    final parsed = CalendarData.parse(
      dataCsv: results[0],
      yearCsv: results[1].isNotEmpty ? results[1] : (prefs.getString(_kYear) ?? await rootBundle.loadString('assets/data/year_mapping.csv')),
      slugsJson: results[2].isNotEmpty ? results[2] : (prefs.getString(_kSlugs) ?? await rootBundle.loadString('assets/data/kavu_slugs.json')),
      fetchedAt: now,
      from: CalendarData.keralaToday(),
    );
    if (parsed.festivals.isEmpty) throw Exception('No festivals in data.csv');
    await prefs.setString(_kData, results[0]);
    if (results[1].isNotEmpty) await prefs.setString(_kYear, results[1]);
    if (results[2].isNotEmpty) await prefs.setString(_kSlugs, results[2]);
    await prefs.setInt(_kAt, now.millisecondsSinceEpoch);
    return parsed;
  }
}

import 'schedule.dart';

enum Lang { en, ml, hi }

extension LangX on Lang {
  String get code => name;
  String get nativeName => switch (this) {
        Lang.en => 'English',
        Lang.ml => 'മലയാളം',
        Lang.hi => 'हिन्दी',
      };
  String get englishName => switch (this) {
        Lang.en => 'English',
        Lang.ml => 'Malayalam',
        Lang.hi => 'Hindi',
      };
}

/// A text value in the three languages the website supports.
/// Malayalam is the source; English and Hindi fall back sensibly.
class L3 {
  final String ml;
  final String en;
  final String hi;
  const L3({this.ml = '', this.en = '', this.hi = ''});

  static const empty = L3();

  bool get isEmpty => ml.isEmpty && en.isEmpty && hi.isEmpty;
  bool get isNotEmpty => !isEmpty;

  String of(Lang l) {
    switch (l) {
      case Lang.ml:
        return ml.isNotEmpty ? ml : en;
      case Lang.hi:
        return hi.isNotEmpty ? hi : (en.isNotEmpty ? en : ml);
      case Lang.en:
        return en.isNotEmpty ? en : ml;
    }
  }

  String get all => '$ml $en $hi';
}

String normKey(String s) =>
    s.toLowerCase().replaceAll(RegExp(r'[\s​-‍ ]+'), '');

/// Splits a theyyam_list cell the way the website does: on commas and "/".
List<String> splitTheyyams(String raw) => raw
    .split(RegExp(r',\s*|\s*/\s*'))
    .map((s) => s.trim())
    .where((s) => s.isNotEmpty)
    .toList();

class TheyyamRef {
  final String key;
  final L3 name;
  const TheyyamRef(this.key, this.name);
}

class Festival {
  final String id;
  final String kavuId;
  final L3 kavuName;
  final L3 place;
  final L3 district;
  final DateTime start;
  final DateTime end;
  final L3 kollavarsham;
  final List<TheyyamRef> theyyams;
  final L3 description;
  final L3 notice; // thirumuttam
  final L3 announcement; // scroll_box
  final String mapLink;
  final String contact;
  final L3 image;

  Festival({
    required this.id,
    required this.kavuId,
    required this.kavuName,
    required this.place,
    required this.district,
    required this.start,
    required this.end,
    required this.kollavarsham,
    required this.theyyams,
    required this.description,
    required this.notice,
    required this.announcement,
    required this.mapLink,
    required this.contact,
    required this.image,
    this.onlyDays,
    this.lat,
    this.lng,
    this.geoType = '',
  });

  /// Kavu position from the website's lat / lng columns (Near Kavu).
  final double? lat;
  final double? lng;

  /// 'exact', 'approx', 'check' or empty; 'approx' distances get a "≈".
  final String geoType;
  bool get hasPosition => lat != null && lng != null;

  /// For rows that list their days (Neeliyar Kottam / Parassini): the day keys
  /// (yyyy-mm-dd) the festival is on. Null means every day from start to end.
  final Set<String>? onlyDays;

  int get days => onlyDays?.length ?? end.difference(start).inDays + 1;

  /// 1-based day of the festival that [day] is (for "Day 3 of 5").
  int dayNumber(DateTime day) {
    final d = DateTime(day.year, day.month, day.day);
    if (onlyDays != null) {
      String k(DateTime x) => '${x.year}-${x.month.toString().padLeft(2, '0')}-${x.day.toString().padLeft(2, '0')}';
      final list = onlyDays!.toList()..sort();
      return list.indexOf(k(d)) + 1;
    }
    return d.difference(start).inDays + 1;
  }

  /// The uploaded festival notice (poster) for this language, as a direct
  /// image URL. Mirrors the website's pickNotice() + toDirectImageUrl().
  String? noticeUrl(Lang l) {
    final raw = image.of(l).trim();
    if (raw.isEmpty) return null;
    final m = RegExp(r'/d/([a-zA-Z0-9_-]+)').firstMatch(raw) ?? RegExp(r'[?&]id=([a-zA-Z0-9_-]+)').firstMatch(raw);
    if (m != null) return 'https://drive.google.com/thumbnail?id=${m[1]}&sz=w1600';
    return raw.startsWith('http') ? raw : null;
  }

  bool isOn(DateTime day) {
    final d = DateTime(day.year, day.month, day.day);
    if (d.isBefore(start) || d.isAfter(end)) return false;
    return onlyDays == null ||
        onlyDays!.contains('${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}');
  }

  final Map<Lang, Schedule?> _sched = {};
  Schedule? schedule(Lang l) =>
      _sched.putIfAbsent(l, () => parseSchedule(description.of(l)));

  late final String searchText = normKey([
    kavuName.all,
    place.all,
    district.all,
    ...theyyams.map((t) => t.name.all),
  ].join(' '));

  /// Stable small number used to vary generated artwork per kavu.
  int get seed => kavuId.codeUnits.fold(7, (a, c) => (a * 31 + c) & 0x7fffffff);
}

class Theyyam {
  final String key;
  final L3 name;
  final List<Festival> festivals;
  Theyyam(this.key, this.name, this.festivals);

  int get seed => key.codeUnits.fold(11, (a, c) => (a * 31 + c) & 0x7fffffff);
}

class YearDay {
  final DateTime date;
  final String kollaYear;
  final L3 kollaMonth;
  final String kollaDate;
  final L3 nakshatram;
  final L3 thithi;
  const YearDay({
    required this.date,
    required this.kollaYear,
    required this.kollaMonth,
    required this.kollaDate,
    required this.nakshatram,
    required this.thithi,
  });
}

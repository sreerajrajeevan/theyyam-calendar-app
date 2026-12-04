import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:theyyam_calendar/data/csv.dart';
import 'package:theyyam_calendar/data/models.dart';
import 'package:theyyam_calendar/data/repository.dart';
import 'package:theyyam_calendar/data/schedule.dart';

void main() {
  group('csv', () {
    test('quoted fields, escaped quotes and CRLF', () {
      final rows = parseCsv('a,b,c\r\n1,"x, y","he said ""hi"""\r\n');
      expect(rows, [
        ['a', 'b', 'c'],
        ['1', 'x, y', 'he said "hi"'],
      ]);
    });

    test('decodes the base64 payload the website serves', () {
      final raw = File('assets/data/data.csv').readAsStringSync();
      final decoded = decodeCsvPayload(raw);
      expect(decoded.startsWith('kavu_id,kavu_name'), isTrue);
    });
  });

  group('schedule', () {
    test('parses day markers, times and ceremony types', () {
      final s = parseSchedule(
          'Intro text D1: 18:00 Kandanar Kelan (Vellattam); 19:30 Gulikan; D2: 04:00 Kandanar Kelan (Purapadu);')!;
      expect(s.plain, 'Intro text');
      expect(s.days.length, 2);
      expect(s.days[0].n, 1);
      expect(s.days[0].items.first.name, 'Kandanar Kelan');
      expect(s.days[0].items.first.type, 'Vellattam');
      expect(s.days[0].items.first.time!.clock, '18:00');
      expect(s.days[1].items.single.time!.ampm, '4:00 AM');
    });

    test('timetables may start from day 2', () {
      final s = parseSchedule('D2: From morning various Theyyam (Purapadu); 22:00 Kuttitheyyam; D3: 04:00 Vettakkorumakan;')!;
      expect(s.plain, '');
      expect(s.days.map((d) => d.n), [2, 3]);
      expect(s.days.first.items.first.name, 'From morning various Theyyam');
    });

    test('timed list without day markers becomes one day', () {
      final s = parseSchedule('04:00 Agni Khanda Karnan Theyyam; 09:00 Gulikan Theyyam')!;
      expect(s.days.length, 1);
      expect(s.days.first.n, 0);
      expect(s.days.first.items.length, 2);
    });

    test('plain text stays plain', () {
      final s = parseSchedule('Photography is strictly prohibited.')!;
      expect(s.days, isEmpty);
      expect(s.plain, 'Photography is strictly prohibited.');
    });
  });

  group('only festivals the website shows', () {
    const header = 'kavu_id,kavu_name,kavu_name_e,start_date,end_date,theyyam_list,theyyam_list_e,status,neeliyar_kottam,parassini_madappura';
    CalendarData parse(List<String> rows) => CalendarData.parse(
          dataCsv: [header, ...rows].join('\n'),
          yearCsv: 'date\n',
          slugsJson: '{}',
        );

    test('confirmed rows are shown, pending and incomplete rows are not', () {
      final data = parse([
        'k1,കാവ്1,Kavu 1,2026-12-05,2026-12-06,ഗുളികൻ,Gulikan,yes,,',
        'k2,കാവ്2,Kavu 2,2026-12-05,2026-12-06,ഗുളികൻ,Gulikan,,,', // pending (no status)
        'k3,കാവ്3,Kavu 3,2026-12-05,2026-12-06,ഗുളികൻ,Gulikan,no,,',
        'k4,കാവ്4,Kavu 4,2026-12-05,2026-12-06,ഗുളികൻ,Gulikan,Confirmed,,',
        'k5,കാവ്5,Kavu 5,2026-12-05,,ഗുളികൻ,Gulikan,yes,,', // no end date
        'k6,കാവ്6,Kavu 6,2026-12-05,2026-12-06,,,yes,,', // no Theyyams
        'k7,,Kavu 7,2026-12-05,2026-12-06,ഗുളികൻ,Gulikan,yes,,', // no Malayalam name
      ]);
      expect(data.festivals.map((f) => f.kavuId), ['k1', 'k4']);
    });

    test('Neeliyar Kottam / Parassini rows need no status and can list their dates', () {
      final data = parse([
        'p1,പറശ്ശിനി,Parassini,"2026-12-02, 05, 09",,,,,,yes',
        'n1,നീലിയാർ,Neeliyar,2026-12-03,2026-12-03,,,,yes,',
      ]);
      final p = data.festivals.firstWhere((f) => f.kavuId == 'p1');
      expect(p.start, DateTime(2026, 12, 2));
      expect(p.end, DateTime(2026, 12, 9));
      expect(p.isOn(DateTime(2026, 12, 5)), isTrue);
      expect(p.isOn(DateTime(2026, 12, 6)), isFalse);
      expect(data.on(DateTime(2026, 12, 3)).map((f) => f.kavuId), ['n1']);
    });

    test('festivals that are already over are left out', () {
      final data = CalendarData.parse(
        dataCsv: [
          header,
          'k1,കാവ്1,Kavu 1,2026-12-01,2026-12-02,ഗുളികൻ,Gulikan,yes,,', // over
          'k2,കാവ്2,Kavu 2,2026-12-02,2026-12-04,ഗുളികൻ,Gulikan,yes,,', // ends today
          'k3,കാവ്3,Kavu 3,2026-12-10,2026-12-11,ഗുളികൻ,Gulikan,yes,,', // upcoming
        ].join('\n'),
        yearCsv: 'date\n',
        slugsJson: '{}',
        from: DateTime(2026, 12, 4),
      );
      expect(data.festivals.map((f) => f.kavuId), ['k2', 'k3']);
    });

    test('website data of 4 Dec 2026: same festivals per day as the website', () {
      final data = CalendarData.parse(
        dataCsv: File('test/fixtures/website_data_2026-12-04.csv').readAsStringSync(),
        yearCsv: File('assets/data/year_mapping.csv').readAsStringSync(),
        slugsJson: File('assets/data/kavu_slugs.json').readAsStringSync(),
      );
      // 1,999 rows, of which 175 are confirmed or Neeliyar Kottam / Parassini rows.
      expect(data.festivals.length, 175);
      expect(data.on(DateTime(2026, 12, 4)).map((f) => f.kavuId).toSet(),
          {'kav_0004', 'kav_0011', 'kav_0012', 'kav_0014', 'kav_0013', 'kav_0002'});
      expect(data.on(DateTime(2026, 12, 10)).length, 9);
    });
  });

  test('bundled snapshot parses into festivals, theyyams and calendar days', () {
    final data = CalendarData.parse(
      dataCsv: File('assets/data/data.csv').readAsStringSync(),
      yearCsv: File('assets/data/year_mapping.csv').readAsStringSync(),
      slugsJson: File('assets/data/kavu_slugs.json').readAsStringSync(),
    );
    expect(data.festivals.length, greaterThan(100));
    expect(data.theyyams.containsKey('gulikan'), isTrue);
    expect(data.yearDay(DateTime(2026, 12, 17))!.kollaMonth.en, 'Dhanu');
    final f = data.festivals.firstWhere((f) => f.kavuId == 'kav_0003');
    expect(f.kavuName.of(Lang.en), startsWith('Payyan Valappu'));
    expect(data.kavuLink(f, Lang.ml), endsWith('-ml.html'));
    expect(f.schedule(Lang.en)!.days, isNotEmpty);
  });

  test('notice links: Drive share links become direct image URLs', () {
    final data = CalendarData.parse(
      dataCsv: File('assets/data/data.csv').readAsStringSync(),
      yearCsv: File('assets/data/year_mapping.csv').readAsStringSync(),
      slugsJson: File('assets/data/kavu_slugs.json').readAsStringSync(),
    );
    final withNotice = data.festivals.where((f) => f.noticeUrl(Lang.ml) != null).toList();
    expect(withNotice, isNotEmpty);
    expect(withNotice.first.noticeUrl(Lang.en), startsWith('https://'));
  });
}

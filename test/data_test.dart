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

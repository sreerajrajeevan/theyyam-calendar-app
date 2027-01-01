import 'package:flutter_test/flutter_test.dart';
import 'package:theyyam_calendar/data/models.dart';
import 'package:theyyam_calendar/data/repository.dart';
import 'package:theyyam_calendar/data/timeline.dart';
import 'package:theyyam_calendar/services/near.dart';

const _header = 'kavu_id,kavu_name,kavu_name_e,place,district,start_date,end_date,theyyam_list,theyyam_list_e,'
    'description,status,lat,lng,geo_type';

Festival _festival(String row) => CalendarData.parse(
      dataCsv: '$_header\n$row',
      yearCsv: 'date\n',
      slugsJson: '{}',
    ).festivals.single;

void main() {
  group('Near Kavu timings (kaavarike.html events / status)', () {
    final f = _festival('k1,കാവ്,Kavu,സ്ഥലം,കണ്ണൂർ,2026-12-30,2026-12-31,ഗുളികൻ,Gulikan,'
        '"D1: 18:00 Vellattam; 23:30 Gulikan; D2: 04:00 Thottam",yes,11.87,75.37,exact');

    test('day markers give each time its date', () {
      final e = timedEvents(festivalEvents(f, Lang.ml, '2026-12-30'));
      expect(e.map((x) => '${x.day} ${x.hm} ${x.text}'), [
        '2026-12-30 18:00 Vellattam',
        '2026-12-30 23:30 Gulikan',
        '2026-12-31 04:00 Thottam',
      ]);
      expect(e.first.ampm, '6:00 PM');
      expect(e.first.isNight, isTrue);
    });

    test('times without a day marker belong to the chosen day; plain text stays text', () {
      final g = _festival('k2,കാവ്,Kavu,സ്ഥലം,കണ്ണൂർ,2027-01-01,2027-01-02,ഗുളികൻ,Gulikan,'
          '"19:30 Kodiyettam; Annadanam",yes,,,');
      final e = festivalEvents(g, Lang.ml, '2027-01-02');
      expect(e.first.day, '2027-01-02');
      expect(e.first.at, DateTime(2027, 1, 2, 19, 30));
      expect(e.last.at, isNull);
      expect(e.last.text, 'Annadanam');
    });

    test('now / next / over / ask', () {
      var s = timingStatus(f, Lang.ml, '2026-12-30', DateTime(2026, 12, 30, 18, 30));
      expect(s.t, TStatus.running);
      expect(s.e!.text, 'Vellattam');
      expect(s.n!.text, 'Gulikan');

      s = timingStatus(f, Lang.ml, '2026-12-30', DateTime(2026, 12, 30, 17, 0));
      expect(s.t, TStatus.next);
      expect(s.e!.text, 'Vellattam');

      // The last one counts as running for an hour, then it is over.
      expect(timingStatus(f, Lang.ml, '2026-12-31', DateTime(2026, 12, 31, 4, 45)).t, TStatus.running);
      expect(timingStatus(f, Lang.ml, '2026-12-31', DateTime(2026, 12, 31, 5, 30)).t, TStatus.over);

      final none = _festival('k3,കാവ്,Kavu,സ്ഥലം,കണ്ണൂർ,2026-12-30,2026-12-30,ഗുളികൻ,Gulikan,,yes,,,');
      expect(timingStatus(none, Lang.ml, '2026-12-30', DateTime(2026, 12, 30, 12)).t, TStatus.ask);
    });

    test('timeline colours: past, now, within 30 min, later', () {
      final e = timedEvents(festivalEvents(f, Lang.ml, '2026-12-30'));
      final times = e.map((x) => x.at!).toList();
      final now = DateTime(2026, 12, 30, 23, 5);
      expect(e.map((x) => phaseOf(x, times, now)), [TPhase.now, TPhase.soon, TPhase.later]);
      expect(phaseOf(e.first, times, DateTime(2026, 12, 30, 23, 40)), TPhase.past);
    });
  });

  group('Near Kavu distance', () {
    test('lat / lng / geo_type are read; 0 or empty means no position', () {
      final f = _festival('k1,കാവ്,Kavu,സ്ഥലം,കണ്ണൂർ,2026-12-30,2026-12-30,ഗുളികൻ,Gulikan,,yes,11.98282044,75.40231751,exact');
      expect(f.lat, closeTo(11.98282, 1e-5));
      expect(f.lng, closeTo(75.40232, 1e-5));
      expect(f.geoType, 'exact');
      final g = _festival('k2,കാവ്,Kavu,സ്ഥലം,കണ്ണൂർ,2026-12-30,2026-12-30,ഗുളികൻ,Gulikan,,yes,0,,');
      expect(g.hasPosition, isFalse);
      expect(straightKm(11.9, 75.4, g), isNull);
    });

    test('straight-line distance (Kannur town to Payyannur, about 31 km)', () {
      final f = _festival('k1,കാവ്,Kavu,പയ്യന്നൂർ,കണ്ണൂർ,2026-12-30,2026-12-30,ഗുളികൻ,Gulikan,,yes,12.1040,75.2044,exact');
      expect(straightKm(11.8745, 75.3704, f), inInclusiveRange(28, 34));
    });
  });

  group('live updates (normLive)', () {
    test('accepted and rejected reports', () {
      final ok = LiveUpdate.parse({'kavu_id': 'kav_1', 'ritual': '7.30', 'status': 'Started', 'updated_at': '2027-01-01T14:00:00Z'});
      expect(ok!.status, LiveState.started);
      expect(ok.ritual, '07:30');
      expect(LiveUpdate.parse({'kavu_id': 'kav_1', 'status': 'late', 'delay_min': '0', 'updated_at': '2027-01-01T14:00:00Z'}), isNull);
      expect(LiveUpdate.parse({'kavu_id': 'kav_1', 'status': 'late', 'delay_min': '20', 'updated_at': '2027-01-01T14:00:00Z'})!.delay, 20);
      expect(LiveUpdate.parse({'kavu_id': 'kav_1', 'status': 'maybe', 'updated_at': '2027-01-01T14:00:00Z'}), isNull);
    });
  });
}

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:theyyam_calendar/data/models.dart';
import 'package:theyyam_calendar/data/repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'syncs the website files and retains the calendar after an outage',
    () async {
      SharedPreferences.setMockInitialValues({});
      final fetchedPaths = <String>[];
      final sourceDir =
          Platform.environment['TC_TEST_DATA_DIR'] ?? 'assets/data';
      final date = CalendarData.dayKey(CalendarData.keralaToday());
      final dataCsv =
          'kavu_id,kavu_name,kavu_name_e,start_date,end_date,theyyam_list,status\n'
          'kav_0003,പയ്യൻ വളപ്പ്,Payyan Valappu,$date,$date,തെയ്യം,yes\n';
      final responses = MockClient((request) async {
        expect(request.url.host, Uri.parse(siteBase).host);
        final file = request.url.pathSegments.single;
        fetchedPaths.add(file);
        return http.Response.bytes(
          utf8.encode(file == 'data.csv'
              ? dataCsv
              : File('$sourceDir/$file').readAsStringSync()),
          200,
        );
      });

      final repository = Repository();
      final bundled = await repository.loadLocal();
      expect(bundled.fetchedAt, isNull);

      final remote = await http.runWithClient(
        repository.fetchRemote,
        () => responses,
      );
      expect(
        fetchedPaths,
        unorderedEquals(['data.csv', 'year_mapping.csv', 'kavu_slugs.json']),
      );
      expect(remote.festivals, hasLength(1));
      final festival = remote.festivals.firstWhere(
        (f) => f.kavuId == 'kav_0003',
      );
      expect(festival.kavuName.of(Lang.en), startsWith('Payyan Valappu'));
      expect(festival.kavuName.of(Lang.ml), isNotEmpty);
      expect(remote.kavuLink(festival, Lang.ml), endsWith('-ml.html'));
      expect(remote.yearDay(DateTime(2026, 12, 17)), isNotNull);

      final unavailable = MockClient((_) async => http.Response('', 503));
      await expectLater(
        http.runWithClient(repository.fetchRemote, () => unavailable),
        throwsException,
      );
      final cached = await Repository().loadLocal();
      expect(
        cached.festivals.map((f) => f.id),
        remote.festivals.map((f) => f.id),
      );
      expect(cached.yearDay(DateTime(2026, 12, 17)), isNotNull);
      expect(cached.fetchedAt, isNotNull);
    },
  );
}

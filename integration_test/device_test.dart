// On-device checks, run on an Android emulator by .github/workflows/device-test.yml:
//  1. the app downloads the live festival data from theyyamcalendar.in
//  2. "Remind me" schedules reminders, and a scheduled reminder really shows up
//     in the notification shade.
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:theyyam_calendar/data/models.dart';
import 'package:theyyam_calendar/data/repository.dart';
import 'package:theyyam_calendar/services/notifications.dart';
import 'package:timezone/timezone.dart' as tz;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late List<Festival> live;

  testWidgets('downloads live data from the website', (tester) async {
    final data = await Repository().fetchRemote();
    live = data.festivals;
    final bundled = CalendarData.parse(
      dataCsv: await rootBundle.loadString('assets/data/data.csv'),
      yearCsv: await rootBundle.loadString('assets/data/year_mapping.csv'),
      slugsJson: await rootBundle.loadString('assets/data/kavu_slugs.json'),
    );
    // ignore: avoid_print
    print('RESULT live_festivals=${live.length} bundled_festivals=${bundled.festivals.length}');
    expect(live, isNotEmpty);
  });

  testWidgets('Remind me schedules the chosen reminders', (tester) async {
    final n = Notifications.instance;
    await n.init();
    final now = DateTime.now();
    final f = live.firstWhere((f) => f.start.isAfter(now.add(const Duration(days: 8))));
    final count = await n.schedule(f, ReminderWhen.values.toSet(),
        title: f.kavuName.en.isNotEmpty ? f.kavuName.en : f.kavuName.ml, body: (w) => 'Reminder ${w.name}');
    final pending = await n.pending();
    // ignore: avoid_print
    print('RESULT scheduled=$count pending=${pending.length} festival=${f.id}');
    expect(count, 3);
    expect(pending.length, greaterThanOrEqualTo(3));
    await n.cancel(f);
    expect((await n.pending()).length, 0);
  });

  testWidgets('a scheduled reminder appears in the notification shade', (tester) async {
    final n = Notifications.instance;
    await n.init();
    final at = tz.TZDateTime.now(n.ist).add(const Duration(seconds: 70));
    await n.scheduleAt(424242, 'Theyyam Calendar test', 'This reminder was scheduled 70 seconds earlier', at);
    final start = DateTime.now();
    var shown = false;
    while (DateTime.now().difference(start) < const Duration(minutes: 8)) {
      await Future<void>.delayed(const Duration(seconds: 10));
      final active = await n.active();
      if (active.any((a) => a.id == 424242)) {
        shown = true;
        break;
      }
    }
    final secs = DateTime.now().difference(start).inSeconds;
    // ignore: avoid_print
    print('RESULT notification_shown=$shown after_seconds=$secs');
    expect(shown, isTrue);
  }, timeout: const Timeout(Duration(minutes: 10)));
}

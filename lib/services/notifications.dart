import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart' show Color;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../data/models.dart';

enum ReminderWhen { weekBefore, twoDaysBefore, onTheDay }

/// Local festival reminders (Android). Times are in Kerala time (IST).
class Notifications {
  Notifications._();
  static final instance = Notifications._();

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;
  late tz.Location _ist;

  bool get supported => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<void> init() async {
    if (!supported || _ready) return;
    tzdata.initializeTimeZones();
    _ist = tz.getLocation('Asia/Kolkata');
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@drawable/ic_stat_notify'),
    );
    await _plugin.initialize(settings);
    _ready = true;
  }

  Future<bool> requestPermission() async {
    if (!supported) return false;
    await init();
    final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    final granted = await android?.requestNotificationsPermission();
    return granted ?? true;
  }

  // String.hashCode is not stable between app runs, so use our own hash.
  int _id(Festival f, ReminderWhen w) =>
      (f.id.codeUnits.fold<int>(17, (a, c) => (a * 31 + c) & 0x0fffffff)) * 4 + w.index;

  /// Schedules the chosen reminders. Returns how many were in the future.
  Future<int> schedule(Festival f, Set<ReminderWhen> whens, {required String title, required String Function(ReminderWhen) body}) async {
    if (!supported) return 0;
    await init();
    await cancel(f);
    var count = 0;
    for (final w in whens) {
      final day = switch (w) {
        ReminderWhen.weekBefore => f.start.subtract(const Duration(days: 7)),
        ReminderWhen.twoDaysBefore => f.start.subtract(const Duration(days: 2)),
        ReminderWhen.onTheDay => f.start,
      };
      final when = tz.TZDateTime(_ist, day.year, day.month, day.day, 7);
      if (when.isBefore(tz.TZDateTime.now(_ist))) continue;
      await scheduleAt(_id(f, w), title, body(w), when, payload: f.id);
      count++;
    }
    return count;
  }

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'festival_reminders',
      'Festival reminders',
      channelDescription: 'Reminders for saved Theyyam festivals',
      importance: Importance.high,
      priority: Priority.high,
      icon: 'ic_stat_notify',
      color: Color(0xFFE2301F),
    ),
  );

  /// Low-level scheduling, shared by [schedule] and the on-device test.
  Future<void> scheduleAt(int id, String title, String body, tz.TZDateTime when, {String? payload}) async {
    await init();
    await _plugin.zonedSchedule(
      id,
      title,
      body,
      when,
      _details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      payload: payload,
    );
  }

  tz.Location get ist => _ist;

  Future<List<PendingNotificationRequest>> pending() async {
    await init();
    return _plugin.pendingNotificationRequests();
  }

  Future<List<ActiveNotification>> active() async {
    await init();
    return _plugin.getActiveNotifications();
  }

  Future<void> cancel(Festival f) async {
    if (!supported) return;
    await init();
    for (final w in ReminderWhen.values) {
      await _plugin.cancel(_id(f, w));
    }
  }
}

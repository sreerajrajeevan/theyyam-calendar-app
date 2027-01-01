/// Near Kavu services, ported from the website's kaavarike.html:
/// current location (never stored), straight-line distance, road distance and
/// driving time from the public OSRM server, and the live ritual updates that
/// temple volunteers post through the website's Apps Script.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;

import '../data/models.dart';
import '../data/timeline.dart';

// ---------------------------------------------------------------- location

enum LocError { off, denied, failed }

class LocResult {
  final double? lat, lng;
  final LocError? error;
  const LocResult.ok(this.lat, this.lng) : error = null;
  const LocResult.fail(this.error)
      : lat = null,
        lng = null;
  bool get ok => error == null;
}

/// Reads the current position every time (the website never keeps it either).
Future<LocResult> currentLocation() async {
  try {
    if (!await Geolocator.isLocationServiceEnabled()) return const LocResult.fail(LocError.off);
    var p = await Geolocator.checkPermission();
    if (p == LocationPermission.denied) p = await Geolocator.requestPermission();
    if (p == LocationPermission.denied || p == LocationPermission.deniedForever) {
      return const LocResult.fail(LocError.denied);
    }
    final pos = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, timeLimit: Duration(seconds: 20)),
    );
    return LocResult.ok(pos.latitude, pos.longitude);
  } catch (_) {
    return const LocResult.fail(LocError.failed);
  }
}

/// km() in kaavarike.html: haversine, earth diameter 12742 km.
double? straightKm(double? myLat, double? myLng, Festival f) {
  if (myLat == null || myLng == null || !f.hasPosition) return null;
  const r = math.pi / 180;
  final a = f.lat!, b = f.lng!;
  final x = math.pow(math.sin((a - myLat) * r / 2), 2) +
      math.cos(a * r) * math.cos(myLat * r) * math.pow(math.sin((b - myLng) * r / 2), 2);
  return 12742 * math.asin(math.sqrt(x));
}

// ---------------------------------------------------------------- roads

/// Road distance and driving time, asked from router.project-osrm.org like the
/// website does: up to 80 kavus per request, at most one request a second.
class Roads extends ChangeNotifier {
  final Map<String, double?> km = {};
  final Map<String, double?> seconds = {};
  bool _busy = false;

  static String keyOf(Festival f) => '${f.lng},${f.lat}';

  void clear() {
    km.clear();
    seconds.clear();
  }

  double? kmFor(Festival f) => km[keyOf(f)];
  double? secondsFor(Festival f) => seconds[keyOf(f)];

  Future<void> fetch(double myLat, double myLng, Iterable<Festival> list) async {
    if (_busy) return;
    final need = {for (final f in list) if (f.hasPosition) keyOf(f)}.where((k) => !km.containsKey(k)).take(80).toList();
    if (need.isEmpty) return;
    _busy = true;
    var got = false;
    try {
      final coords = ['${myLng.toStringAsFixed(4)},${myLat.toStringAsFixed(4)}', ...need].join(';');
      final res = await http
          .get(Uri.parse('https://router.project-osrm.org/table/v1/driving/$coords?sources=0&annotations=distance,duration'))
          .timeout(const Duration(seconds: 15));
      final j = jsonDecode(res.body) as Map<String, dynamic>;
      if (j['code'] == 'Ok') {
        final d = (j['distances'] as List).first as List;
        final t = (j['durations'] as List).first as List;
        for (var i = 0; i < need.length; i++) {
          final m = d[i + 1];
          km[need[i]] = m == null ? null : (m as num) / 1000;
          seconds[need[i]] = t[i + 1] == null ? null : (t[i + 1] as num).toDouble();
        }
        got = true;
      }
    } catch (_) {
      // Straight-line distance stays on screen.
    }
    await Future<void>.delayed(const Duration(milliseconds: 1100));
    _busy = false;
    if (got) notifyListeners();
  }
}

// ---------------------------------------------------------------- live

const liveApi =
    'https://script.google.com/macros/s/AKfycbyQTfSgfBaM_7rziDdYzVXlE6Y9-89MISo93WHviLzSimbx6yy_3JHIl71mhbdKJUgj/exec';

enum LiveState { late, started, done }

class LiveUpdate {
  final String kavuId;
  final String ritual; // "HH:MM" or '' for the whole festival
  final LiveState status;
  final int delay; // minutes, for late
  final DateTime updated; // UTC
  const LiveUpdate(this.kavuId, this.ritual, this.status, this.delay, this.updated);

  /// normLive() in kaavarike.html.
  static LiveUpdate? parse(Map<String, dynamic> x) {
    final s = '${x['status'] ?? ''}'.trim().toLowerCase();
    final st = RegExp(r'^(late|delay|delayed|വൈകും)$').hasMatch(s)
        ? LiveState.late
        : RegExp(r'^(started|start|began|തുടങ്ങി)$').hasMatch(s)
            ? LiveState.started
            : RegExp(r'^(done|finished|over|ended|കഴിഞ്ഞു)$').hasMatch(s)
                ? LiveState.done
                : null;
    final upd = DateTime.tryParse('${x['updated_at'] ?? ''}');
    final m = RegExp(r'^(\d{1,2})[:.](\d{2})').firstMatch('${x['ritual'] ?? ''}'.trim());
    final delay = math.max(0, int.tryParse('${x['delay_min'] ?? ''}') ?? 0);
    if (st == null || upd == null || (st == LiveState.late && delay == 0)) return null;
    return LiveUpdate('${x['kavu_id'] ?? ''}'.trim(), m == null ? '' : '${m[1]!.padLeft(2, '0')}:${m[2]}', st, delay,
        upd.toUtc());
  }
}

/// Polls the live feed every 5 minutes while something is listening.
class LiveFeed extends ChangeNotifier {
  LiveFeed._();
  static final instance = LiveFeed._();

  List<LiveUpdate> _live = const [];
  Timer? _timer;
  int _users = 0;

  void attach() {
    _users++;
    if (_users == 1) {
      refresh();
      _timer = Timer.periodic(const Duration(minutes: 5), (_) => refresh());
    }
  }

  void detach() {
    _users = math.max(0, _users - 1);
    if (_users == 0) {
      _timer?.cancel();
      _timer = null;
    }
  }

  Future<void> refresh() async {
    try {
      final res = await http
          .get(Uri.parse('$liveApi?action=live&_=${DateTime.now().millisecondsSinceEpoch}'))
          .timeout(const Duration(seconds: 20));
      final j = jsonDecode(res.body);
      if (j is! Map || j['live'] is! List) return;
      _live = [
        for (final x in j['live'] as List)
          if (x is Map<String, dynamic>) LiveUpdate.parse(x),
      ].whereType<LiveUpdate>().toList();
      notifyListeners();
    } catch (_) {}
  }

  /// liveFor(r, k): newest report per ritual, only today and at most 5 hours old.
  List<LiveUpdate> forFestival(Festival f, String dateKey) {
    final nowUtc = DateTime.now().toUtc();
    if (dateKey != dayKeyOf(keralaNow()) || f.kavuId.isEmpty) return const [];
    final seen = <String>{};
    final list = _live
        .where((x) =>
            x.kavuId == f.kavuId &&
            nowUtc.difference(x.updated) <= const Duration(hours: 5) &&
            !x.updated.isAfter(nowUtc.add(const Duration(minutes: 5))))
        .toList()
      ..sort((a, b) => b.updated.compareTo(a.updated));
    return [for (final x in list) if (seen.add(x.ritual)) x];
  }
}

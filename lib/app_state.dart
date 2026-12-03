import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data/models.dart';
import 'data/repository.dart';
import 'i18n.dart';

enum SyncState { idle, syncing, updated, offline }

class AppState extends ChangeNotifier with WidgetsBindingObserver {
  final Repository repo;
  AppState(this.repo);

  /// Website data is fetched on launch, on pull-to-refresh, and again when the
  /// app comes back to the foreground if the last check is older than this.
  static const refreshAfter = Duration(minutes: 30);
  DateTime? _lastCheck;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed || sync == SyncState.syncing) return;
    final last = _lastCheck;
    if (last == null || DateTime.now().difference(last) > refreshAfter) {
      unawaited(refresh());
    }
  }

  CalendarData? data;
  SyncState sync = SyncState.idle;
  Lang lang = Lang.en;
  bool firstRun = true;
  final Set<String> savedFestivals = {};
  final Set<String> savedTheyyams = {};
  final Map<String, Set<int>> reminders = {}; // festival id -> ReminderWhen indices

  S get s => S(lang);

  /// Today's date in Kerala, regardless of the phone's time zone.
  DateTime get today {
    final ist = DateTime.now().toUtc().add(const Duration(hours: 5, minutes: 30));
    return DateTime(ist.year, ist.month, ist.day);
  }

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final code = prefs.getString('lang');
    firstRun = code == null;
    lang = Lang.values.firstWhere((l) => l.code == code, orElse: () => Lang.en);
    savedFestivals.addAll(prefs.getStringList('saved.festivals') ?? const []);
    savedTheyyams.addAll(prefs.getStringList('saved.theyyams') ?? const []);
    for (final e in prefs.getStringList('reminders') ?? const <String>[]) {
      final parts = e.split('|');
      if (parts.length == 2) {
        reminders[parts[0]] = parts[1].split(',').where((x) => x.isNotEmpty).map(int.parse).toSet();
      }
    }
    data = await repo.loadLocal();
    notifyListeners();
    WidgetsBinding.instance.addObserver(this);
    unawaited(refresh());
  }

  Future<void> refresh() async {
    _lastCheck = DateTime.now();
    sync = SyncState.syncing;
    notifyListeners();
    try {
      data = await repo.fetchRemote();
      sync = SyncState.updated;
    } catch (_) {
      sync = SyncState.offline;
    }
    notifyListeners();
  }

  Future<void> setLang(Lang l) async {
    lang = l;
    firstRun = false;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('lang', l.code);
  }

  bool isSaved(Festival f) => savedFestivals.contains(f.id);
  bool isTheyyamSaved(String key) => savedTheyyams.contains(key);

  Future<bool> toggleSaved(Festival f) async {
    final now = !savedFestivals.remove(f.id);
    if (now) savedFestivals.add(f.id);
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('saved.festivals', savedFestivals.toList());
    return now;
  }

  Future<bool> toggleTheyyam(String key) async {
    final now = !savedTheyyams.remove(key);
    if (now) savedTheyyams.add(key);
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('saved.theyyams', savedTheyyams.toList());
    return now;
  }

  Set<int> remindersFor(Festival f) => reminders[f.id] ?? const {};

  Future<void> setReminders(Festival f, Set<int> whens) async {
    if (whens.isEmpty) {
      reminders.remove(f.id);
    } else {
      reminders[f.id] = whens;
    }
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
        'reminders', reminders.entries.map((e) => '${e.key}|${e.value.join(',')}').toList());
  }
}

/// Makes [AppState] available to the widget tree.
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child}) : super(notifier: state);

  static AppState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;

  static AppState read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AppScope>()!.notifier!;
}

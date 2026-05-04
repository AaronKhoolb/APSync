import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/event_override.dart';
import '../models/timetable_entry.dart';
import '../models/user_settings.dart';

class StorageService {
  static const _keyIntake = 'intake';
  static const _keyGroupings = 'groupings';
  static const _keyCalendarId = 'calendarId';
  static const _keyCalendarName = 'calendarName';
  static const _keyLastSyncedAt = 'lastSyncedAt';
  static const _keyNotifications = 'notificationsEnabled';
  static const _keyBackgroundSync = 'backgroundSyncEnabled';
  static const _keyCachedTimetable = 'cachedTimetable';
  static const _keyOnboardingDone = 'onboardingDone';
  static const _keyAutoDeletePast = 'autoDeletePastEvents';
  static const _keyReminderMinutes = 'reminderMinutes'; // legacy: single int
  static const _keyReminderMinutesList = 'reminderMinutesList';
  static const _keyApiUrl = 'apiUrl';
  static const _keyColorOverrides = 'moduleColorOverrides';
  static const _keyEventOverrides = 'eventOverrides';

  late SharedPreferences _prefs;

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }


  UserSettings loadSettings() {
    final groupingsJson = _prefs.getStringList(_keyGroupings) ?? [];
    final lastSyncMs = _prefs.getInt(_keyLastSyncedAt);

    return UserSettings(
      intake: _prefs.getString(_keyIntake) ?? '',
      selectedGroupings: groupingsJson.toSet(),
      calendarId: _prefs.getString(_keyCalendarId) ?? '',
      calendarName: _prefs.getString(_keyCalendarName) ?? '',
      lastSyncedAt:
          lastSyncMs != null ? DateTime.fromMillisecondsSinceEpoch(lastSyncMs) : null,
      notificationsEnabled: _prefs.getBool(_keyNotifications) ?? true,
      backgroundSyncEnabled: _prefs.getBool(_keyBackgroundSync) ?? true,
      autoDeletePastEvents: _prefs.getBool(_keyAutoDeletePast) ?? false,
      reminderMinutes: _loadReminderMinutes(),
      apiUrl: _prefs.getString(_keyApiUrl) ?? UserSettings.defaultApiUrl,
      moduleColorOverrides: _loadColorOverrides(),
      eventOverrides: _loadEventOverrides(),
    );
  }

  List<int> _loadReminderMinutes() {
    final list = _prefs.getStringList(_keyReminderMinutesList);
    if (list != null) {
      return list
          .map(int.tryParse)
          .whereType<int>()
          .where((m) => m > 0)
          .toList()
        ..sort();
    }
    // Migrate from legacy single-int storage.
    try {
      final legacy = _prefs.getInt(_keyReminderMinutes);
      if (legacy != null && legacy > 0) return [legacy];
    } catch (_) {
      // Wrong type stored under the legacy key — ignore.
    }
    return const [];
  }

  Map<String, int> _loadColorOverrides() {
    final raw = _prefs.getString(_keyColorOverrides);
    if (raw == null) return const {};
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return decoded.map((k, v) => MapEntry(k, (v as num).toInt()));
    } catch (_) {
      return const {};
    }
  }

  Map<String, EventOverride> _loadEventOverrides() {
    final raw = _prefs.getString(_keyEventOverrides);
    if (raw == null) return const {};
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return decoded.map(
        (k, v) => MapEntry(
          k,
          EventOverride.fromJson(v as Map<String, dynamic>),
        ),
      );
    } catch (_) {
      return const {};
    }
  }

  Future<void> saveSettings(UserSettings settings) async {
    await Future.wait([
      _prefs.setString(_keyIntake, settings.intake),
      _prefs.setStringList(_keyGroupings, settings.selectedGroupings.toList()),
      _prefs.setString(_keyCalendarId, settings.calendarId),
      _prefs.setString(_keyCalendarName, settings.calendarName),
      _prefs.setBool(_keyNotifications, settings.notificationsEnabled),
      _prefs.setBool(_keyBackgroundSync, settings.backgroundSyncEnabled),
      _prefs.setBool(_keyAutoDeletePast, settings.autoDeletePastEvents),
      _prefs.setStringList(
        _keyReminderMinutesList,
        settings.reminderMinutes.map((m) => m.toString()).toList(),
      ),
      _prefs.remove(_keyReminderMinutes),
      _prefs.setString(_keyApiUrl, settings.apiUrl),
      _prefs.setString(
          _keyColorOverrides, jsonEncode(settings.moduleColorOverrides)),
      _prefs.setString(
        _keyEventOverrides,
        jsonEncode(
          settings.eventOverrides.map((k, v) => MapEntry(k, v.toJson())),
        ),
      ),
    ]);
    if (settings.lastSyncedAt != null) {
      await _prefs.setInt(
          _keyLastSyncedAt, settings.lastSyncedAt!.millisecondsSinceEpoch);
    }
  }

  Future<void> saveLastSyncedAt(DateTime dt) async {
    await _prefs.setInt(_keyLastSyncedAt, dt.millisecondsSinceEpoch);
  }

  bool get isOnboardingDone => _prefs.getBool(_keyOnboardingDone) ?? false;

  Future<void> setOnboardingDone() async {
    await _prefs.setBool(_keyOnboardingDone, true);
  }


  Future<void> cacheTimetable(List<TimetableEntry> newEntries) async {
    final existing = loadCachedTimetable() ?? [];

    final map = <String, TimetableEntry>{};
    for (final e in existing) {
      map['${e.intake}|${e.grouping}|${e.calendarEventId}'] = e;
    }
    for (final e in newEntries) {
      map['${e.intake}|${e.grouping}|${e.calendarEventId}'] = e;
    }

    final merged = map.values.toList();
    final json = jsonEncode(merged.map((e) => e.toJson()).toList());
    await _prefs.setString(_keyCachedTimetable, json);
  }

  List<TimetableEntry>? loadCachedTimetable() {
    final raw = _prefs.getString(_keyCachedTimetable);
    if (raw == null) return null;

    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .cast<Map<String, dynamic>>()
          .map(TimetableEntry.fromJson)
          .toList();
    } catch (_) {
      return null;
    }
  }
}

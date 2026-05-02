import 'package:flutter/foundation.dart';

import 'event_override.dart';
import 'timetable_entry.dart';

@immutable
class UserSettings {
  const UserSettings({
    this.intake = '',
    this.selectedGroupings = const {},
    this.calendarId = '',
    this.calendarName = '',
    this.lastSyncedAt,
    this.notificationsEnabled = true,
    this.backgroundSyncEnabled = true,
    this.autoDeletePastEvents = false,
    this.reminderMinutes,
    this.apiUrl = defaultApiUrl,
    this.moduleColorOverrides = const {},
    this.eventOverrides = const {},
  });

  static const defaultApiUrl =
      'https://s3-ap-southeast-1.amazonaws.com/open-ws/weektimetable';

  final String intake;
  final Set<String> selectedGroupings;
  final String calendarId;
  final String calendarName;
  final DateTime? lastSyncedAt;
  final bool notificationsEnabled;
  final bool backgroundSyncEnabled;
  final bool autoDeletePastEvents;
  /// Minutes before each class to fire a calendar reminder. Null means off.
  final int? reminderMinutes;
  final String apiUrl;

  /// User-picked color swatch index per module base name.
  /// Modules without an entry fall back to a hash-based default.
  final Map<String, int> moduleColorOverrides;

  /// Per-class-instance overrides (date/time/room/lecturer), keyed by the
  /// original [TimetableEntry.calendarEventId]. Used for cases like a
  /// lecturer verbally announcing a reschedule.
  final Map<String, EventOverride> eventOverrides;

  bool get isOnboardingComplete =>
      intake.isNotEmpty && selectedGroupings.isNotEmpty && calendarId.isNotEmpty;

  /// True if [entry] belongs to the user's selected intake + groupings.
  bool matches(TimetableEntry entry) {
    if (entry.intake != intake) return false;
    if (selectedGroupings.isEmpty) return true;
    return selectedGroupings.contains(entry.grouping.toUpperCase());
  }

  UserSettings copyWith({
    String? intake,
    Set<String>? selectedGroupings,
    String? calendarId,
    String? calendarName,
    DateTime? lastSyncedAt,
    bool? notificationsEnabled,
    bool? backgroundSyncEnabled,
    bool? autoDeletePastEvents,
    Object? reminderMinutes = _sentinel,
    String? apiUrl,
    Map<String, int>? moduleColorOverrides,
    Map<String, EventOverride>? eventOverrides,
  }) {
    return UserSettings(
      intake: intake ?? this.intake,
      selectedGroupings: selectedGroupings ?? this.selectedGroupings,
      calendarId: calendarId ?? this.calendarId,
      calendarName: calendarName ?? this.calendarName,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      backgroundSyncEnabled: backgroundSyncEnabled ?? this.backgroundSyncEnabled,
      autoDeletePastEvents: autoDeletePastEvents ?? this.autoDeletePastEvents,
      reminderMinutes: reminderMinutes == _sentinel
          ? this.reminderMinutes
          : reminderMinutes as int?,
      apiUrl: apiUrl ?? this.apiUrl,
      moduleColorOverrides: moduleColorOverrides ?? this.moduleColorOverrides,
      eventOverrides: eventOverrides ?? this.eventOverrides,
    );
  }
}

const _sentinel = Object();

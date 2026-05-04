import 'package:device_calendar/device_calendar.dart';
import '../models/timetable_entry.dart';

/// Unique marker to identify APSync events.
const _eventMarker = '── APSync ──';
const _eventMarkerKey = 'apsync-id:';
const _classTimezone = 'Asia/Kuala_Lumpur';

final _stableKeyPattern = RegExp(r'apsync-id:\s*(\S+)');

class CalendarService {
  CalendarService() : _plugin = DeviceCalendarPlugin();

  final DeviceCalendarPlugin _plugin;

  Future<bool> requestPermissions() async {
    var result = await _plugin.hasPermissions();
    if (result.isSuccess && result.data == true) return true;
    result = await _plugin.requestPermissions();
    return result.isSuccess && result.data == true;
  }

  Future<bool> hasPermission() async {
    final result = await _plugin.hasPermissions();
    return result.isSuccess && result.data == true;
  }

  Future<List<Calendar>> getWritableCalendars() async {
    try {
      final result = await _plugin.retrieveCalendars();
      if (!result.isSuccess || result.data == null) return [];
      return result.data!
          .where((c) => c.isReadOnly != true && c.id != null)
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<List<Calendar>> requestAndFetchCalendars() async {
    await requestPermissions();
    return getWritableCalendars();
  }

  Future<({int added, int updated, int removed})> sync(
    String calendarId,
    List<TimetableEntry> entries, {
    List<int> reminderMinutes = const [],
  }) async {
    final existing = await _fetchSyncedEvents(calendarId);

    int added = 0, updated = 0, removed = 0;

    final existingByKey = <String, Event>{};
    for (final e in existing) {
      final key = _extractStableKey(e);
      if (key != null) existingByKey[key] = e;
    }

    final desiredByKey = <String, TimetableEntry>{};
    for (final e in entries) {
      desiredByKey[e.calendarEventId] = e;
    }

    for (final entry in entries) {
      final key = entry.calendarEventId;
      final event = _buildEvent(calendarId, entry, reminderMinutes: reminderMinutes);

      if (existingByKey.containsKey(key)) {
        final old = existingByKey[key]!;
        if (_isDifferent(old, entry, reminderMinutes: reminderMinutes)) {
          event.eventId = old.eventId;
          await _plugin.createOrUpdateEvent(event);
          updated++;
        }
      } else {
        await _plugin.createOrUpdateEvent(event);
        added++;
      }
    }

    // Cleanup old events.
    for (final key in existingByKey.keys) {
      if (!desiredByKey.containsKey(key)) {
        final eventId = existingByKey[key]!.eventId;
        if (eventId != null) {
          await _plugin.deleteEvent(calendarId, eventId);
          removed++;
        }
      }
    }

    return (added: added, updated: updated, removed: removed);
  }


  Future<int> deleteAllSyncedEvents(String calendarId) async {
    final events = await _fetchSyncedEvents(calendarId);
    int count = 0;
    for (final e in events) {
      if (e.eventId != null) {
        await _plugin.deleteEvent(calendarId, e.eventId!);
        count++;
      }
    }
    return count;
  }

  Future<int> deletePastEvents(String calendarId, {DateTime? cutoff}) async {
    final now = cutoff ?? DateTime.now();
    final params = RetrieveEventsParams(
      startDate: now.subtract(const Duration(days: 365)),
      endDate: now,
    );
    final result = await _plugin.retrieveEvents(calendarId, params);
    if (!result.isSuccess || result.data == null) return 0;

    final pastEvents = result.data!
        .where((e) =>
            e.description?.contains(_eventMarker) == true &&
            e.end != null &&
            e.end!.isBefore(now))
        .toList();

    int count = 0;
    for (final e in pastEvents) {
      if (e.eventId != null) {
        await _plugin.deleteEvent(calendarId, e.eventId!);
        count++;
      }
    }
    return count;
  }


  static const _notesStart = '── NOTES ──';
  static const _notesEnd   = '── /NOTES ──';

  /// Read user notes from the event description.
  Future<String?> readNotes(String calendarId, String stableKey) async {
    final event = await _findEventByKey(calendarId, stableKey);
    if (event == null) return null;
    return _extractNotes(event.description ?? '');
  }

  /// Save notes to the calendar event.
  Future<void> updateNotes(
      String calendarId, String stableKey, String notes) async {
    final event = await _findEventByKey(calendarId, stableKey);
    if (event == null) return;

    final desc = event.description ?? '';
    final newDesc = _replaceNotes(desc, notes);
    event.description = newDesc;
    await _plugin.createOrUpdateEvent(event);
  }

  Future<Event?> _findEventByKey(String calendarId, String stableKey) async {
    final events = await _fetchSyncedEvents(calendarId);
    for (final e in events) {
      if (_extractStableKey(e) == stableKey) return e;
    }
    return null;
  }

  String? _extractNotes(String desc) {
    final start = desc.indexOf(_notesStart);
    final end = desc.indexOf(_notesEnd);
    if (start == -1 || end == -1 || end <= start) return null;
    return desc
        .substring(start + _notesStart.length, end)
        .trim();
  }

  String _replaceNotes(String desc, String notes) {
    // Clear existing notes.
    var cleaned = desc;
    final start = cleaned.indexOf(_notesStart);
    final end = cleaned.indexOf(_notesEnd);
    if (start != -1 && end != -1) {
      cleaned = cleaned.substring(0, start) +
          cleaned.substring(end + _notesEnd.length);
    }

    // Insert notes before the marker.
    final markerPos = cleaned.indexOf(_eventMarker);
    if (markerPos == -1) return cleaned;

    final notesBlock = notes.trim().isEmpty
        ? ''
        : '$_notesStart\n$notes\n$_notesEnd\n';

    return cleaned.substring(0, markerPos) +
        notesBlock +
        cleaned.substring(markerPos);
  }


  static const _syncWindow = Duration(days: 180);

  Future<List<Event>> _fetchSyncedEvents(String calendarId) async {
    final now = DateTime.now();
    final params = RetrieveEventsParams(
      startDate: now.subtract(_syncWindow),
      endDate: now.add(_syncWindow),
    );
    final result = await _plugin.retrieveEvents(calendarId, params);
    if (!result.isSuccess || result.data == null) return [];

    return result.data!
        .where((e) => e.description?.contains(_eventMarker) == true)
        .toList();
  }

  Event _buildEvent(String calendarId, TimetableEntry entry,
      {List<int> reminderMinutes = const []}) {
    final location = getLocation(_classTimezone);
    final tz = TZDateTime.from(entry.startTime, location);
    final tzEnd = TZDateTime.from(entry.endTime, location);

    final description = StringBuffer()
      ..writeln(entry.moduleName)
      ..writeln('👤 ${entry.lecturerName}')
      ..writeln()
      ..writeln(_eventMarker)
      ..write('$_eventMarkerKey${entry.calendarEventId}');

    final event = Event(
      calendarId,
      title: entry.modId,
      description: description.toString(),
      start: tz,
      end: tzEnd,
      location: entry.location.toUpperCase() == 'APU CAMPUS'
          ? entry.room
          : '${entry.room}, ${entry.location}',
    );

    if (reminderMinutes.isNotEmpty) {
      event.reminders =
          reminderMinutes.map((m) => Reminder(minutes: m)).toList();
    }

    return event;
  }

  String? _extractStableKey(Event event) {
    final desc = event.description;
    if (desc == null) return null;
    return _stableKeyPattern.firstMatch(desc)?.group(1);
  }

  bool _isDifferent(Event existing, TimetableEntry entry,
      {List<int> reminderMinutes = const []}) {
    final start = existing.start;
    final end = existing.end;
    if (start == null || end == null) return true;

    if (!start.isAtSameMomentAs(entry.startTime) ||
        !end.isAtSameMomentAs(entry.endTime) ||
        !(existing.location?.contains(entry.room) ?? false)) {
      return true;
    }

    final existingReminders = existing.reminders
            ?.map((r) => r.minutes)
            .whereType<int>()
            .toSet() ??
        <int>{};
    final desired = reminderMinutes.toSet();
    if (existingReminders.length != desired.length) return true;
    return !desired.every(existingReminders.contains);
  }
}

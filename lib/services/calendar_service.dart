import 'package:device_calendar/device_calendar.dart';
import 'package:flutter/foundation.dart';
import '../models/timetable_entry.dart';

/// Marker stored at the end of every event description so we can identify
/// events we created and avoid touching events the user made themselves.
const _eventMarker = '── APSync ──';
const _eventMarkerKey = 'apsync-id:';

/// APU classes are always in Malaysia time. Pin events to this tz so the
/// native calendar shows them correctly even when the user travels.
const _classTimezone = 'Asia/Kuala_Lumpur';

/// Matches the apsync-id line we embed in event descriptions. Tolerant of
/// trailing whitespace and CRLF line endings (some calendar apps rewrite
/// descriptions on save).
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
          .where((c) => !c.isReadOnly! && c.id != null)
          .toList();
    } catch (e) {
      debugPrint('[APSync] Error fetching calendars: $e');
      return [];
    }
  }

  /// Request permission, then immediately try to fetch calendars.
  /// If no writable calendars exist, create a local one (only if none named
  /// "APSync" already exists to avoid duplicates).
  Future<List<Calendar>> requestAndFetchCalendars() async {
    await requestPermissions();
    var calendars = await getWritableCalendars();

    if (calendars.isEmpty) {
      debugPrint('[APSync] No calendars found, creating local APSync calendar...');
      await _createLocalCalendar();
      calendars = await getWritableCalendars();
    }

    return calendars;
  }

  /// Create a local calendar named "APSync" on the device.
  Future<void> _createLocalCalendar() async {
    try {
      await _plugin.createCalendar('APSync');
      debugPrint('[APSync] Local calendar created successfully');
    } catch (e) {
      debugPrint('[APSync] Failed to create local calendar: $e');
    }
  }


  /// Syncs [entries] into [calendarId].
  /// Returns a record of (added, updated, removed) counts.
  Future<({int added, int updated, int removed})> sync(
    String calendarId,
    List<TimetableEntry> entries,
  ) async {
    // Fetch all APSync events currently in the calendar
    final existing = await _fetchSyncedEvents(calendarId);

    int added = 0, updated = 0, removed = 0;

    // Build a lookup map: stableKey → existing event
    final existingByKey = <String, Event>{};
    for (final e in existing) {
      final key = _extractStableKey(e);
      if (key != null) existingByKey[key] = e;
    }

    // Build desired set
    final desiredByKey = <String, TimetableEntry>{};
    for (final e in entries) {
      desiredByKey[e.calendarEventId] = e;
    }

    // Add / update
    for (final entry in entries) {
      final key = entry.calendarEventId;
      final event = _buildEvent(calendarId, entry);

      if (existingByKey.containsKey(key)) {
        final old = existingByKey[key]!;
        if (_isDifferent(old, entry)) {
          event.eventId = old.eventId;
          await _plugin.createOrUpdateEvent(event);
          updated++;
        }
      } else {
        await _plugin.createOrUpdateEvent(event);
        added++;
      }
    }

    // Remove stale events no longer in the API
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


  /// Delete ALL events created by APSync in the given calendar.
  /// Returns the number of events deleted.
  Future<int> deleteAllSyncedEvents(String calendarId) async {
    final events = await _fetchSyncedEvents(calendarId);
    int count = 0;
    for (final e in events) {
      if (e.eventId != null) {
        debugPrint('[APSync] Deleting event: ${e.title} (${e.eventId})');
        await _plugin.deleteEvent(calendarId, e.eventId!);
        count++;
      }
    }
    return count;
  }

  /// Delete past events created by APSync (events that ended before [cutoff]).
  /// Returns the number of events deleted.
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
        debugPrint('[APSync] Deleting past event: ${e.title} (${e.eventId})');
        await _plugin.deleteEvent(calendarId, e.eventId!);
        count++;
      }
    }
    return count;
  }


  static const _notesStart = '── NOTES ──';
  static const _notesEnd   = '── /NOTES ──';

  /// Find the calendar event matching [stableKey] and return user notes.
  Future<String?> readNotes(String calendarId, String stableKey) async {
    final event = await _findEventByKey(calendarId, stableKey);
    if (event == null) return null;
    return _extractNotes(event.description ?? '');
  }

  /// Update the notes portion of the matching calendar event's description.
  Future<void> updateNotes(
      String calendarId, String stableKey, String notes) async {
    final event = await _findEventByKey(calendarId, stableKey);
    if (event == null) return;

    final desc = event.description ?? '';
    final newDesc = _replaceNotes(desc, notes);
    event.description = newDesc;
    await _plugin.createOrUpdateEvent(event);
  }

  /// Locate a single APSync event by its stable key.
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
    // Remove existing notes block if any
    var cleaned = desc;
    final start = cleaned.indexOf(_notesStart);
    final end = cleaned.indexOf(_notesEnd);
    if (start != -1 && end != -1) {
      cleaned = cleaned.substring(0, start) +
          cleaned.substring(end + _notesEnd.length);
    }

    // Insert notes block before the APSync marker
    final markerPos = cleaned.indexOf(_eventMarker);
    if (markerPos == -1) return cleaned; // shouldn't happen

    final notesBlock = notes.trim().isEmpty
        ? ''
        : '$_notesStart\n$notes\n$_notesEnd\n';

    return cleaned.substring(0, markerPos) +
        notesBlock +
        cleaned.substring(markerPos);
  }


  /// Window for "look at all my synced events". Wide enough to span a full
  /// semester before and after today: a student syncing on day 1 of a new
  /// semester still finds last semester's events to clean up, and an
  /// upcoming long semester (>3 months) is fully covered.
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

  Event _buildEvent(String calendarId, TimetableEntry entry) {
    final location = getLocation(_classTimezone);
    final tz = TZDateTime.from(entry.startTime, location);
    final tzEnd = TZDateTime.from(entry.endTime, location);

    // Clean description: module name + lecturer only.
    // Location is in the event's separate location field — not duplicated here.
    // Marker hidden at the bottom for identification.
    final description = StringBuffer()
      ..writeln(entry.moduleName)
      ..writeln('👤 ${entry.lecturerName}')
      ..writeln()
      ..writeln(_eventMarker)
      ..write('$_eventMarkerKey${entry.calendarEventId}');

    return Event(
      calendarId,
      title: entry.modId,
      description: description.toString(),
      start: tz,
      end: tzEnd,
      location: entry.location.toUpperCase() == 'APU CAMPUS'
          ? entry.room
          : '${entry.room}, ${entry.location}',
    );
  }

  String? _extractStableKey(Event event) {
    final desc = event.description;
    if (desc == null) return null;
    return _stableKeyPattern.firstMatch(desc)?.group(1);
  }

  bool _isDifferent(Event existing, TimetableEntry entry) {
    final start = existing.start;
    final end = existing.end;
    if (start == null || end == null) return true;
    // isAtSameMomentAs compares the actual instant regardless of UTC/local flag.
    // Plain != fails because entry.startTime is UTC (parsed from "+08:00")
    // while existing.start comes back as local from device_calendar.
    return !start.isAtSameMomentAs(entry.startTime) ||
        !end.isAtSameMomentAs(entry.endTime) ||
        !(existing.location?.contains(entry.room) ?? false);
  }
}

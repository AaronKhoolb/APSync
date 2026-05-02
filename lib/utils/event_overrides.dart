import '../models/event_override.dart';
import '../models/timetable_entry.dart';

/// Apply user overrides to a list of API entries. Entries without an override
/// pass through unchanged. Overridden entries get fields swapped and gain an
/// [TimetableEntry.originalCalendarEventId] so we can find the override later.
List<TimetableEntry> applyOverrides(
  List<TimetableEntry> entries,
  Map<String, EventOverride> overrides,
) {
  if (overrides.isEmpty) return entries;
  return entries
      .map((e) {
        final override = overrides[e.calendarEventId];
        if (override == null || override.isEmpty) return e;
        return e.copyWith(
          datestampIso: override.datestampIso,
          timeFrom: override.timeFrom,
          timeTo: override.timeTo,
          timeFromIso: override.timeFromIso,
          timeToIso: override.timeToIso,
          room: override.room,
          lecturerName: override.lecturerName,
          originalCalendarEventId: e.calendarEventId,
        );
      })
      .toList(growable: false);
}

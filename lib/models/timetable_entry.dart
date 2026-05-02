import 'package:flutter/foundation.dart';

@immutable
class TimetableEntry {
  const TimetableEntry({
    required this.intake,
    required this.modId,
    required this.moduleName,
    required this.grouping,
    required this.location,
    required this.room,
    required this.lecturerName,
    required this.datestampIso,
    required this.timeFrom,
    required this.timeTo,
    required this.timeFromIso,
    required this.timeToIso,
    this.originalCalendarEventId,
  });

  final String intake;
  final String modId;
  final String moduleName;
  final String grouping;
  final String location;
  final String room;
  final String lecturerName;
  final String datestampIso;
  final String timeFrom;
  final String timeTo;
  final String timeFromIso;
  final String timeToIso;

  /// If set, this entry has a user override. Stores the original ID.
  final String? originalCalendarEventId;

  DateTime get startTime => DateTime.parse(timeFromIso);
  DateTime get endTime => DateTime.parse(timeToIso);
  DateTime get date => DateTime.parse(datestampIso);

  /// Unique key for calendar sync. Changes if room or time changes.
  String get calendarEventId => 'APU|$modId|$datestampIso|$timeFrom';

  /// Key used to store user overrides. Defaults to [calendarEventId].
  String get overrideKey => originalCalendarEventId ?? calendarEventId;

  bool get isOverridden => originalCalendarEventId != null;

  TimetableEntry copyWith({
    String? intake,
    String? modId,
    String? moduleName,
    String? grouping,
    String? location,
    String? room,
    String? lecturerName,
    String? datestampIso,
    String? timeFrom,
    String? timeTo,
    String? timeFromIso,
    String? timeToIso,
    String? originalCalendarEventId,
  }) {
    return TimetableEntry(
      intake: intake ?? this.intake,
      modId: modId ?? this.modId,
      moduleName: moduleName ?? this.moduleName,
      grouping: grouping ?? this.grouping,
      location: location ?? this.location,
      room: room ?? this.room,
      lecturerName: lecturerName ?? this.lecturerName,
      datestampIso: datestampIso ?? this.datestampIso,
      timeFrom: timeFrom ?? this.timeFrom,
      timeTo: timeTo ?? this.timeTo,
      timeFromIso: timeFromIso ?? this.timeFromIso,
      timeToIso: timeToIso ?? this.timeToIso,
      originalCalendarEventId:
          originalCalendarEventId ?? this.originalCalendarEventId,
    );
  }

  factory TimetableEntry.fromJson(Map<String, dynamic> json) {
    return TimetableEntry(
      intake: (json['INTAKE'] as String? ?? '').trim(),
      modId: json['MODID'] as String? ?? '',
      moduleName: json['MODULE_NAME'] as String? ?? '',
      grouping: json['GROUPING'] as String? ?? '',
      location: json['LOCATION'] as String? ?? '',
      room: json['ROOM'] as String? ?? '',
      lecturerName: json['NAME'] as String? ?? '',
      datestampIso: json['DATESTAMP_ISO'] as String? ?? '',
      timeFrom: json['TIME_FROM'] as String? ?? '',
      timeTo: json['TIME_TO'] as String? ?? '',
      timeFromIso: json['TIME_FROM_ISO'] as String? ?? '',
      timeToIso: json['TIME_TO_ISO'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'INTAKE': intake,
        'MODID': modId,
        'MODULE_NAME': moduleName,
        'GROUPING': grouping,
        'LOCATION': location,
        'ROOM': room,
        'NAME': lecturerName,
        'DATESTAMP_ISO': datestampIso,
        'TIME_FROM': timeFrom,
        'TIME_TO': timeTo,
        'TIME_FROM_ISO': timeFromIso,
        'TIME_TO_ISO': timeToIso,
      };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TimetableEntry &&
          modId == other.modId &&
          datestampIso == other.datestampIso &&
          timeFromIso == other.timeFromIso &&
          timeToIso == other.timeToIso &&
          room == other.room;

  @override
  int get hashCode => Object.hash(modId, datestampIso, timeFromIso, timeToIso, room);
}

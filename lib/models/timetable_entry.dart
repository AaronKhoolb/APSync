import 'package:flutter/foundation.dart';

@immutable
class TimetableEntry {
  const TimetableEntry({
    required this.intake,
    required this.modId,
    required this.moduleName,
    required this.day,
    required this.grouping,
    required this.location,
    required this.room,
    required this.lectId,
    required this.lecturerName,
    required this.datestampIso,
    required this.timeFrom,
    required this.timeTo,
    required this.timeFromIso,
    required this.timeToIso,
    this.color,
    this.classCode,
    this.originalCalendarEventId,
  });

  final String intake;
  final String modId;
  final String moduleName;
  final String day;
  final String grouping;
  final String location;
  final String room;
  final String lectId;
  final String lecturerName;
  final String datestampIso;
  final String timeFrom;
  final String timeTo;
  final String timeFromIso;
  final String timeToIso;
  final String? color;
  final String? classCode;

  /// When set, this entry has had a user-applied override. The value is the
  /// [calendarEventId] *before* the override, so we can find/clear the
  /// override later. Null on fresh entries straight from the API.
  final String? originalCalendarEventId;

  DateTime get startTime => DateTime.parse(timeFromIso);
  DateTime get endTime => DateTime.parse(timeToIso);
  DateTime get date => DateTime.parse(datestampIso);

  /// Stable unique key used to identify this event in the calendar.
  /// Changing room or time will produce a different key, triggering update.
  String get calendarEventId => 'APU|$modId|$datestampIso|$timeFrom';

  /// Key under which any override for this entry is stored.
  /// For un-overridden entries this equals [calendarEventId].
  String get overrideKey => originalCalendarEventId ?? calendarEventId;

  bool get isOverridden => originalCalendarEventId != null;

  TimetableEntry copyWith({
    String? intake,
    String? modId,
    String? moduleName,
    String? day,
    String? grouping,
    String? location,
    String? room,
    String? lectId,
    String? lecturerName,
    String? datestampIso,
    String? timeFrom,
    String? timeTo,
    String? timeFromIso,
    String? timeToIso,
    String? color,
    String? classCode,
    String? originalCalendarEventId,
  }) {
    return TimetableEntry(
      intake: intake ?? this.intake,
      modId: modId ?? this.modId,
      moduleName: moduleName ?? this.moduleName,
      day: day ?? this.day,
      grouping: grouping ?? this.grouping,
      location: location ?? this.location,
      room: room ?? this.room,
      lectId: lectId ?? this.lectId,
      lecturerName: lecturerName ?? this.lecturerName,
      datestampIso: datestampIso ?? this.datestampIso,
      timeFrom: timeFrom ?? this.timeFrom,
      timeTo: timeTo ?? this.timeTo,
      timeFromIso: timeFromIso ?? this.timeFromIso,
      timeToIso: timeToIso ?? this.timeToIso,
      color: color ?? this.color,
      classCode: classCode ?? this.classCode,
      originalCalendarEventId:
          originalCalendarEventId ?? this.originalCalendarEventId,
    );
  }

  factory TimetableEntry.fromJson(Map<String, dynamic> json) {
    return TimetableEntry(
      intake: (json['INTAKE'] as String? ?? '').trim(),
      modId: json['MODID'] as String? ?? '',
      moduleName: json['MODULE_NAME'] as String? ?? '',
      day: json['DAY'] as String? ?? '',
      grouping: json['GROUPING'] as String? ?? '',
      location: json['LOCATION'] as String? ?? '',
      room: json['ROOM'] as String? ?? '',
      lectId: json['LECTID'] as String? ?? '',
      lecturerName: json['NAME'] as String? ?? '',
      datestampIso: json['DATESTAMP_ISO'] as String? ?? '',
      timeFrom: json['TIME_FROM'] as String? ?? '',
      timeTo: json['TIME_TO'] as String? ?? '',
      timeFromIso: json['TIME_FROM_ISO'] as String? ?? '',
      timeToIso: json['TIME_TO_ISO'] as String? ?? '',
      color: json['COLOR'] as String?,
      classCode: json['CLASS_CODE'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'INTAKE': intake,
        'MODID': modId,
        'MODULE_NAME': moduleName,
        'DAY': day,
        'GROUPING': grouping,
        'LOCATION': location,
        'ROOM': room,
        'LECTID': lectId,
        'NAME': lecturerName,
        'DATESTAMP_ISO': datestampIso,
        'TIME_FROM': timeFrom,
        'TIME_TO': timeTo,
        'TIME_FROM_ISO': timeFromIso,
        'TIME_TO_ISO': timeToIso,
        if (color != null) 'COLOR': color,
        if (classCode != null) 'CLASS_CODE': classCode,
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

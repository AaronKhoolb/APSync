import 'package:flutter/foundation.dart';

/// User-applied override for a single class instance.
///
/// Stored keyed by the original [TimetableEntry.calendarEventId]. Only fields
/// that the user actually changed are non-null — the rest fall through to the
/// API value at sync time. Surviving across syncs is the whole point: APU's
/// data is authoritative for *what classes exist*, but the user is
/// authoritative for *what their lecturer actually told them*.
@immutable
class EventOverride {
  const EventOverride({
    this.datestampIso,
    this.timeFrom,
    this.timeTo,
    this.timeFromIso,
    this.timeToIso,
    this.room,
    this.lecturerName,
    required this.createdAt,
  });

  final String? datestampIso;
  final String? timeFrom;
  final String? timeTo;
  final String? timeFromIso;
  final String? timeToIso;
  final String? room;
  final String? lecturerName;
  final DateTime createdAt;

  bool get isEmpty =>
      datestampIso == null &&
      timeFrom == null &&
      timeTo == null &&
      timeFromIso == null &&
      timeToIso == null &&
      room == null &&
      lecturerName == null;

  Map<String, dynamic> toJson() => {
        if (datestampIso != null) 'datestampIso': datestampIso,
        if (timeFrom != null) 'timeFrom': timeFrom,
        if (timeTo != null) 'timeTo': timeTo,
        if (timeFromIso != null) 'timeFromIso': timeFromIso,
        if (timeToIso != null) 'timeToIso': timeToIso,
        if (room != null) 'room': room,
        if (lecturerName != null) 'lecturerName': lecturerName,
        'createdAt': createdAt.millisecondsSinceEpoch,
      };

  factory EventOverride.fromJson(Map<String, dynamic> json) {
    return EventOverride(
      datestampIso: json['datestampIso'] as String?,
      timeFrom: json['timeFrom'] as String?,
      timeTo: json['timeTo'] as String?,
      timeFromIso: json['timeFromIso'] as String?,
      timeToIso: json['timeToIso'] as String?,
      room: json['room'] as String?,
      lecturerName: json['lecturerName'] as String?,
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        (json['createdAt'] as num?)?.toInt() ?? 0,
      ),
    );
  }
}

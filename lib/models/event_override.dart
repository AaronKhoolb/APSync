import 'package:flutter/foundation.dart';

/// User edit for a single class. Only changed fields are stored.
/// These survive syncs because user info beats APU info.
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

import 'package:intl/intl.dart';

/// Malaysia timezone: always UTC+8, regardless of device locale.
const _myOffset = Duration(hours: 8);

DateTime _toMalaysia(DateTime dt) =>
    dt.toUtc().add(_myOffset);

final _dateFmt = DateFormat('d MMM yyyy');
final _timeFmt = DateFormat('h:mm a');
final _dayFmt = DateFormat('EEEE, d MMM');
final _lastSyncFmt = DateFormat('d MMM, h:mm a');

String formatDate(DateTime dt) => _dateFmt.format(_toMalaysia(dt));
String formatTime(DateTime dt) => _timeFmt.format(_toMalaysia(dt));
String formatDay(DateTime dt) => _dayFmt.format(_toMalaysia(dt));
String formatLastSync(DateTime dt) => _lastSyncFmt.format(_toMalaysia(dt));

/// Group entries by date (yyyy-MM-dd).
Map<String, List<T>> groupByDate<T>(
  List<T> items,
  DateTime Function(T) getDate,
) {
  final map = <String, List<T>>{};
  for (final item in items) {
    final key = _toMalaysia(getDate(item)).toIso8601String().substring(0, 10);
    map.putIfAbsent(key, () => []).add(item);
  }
  return map;
}

String durationLabel(DateTime start, DateTime end) {
  final mins = end.difference(start).inMinutes;
  if (mins < 60) return '$mins min';
  final h = mins ~/ 60;
  final m = mins % 60;
  return m == 0 ? '${h}h' : '${h}h ${m}m';
}

/// Long-form reminder label, e.g. "15 minutes before", "1 day before".
String formatReminder(int minutes) {
  if (minutes < 60) return '$minutes minutes before';
  if (minutes < 1440) {
    final h = minutes ~/ 60;
    return '$h hour${h == 1 ? '' : 's'} before';
  }
  if (minutes < 10080) {
    final d = minutes ~/ 1440;
    return '$d day${d == 1 ? '' : 's'} before';
  }
  final w = minutes ~/ 10080;
  return '$w week${w == 1 ? '' : 's'} before';
}

/// Compact reminder label, e.g. "15m", "1h", "1d", "1w".
String formatReminderCompact(int minutes) {
  if (minutes < 60) return '${minutes}m';
  if (minutes < 1440) return '${minutes ~/ 60}h';
  if (minutes < 10080) return '${minutes ~/ 1440}d';
  return '${minutes ~/ 10080}w';
}

/// Settings-tile summary for a list of reminders.
String formatReminderSummary(List<int> reminders) {
  if (reminders.isEmpty) return 'Off';
  if (reminders.length == 1) return formatReminder(reminders.first);
  final sorted = [...reminders]..sort();
  return '${sorted.map(formatReminderCompact).join(' · ')} before';
}

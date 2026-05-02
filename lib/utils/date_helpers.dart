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

/// Groups a flat list of entries by date (yyyy-MM-dd).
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

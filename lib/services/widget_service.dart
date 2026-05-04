import 'package:home_widget/home_widget.dart';
import 'package:intl/intl.dart';

import '../models/timetable_entry.dart';
import '../utils/date_helpers.dart';

/// Updates the home-screen widget with today's classes.
class WidgetService {
  static const _providerName = 'TodayWidgetProvider';
  static const _androidPackage = 'com.khoolb.apsync';

  static const _keyHeaderDate = 'today_header_date';
  static const _keyHeaderDay = 'today_header_day';
  static const _keyEntries = 'today_entries';

  static final _headerDateFmt = DateFormat('d MMM');
  static final _headerDayFmt = DateFormat('EEEE');

  Future<void> pushTodaySummary(List<TimetableEntry> allEntries) async {
    try {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);

      final todays = allEntries
          .where((e) =>
              e.date.year == today.year &&
              e.date.month == today.month &&
              e.date.day == today.day)
          .toList()
        ..sort((a, b) => a.startTime.compareTo(b.startTime));

      final headerDate = _headerDateFmt.format(now);
      final headerDay = _headerDayFmt.format(now);
      final entries = todays
          .map((e) =>
              '${formatTime(e.startTime)}|${formatTime(e.endTime)}|${e.modId}|${e.room}')
          .join('\n');

      await HomeWidget.saveWidgetData<String>(_keyHeaderDate, headerDate);
      await HomeWidget.saveWidgetData<String>(_keyHeaderDay, headerDay);
      await HomeWidget.saveWidgetData<String>(_keyEntries, entries);
      await HomeWidget.updateWidget(
        name: _providerName,
        androidName: _providerName,
        qualifiedAndroidName: '$_androidPackage.$_providerName',
      );
    } catch (_) {
      // Ignored
    }
  }
}

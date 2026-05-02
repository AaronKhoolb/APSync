import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';
import 'package:intl/intl.dart';

import '../models/timetable_entry.dart';
import '../utils/date_helpers.dart';

/// Pushes "today's classes" data to the Android home-screen widget.
class WidgetService {
  static const _providerName = 'TodayWidgetProvider';
  static const _androidPackage = 'com.khoolb.apsync';

  static const _keyBody = 'today_body';
  static const _keyDate = 'today_date';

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

      final dateStr = DateFormat('EEE, d MMM').format(now);
      final body = todays.isEmpty
          ? 'No classes today 🎉'
          : todays
              .map((e) =>
                  '${formatTime(e.startTime)}  ${e.modId} · ${e.room}')
              .join('\n');

      await HomeWidget.saveWidgetData<String>(_keyBody, body);
      await HomeWidget.saveWidgetData<String>(_keyDate, dateStr);
      await HomeWidget.updateWidget(
        name: _providerName,
        androidName: _providerName,
        qualifiedAndroidName: '$_androidPackage.$_providerName',
      );
    } catch (e) {
      debugPrint('[APSync] Widget update failed: $e');
    }
  }
}
